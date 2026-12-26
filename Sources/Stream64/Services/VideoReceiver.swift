import Foundation
import Network

/// Receives the Ultimate 64 VIC video stream over UDP and assembles frames.
///
/// Packet layout (little endian), per the Ultimate data streams spec:
///   u16 sequence, u16 frame, u16 line (bit 15 = last packet of frame),
///   u16 pixelsPerLine, u8 linesPerPacket, u8 bitsPerPixel, u16 encoding,
///   followed by pixel data (4bpp packed, low nibble = left pixel).
///
/// Frame size follows the machine's video standard:
///   • PAL  — 384×272 (~50 Hz)
///   • NTSC — 384×240 (~60 Hz)
final class VideoReceiver {
    static let width = 384
    /// Largest stream height the Ultimate emits (PAL). Used for buffer sizing
    /// and packet range checks; published frames may be shorter (NTSC).
    static let maxHeight = 272
    static let palHeight = 272
    static let ntscHeight = 240
    /// Backward-compatible alias for callers that mean “max buffer height”.
    static let height = maxHeight

    /// Called with a fully assembled frame: one byte per pixel (palette index 0-15),
    /// row-major, `width * frameHeight` bytes (272 PAL or 240 NTSC).
    var onFrame: ((Data) -> Void)?
    var onStats: ((_ fps: Double) -> Void)?
    /// Additional complete-frame consumers. Unlike `onFrame`, these are
    /// tokenized so recording and other non-rendering consumers can coexist
    /// with the video view that owns the legacy callback.
    private let frameObserversLock = NSLock()
    private var frameObservers: [UUID: (Data) -> Void] = [:]

    @discardableResult
    func addFrameObserver(_ observer: @escaping (Data) -> Void) -> UUID {
        let id = UUID()
        frameObserversLock.lock()
        frameObservers[id] = observer
        frameObserversLock.unlock()
        return id
    }

    func removeFrameObserver(_ id: UUID) {
        frameObserversLock.lock()
        frameObservers.removeValue(forKey: id)
        frameObserversLock.unlock()
    }

    /// Lifetime packet count for this receiver instance. Connection pickup
    /// snapshots a baseline and looks for increases; the value deliberately
    /// survives listener restarts. Written on the receive queue; racy reads
    /// from other threads are fine for polling.
    private var packetCount = 0

    private var listener: NWListener?
    private let queue = DispatchQueue(label: "video-receiver")
    private let connectionsLock = NSLock()
    private var activeConnections: [ObjectIdentifier: NWConnection] = [:]

    // Frame assembly state (accessed only on `queue`).
    private var frameBuffer = [UInt8](repeating: 0, count: width * maxHeight)
    private var receivedLines = [Bool](repeating: false, count: maxHeight)
    private var assemblingFrameID: UInt16?
    private var assemblingSequence: UInt16?
    private var frameCount = 0
    private var lastStatsTime = DispatchTime.now()
    /// Cumulative, queue-confined diagnostics sampled by DeviceSession once
    /// per second. These never notify SwiftUI from the UDP receive path.
    private var rejectedPacketCount = 0
    private var completedFrameCount = 0
    private var lastCompletedFrameHeight = 0
    /// Ring of publish buffers so each assembled frame does not allocate a
    /// fresh ~100 KB `Data`. Sized above `MetalFrameRenderer.maxPendingFrames`.
    private var publishPool: [Data] = (0..<4).map { _ in
        Data(count: width * maxHeight)
    }
    private var publishPoolIndex = 0
    /// Frames published with missing rows filled from the previous frame.
    private var concealedFrameCount = 0
    /// Transport counters for the health popover and stream log. The
    /// datagram sequence runs across frames, so gaps are real loss (on the
    /// air or in the kernel) and backward steps are reordering.
    private var byteCount = 0
    private var lostPacketCount = 0
    private var reorderedPacketCount = 0
    private var droppedFrameCount = 0
    private var lastStreamSequence: UInt16?
    private var lastBegunFrameID: UInt16?
    private var lastArrivalNs: UInt64?
    /// Longest silence between datagrams since the previous snapshot.
    private var maxArrivalGapNs: UInt64 = 0

    /// Wi-Fi buffering. When set, `onFrame` receives frames from a steady
    /// playout clock this many seconds behind arrival, and frames missing a
    /// few packets are patched instead of dropped. Frame observers
    /// (recording) still see frames on arrival, in step with the audio tap.
    private let playoutLock = NSLock()
    private var playout: VideoPlayoutBuffer?
    private var concealsPacketLoss = false

    var playoutDelaySeconds: Double? {
        get {
            playoutLock.lock()
            defer { playoutLock.unlock() }
            return playout?.targetSeconds
        }
        set {
            playoutLock.lock()
            if let newValue {
                if let playout {
                    playout.targetSeconds = newValue
                } else {
                    playout = VideoPlayoutBuffer(targetSeconds: newValue) {
                        [weak self] frame in self?.onFrame?(frame)
                    }
                }
            } else {
                playout?.flush()
                playout = nil
            }
            playoutLock.unlock()
            queue.async { [weak self] in
                self?.concealsPacketLoss = newValue != nil
            }
        }
    }

    /// Up to this many missing rows (a quarter of a PAL frame, 17 packets)
    /// are taken from the previous frame. Beyond that the frame is dropped.
    static let maximumConcealedLines = maxHeight / 4

    var packetsReceived: Int {
        queue.sync { packetCount }
    }

    /// Also restarts the longest-gap window, so call it from one sampler.
    func diagnosticsSnapshot() -> VideoReceiverDiagnostics {
        queue.sync {
            defer { maxArrivalGapNs = 0 }
            return VideoReceiverDiagnostics(
                packets: packetCount,
                rejectedPackets: rejectedPacketCount,
                completedFrames: completedFrameCount,
                frameHeight: lastCompletedFrameHeight,
                concealedFrames: concealedFrameCount,
                playout: currentPlayout()?.diagnosticsSnapshot(),
                bytes: byteCount,
                lostPackets: lostPacketCount,
                reorderedPackets: reorderedPacketCount,
                droppedFrames: droppedFrameCount,
                maxArrivalGapMilliseconds: Double(maxArrivalGapNs) / 1_000_000)
        }
    }

    private func currentPlayout() -> VideoPlayoutBuffer? {
        playoutLock.lock()
        defer { playoutLock.unlock() }
        return playout
    }

    /// Test hook: blocks until frames already handed to the playout buffer
    /// have been queued there.
    func waitForPlayoutQueue() {
        currentPlayout()?.waitUntilIdle()
    }

    func start(port: UInt16) throws {
        stop()
        let params = NWParameters.udp
        params.allowLocalEndpointReuse = true
        let listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: port)!)
        listener.newConnectionHandler = { [weak self] connection in
            guard let self else { return }
            self.register(connection)
            connection.start(queue: self.queue)
            self.receive(on: connection)
        }
        listener.start(queue: queue)
        self.listener = listener
    }

    func stop() {
        listener?.cancel()
        listener = nil
        connectionsLock.lock()
        let connections = Array(activeConnections.values)
        activeConnections.removeAll()
        connectionsLock.unlock()
        for connection in connections {
            connection.cancel()
        }
        currentPlayout()?.flush()
        queue.async { [weak self] in
            self?.resetAssemblyState()
        }
    }

    /// Drop in-progress frame state so a restart cannot publish a buffer
    /// half-filled from the previous listener lifetime.
    private func resetAssemblyState() {
        assemblingFrameID = nil
        assemblingSequence = nil
        resetSequenceTrackingOnQueue()
        lastArrivalNs = nil
        receivedLines.withUnsafeMutableBufferPointer {
            $0.update(repeating: false)
        }
    }

    private func receive(on connection: NWConnection) {
        connection.receiveMessage { [weak self, weak connection] data, _, _, error in
            guard let self, let connection,
                  self.isActive(connection) else { return }
            if let data {
                self.ingest(data)
            }
            if error == nil {
                self.receive(on: connection)
            } else {
                self.unregister(connection)
            }
        }
    }

    private func register(_ connection: NWConnection) {
        connectionsLock.lock()
        activeConnections[ObjectIdentifier(connection)] = connection
        connectionsLock.unlock()
    }

    private func unregister(_ connection: NWConnection) {
        connectionsLock.lock()
        activeConnections.removeValue(forKey: ObjectIdentifier(connection))
        connectionsLock.unlock()
    }

    private func isActive(_ connection: NWConnection) -> Bool {
        connectionsLock.lock()
        defer { connectionsLock.unlock() }
        return activeConnections[ObjectIdentifier(connection)] === connection
    }

    // Debug instrumentation (enabled with UV_DEBUG=1).
    private static let debug = ProcessInfo.processInfo.environment["UV_DEBUG"] == "1"
    private var dbgPackets = 0
    private var dbgRejected = 0
    private var dbgFrames = 0

    static func isStructurallyValidPacket(_ data: Data) -> Bool {
        guard data.count >= 12 else { return false }
        return data.withUnsafeBytes { raw in
            let lineField = UInt16(raw[4]) | (UInt16(raw[5]) << 8)
            let startLine = Int(lineField & 0x7FFF)
            let pixelsPerLine = Int(
                UInt16(raw[6]) | (UInt16(raw[7]) << 8))
            let linesPerPacket = Int(raw[8])
            let bitsPerPixel = Int(raw[9])
            let encoding = UInt16(raw[10]) | (UInt16(raw[11]) << 8)
            return bitsPerPixel == 4
                && pixelsPerLine == Self.width
                && linesPerPacket > 0
                && encoding == 0
                && data.count >= 12
                    + pixelsPerLine * linesPerPacket / 2
                && startLine + linesPerPacket <= Self.maxHeight
        }
    }

    /// True for the Ultimate's documented stream heights (PAL / NTSC).
    static func isSupportedFrameHeight(_ height: Int) -> Bool {
        height == palHeight || height == ntscHeight
    }

    /// Internal for deterministic packet-assembly tests. Production callers
    /// invoke it only from the receiver's serial queue.
    var onPalette: (([SIMD4<UInt8>]) -> Void)?
    private var paletteGeneration: UInt16?

    func ingest(_ data: Data) {
        // Palette datagrams have their own generation counter, unrelated to video sequence.
        if data.count == 60, data.dropFirst(2).prefix(10).elementsEqual([0,0,239,0,128,1,1,4,1,0]) {
            let bytes = Array(data)
            let generation = UInt16(bytes[0]) | UInt16(bytes[1]) << 8
            if let prior = paletteGeneration, Int16(bitPattern: generation &- prior) <= 0 { return }
            paletteGeneration = generation
            onPalette?(stride(from: 12, to: 60, by: 3).map { i in
                SIMD4(bytes[i], bytes[i+1], bytes[i+2], 255)
            })
            return
        }
        byteCount += data.count
        let now = DispatchTime.now().uptimeNanoseconds
        if let lastArrivalNs, now > lastArrivalNs {
            let gap = now - lastArrivalNs
            maxArrivalGapNs = max(maxArrivalGapNs, gap)
            // A second of silence is a stream restart (the device renumbers
            // from scratch), not a second of lost packets.
            if gap > 1_000_000_000 { resetSequenceTrackingOnQueue() }
        }
        lastArrivalNs = now
        guard Self.isStructurallyValidPacket(data) else {
            rejectedPacketCount += 1
            if Self.debug { dbgRejected += 1 }
            return
        }

        data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
            let sequence = UInt16(raw[0]) | (UInt16(raw[1]) << 8)
            let frameID = UInt16(raw[2]) | (UInt16(raw[3]) << 8)
            let lineField = UInt16(raw[4]) | (UInt16(raw[5]) << 8)
            let lastPacket = (lineField & 0x8000) != 0
            let startLine = Int(lineField & 0x7FFF)
            let pixelsPerLine = Int(UInt16(raw[6]) | (UInt16(raw[7]) << 8))
            let linesPerPacket = Int(raw[8])
            trackSequence(sequence)

            var lateWithinFrame = false
            if assemblingFrameID != frameID {
                if assemblingFrameID != nil, !concealUnfinishedFrame() {
                    // The previous frame's last packet never arrived.
                    droppedFrameCount += 1
                }
                if let lastBegunFrameID {
                    let skipped = frameID &- lastBegunFrameID
                    if skipped > 1, skipped < 0x8000 {
                        // Frames with no packet received at all.
                        droppedFrameCount += Int(skipped) - 1
                    }
                    if skipped < 0x8000 { self.lastBegunFrameID = frameID }
                } else {
                    lastBegunFrameID = frameID
                }
                beginFrame(id: frameID, sequence: sequence)
            } else if let previousSequence = assemblingSequence,
                      !isForwardOrSame(sequence, after: previousSequence) {
                // A late/out-of-order packet from this frame must not roll
                // the assembler back to stale content. With concealment on,
                // it may still fill rows nothing else has written yet.
                let fillsGap = concealsPacketLoss
                    && !(startLine..<(startLine + linesPerPacket))
                        .contains(where: { receivedLines[$0] })
                guard fillsGap else {
                    rejectedPacketCount += 1
                    return
                }
                lateWithinFrame = true
            }
            if !lateWithinFrame { assemblingSequence = sequence }

            packetCount += 1
            if Self.debug {
                dbgPackets += 1
                if dbgPackets % 500 == 1 {
                    NSLog(
                        "[video] packets=%d rejected=%d frames=%d len=%d",
                        dbgPackets, dbgRejected, dbgFrames, data.count)
                }
            }
            let payloadBytes = pixelsPerLine * linesPerPacket / 2

            // Unpack 4bpp: low nibble first.
            var dst = startLine * Self.width
            var src = 12
            for _ in 0..<(payloadBytes) {
                let byte = raw[src]
                frameBuffer[dst] = byte & 0x0F
                frameBuffer[dst + 1] = byte >> 4
                dst += 2
                src += 1
            }
            for line in startLine..<(startLine + linesPerPacket) {
                receivedLines[line] = true
            }

            if lastPacket {
                // Height is implied by the last packet's end line. PAL ends
                // at 272; NTSC at 240. Require every line in that range —
                // not the full 272-slot buffer — or NTSC never publishes.
                let frameHeight = startLine + linesPerPacket
                let complete = Self.isSupportedFrameHeight(frameHeight)
                    && (0..<frameHeight).allSatisfy({ receivedLines[$0] })
                if complete {
                    if Self.debug { dbgFrames += 1 }
                    publishFrame(height: frameHeight)
                    completedFrameCount += 1
                    lastCompletedFrameHeight = frameHeight
                } else if canConceal(height: frameHeight) {
                    publishFrame(height: frameHeight)
                    completedFrameCount += 1
                    concealedFrameCount += 1
                } else {
                    droppedFrameCount += 1
                    if Self.debug { dbgRejected += 1 }
                }
                assemblingFrameID = nil
                assemblingSequence = nil
            }
        }
    }

    /// Missing rows still hold the previous frame's pixels (the assembly
    /// buffer is never cleared), so a mostly complete frame of the same
    /// height can be shown with those few rows one frame old.
    private func canConceal(height: Int) -> Bool {
        guard concealsPacketLoss,
              Self.isSupportedFrameHeight(height),
              height == lastCompletedFrameHeight else { return false }
        var missing = 0
        for line in 0..<height where !receivedLines[line] {
            missing += 1
            if missing > Self.maximumConcealedLines { return false }
        }
        return true
    }

    private func concealUnfinishedFrame() -> Bool {
        let height = lastCompletedFrameHeight
        guard canConceal(height: height) else { return false }
        publishFrame(height: height)
        completedFrameCount += 1
        concealedFrameCount += 1
        return true
    }

    /// Forget the last packet and frame numbers, so a device-side stream
    /// restart is not counted as loss, reordering or dropped frames.
    func resetSequenceTracking() {
        queue.async { [weak self] in
            self?.resetSequenceTrackingOnQueue()
            self?.lastArrivalNs = nil
        }
    }

    private func resetSequenceTrackingOnQueue() {
        paletteGeneration = nil
        lastStreamSequence = nil
        lastBegunFrameID = nil
    }

    private func trackSequence(_ sequence: UInt16) {
        defer {
            if let last = lastStreamSequence {
                if sequence &- last < 0x8000 { lastStreamSequence = sequence }
            } else {
                lastStreamSequence = sequence
            }
        }
        guard let last = lastStreamSequence else { return }
        let delta = sequence &- last
        if delta == 0 { return }
        if delta < 0x8000 {
            lostPacketCount += Int(delta) - 1
        } else {
            // Arrived after a later packet: it was counted lost at the gap.
            reorderedPacketCount += 1
            lostPacketCount = max(0, lostPacketCount - 1)
        }
    }

    private func beginFrame(id: UInt16, sequence: UInt16) {
        assemblingFrameID = id
        assemblingSequence = sequence
        receivedLines.withUnsafeMutableBufferPointer {
            $0.update(repeating: false)
        }
    }

    /// Wrap-aware sequence ordering. The sender's next datagram is normally
    /// `previous + 1`; accept forward gaps (the missing rows will prevent
    /// publish) but discard packets more than half the UInt16 range behind.
    private func isForwardOrSame(
        _ sequence: UInt16,
        after previous: UInt16
    ) -> Bool {
        let delta = sequence &- previous
        return delta == 0 || delta < 0x8000
    }

    private func publishFrame(height: Int) {
        let byteCount = Self.width * height
        publishPoolIndex = (publishPoolIndex + 1) % publishPool.count
        publishPool[publishPoolIndex].withUnsafeMutableBytes { dst in
            guard let base = dst.baseAddress else { return }
            frameBuffer.withUnsafeBytes { src in
                guard let srcBase = src.baseAddress else { return }
                memcpy(base, srcBase, byteCount)
            }
        }
        // Copy-out a correctly sized Data so pool reuse cannot mutate a
        // frame still held in the renderer's pending queue.
        let frame = Data(publishPool[publishPoolIndex].prefix(byteCount))
        if let playout = currentPlayout() {
            playout.enqueue(frame)
        } else {
            onFrame?(frame)
        }
        frameObserversLock.lock()
        let observers = frameObservers.isEmpty ? nil : Array(frameObservers.values)
        frameObserversLock.unlock()
        if let observers {
            for observer in observers { observer(frame) }
        }

        frameCount += 1
        let now = DispatchTime.now()
        let elapsed = Double(now.uptimeNanoseconds - lastStatsTime.uptimeNanoseconds) / 1_000_000_000
        if elapsed >= 1.0 {
            onStats?(Double(frameCount) / elapsed)
            frameCount = 0
            lastStatsTime = now
        }
    }
}
