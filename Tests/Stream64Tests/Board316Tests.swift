import XCTest
import Network
@testable import Stream64

final class Board316Tests: XCTestCase {
    @MainActor
    func testReadOnlyTerminal() async throws {
        guard let host = ProcessInfo.processInfo.environment["STREAM64_BOARD316_HOST"] else {
            throw XCTSkip("Set STREAM64_BOARD316_HOST for a read-only terminal check")
        }
        let session = DeviceSession(device: .init(name: "3.16", host: host), settings: AppSettings())
        let terminal = TelnetMonitorViewModel(session: session, columns: 60)
        terminal.start()
        defer { terminal.stop() }
        for _ in 0..<100 where terminal.monitorMode != .browser {
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertEqual(terminal.monitorMode, .browser)
    }

    func testReadOnlyBoard() async throws {
        guard let host = ProcessInfo.processInfo.environment["STREAM64_BOARD316_HOST"] else {
            throw XCTSkip("Set STREAM64_BOARD316_HOST for a read-only hardware check")
        }
        let api = UltimateAPIClient(device: .init(name: "3.16", host: host))
        let info = try await api.fetchInfo()
        XCTAssertTrue(info.isUltimateBoard316)
        if info.supportsRemoteMouseFirmware {
            let input = try await api.fetchMachineInputState()
            XCTAssertNotNil(input.mouse)
        }
        let network = try await api.fetchConfigItems(category: "Network Settings")
        XCTAssertTrue(network.contains { $0.key == "TimeZone" && !$0.options.isEmpty })
        XCTAssertTrue(network.contains { $0.key == "Log to Syslog Server" })
        let iec = try await api.fetchConfigItems(category: "SoftIEC Drive Settings")
        XCTAssertTrue(iec.contains { $0.key == "Partition config file" })
        XCTAssertTrue(iec.contains { $0.key == "Log Every Operation" })
        let drives = try await api.fetchDrives()
        XCTAssertTrue(drives.contains(where: \.isSoftIEC))
    }

    func testBoardCapabilities() {
        func info(_ name: String, _ version: String = "3.16") -> UltimateAPIClient.DeviceInfo {
            .init(product: name, firmwareVersion: version, hostname: nil, uniqueId: nil)
        }
        for name in ["Ultimate 64-II", "Ultimate 64 Elite", "U64"] {
            XCTAssertTrue(info(name).supportsRemoteMouseFirmware)
            XCTAssertTrue(info(name).supportsLivePalette)
            XCTAssertTrue(info(name).supportsMonitorDebugger)
            for version in ["3.15a", "3.16-rc1", "unknown"] {
                XCTAssertFalse(info(name, version).isUltimateBoard316)
            }
        }
        for name in ["Ultimate-II+", "Ultimate-II+L", "U2Plus"] {
            XCTAssertTrue(info(name).supportsMonitorDebugger)
            XCTAssertFalse(info(name).supportsRemoteMouseFirmware)
            XCTAssertFalse(info(name).supportsLivePalette)
        }
        XCTAssertFalse(info("Ultimate-II").supportsMonitorDebugger)
        XCTAssertFalse(info("C64 Ultimate", "1.2.1").isUltimateBoard316)
    }

    func testPaletteRequestIsOptIn() async throws {
        let transport = RecordingHTTPTransport()
        let api = UltimateAPIClient(device: .init(name: "test", host: "192.0.2.10"), transport: transport)
        for enabled in [false, true] {
            try await api.startVideoStream(destinationHost: "192.0.2.11", port: 11000, livePalette: enabled)
            let query = await transport.recordedRequest()?.url?.query
            XCTAssertEqual(query?.contains("palette=1"), enabled)
        }
    }

    func testPaletteGenerationWrapAndVideoIsolation() {
        let receiver = VideoReceiver()
        var received = [[SIMD4<UInt8>]]()
        receiver.onPalette = { received.append($0) }
        var packet = Data([255,255,0,0,239,0,128,1,1,4,1,0] + Array(0...47))
        receiver.ingest(packet)
        receiver.ingest(packet)
        packet[0] = 0
        packet[1] = 0
        receiver.ingest(packet)
        packet[0] = 255
        packet[1] = 255
        receiver.ingest(packet)
        packet[10] = 0
        receiver.ingest(packet)
        XCTAssertEqual(received.count, 2)
        XCTAssertEqual(received.first?.count, 16)
        XCTAssertEqual(received.first?.last, SIMD4(45,46,47,255))
        XCTAssertEqual(receiver.packetsReceived, 0)
    }

    func testDebuggerContext() {
        XCTAssertEqual(MonitorMode(lines: ["*** Ultimate 64-II (V1.51) 3.16 *** Remote ***", "F3=HELP"]).commands.map(\.1), [15,16])
        XCTAssertEqual(MonitorMode(lines: ["MONITOR HEX $0801"]).commands.first?.1, 68)
        XCTAssertEqual(MonitorMode(lines: ["MONITOR ASM $C000"]).commands.first?.1, 68)
        XCTAssertEqual(MonitorMode(lines: ["MONITOR ASM $C000  Dbg"]).commands.map(\.1), [84,68,85,71,75,80,16])
        for lines in [["MONITOR ASM $C000 Dbg Edit"], ["MONITOR ASM $C000 Dbg","Lbl"], ["HELP ASM DEBUG"], [""]] {
            XCTAssertEqual(MonitorMode(lines: lines), .blocked)
        }
    }

    func testStoredNamesAndCartridgeSaves() {
        XCTAssertEqual(BoardFiles.displayName("{C6CFCF}.prg"), "FOO.prg")
        XCTAssertEqual(BoardFiles.displayName("a{01}b{FFA}"), "a{01}b{FFA}")
        func file(_ path: String) -> FilesystemItem {
            .init(endpoint: .local, path: ManagedPath(path), kind: .classify(name: path, isDirectory: false), size: 12, modified: nil)
        }
        let items = ["/Game.crt","/game.SRAM","/Game.eeprom","/other/game.SRAM","/abc.SRAM","/Game.cfg"].map(file)
        XCTAssertEqual(BoardFiles.saves(for: items[0], in: items), Array(items[1...2]))
        var header = Data("C64 CARTRIDGE   ".utf8) + Data(repeating: 0, count: 48)
        header[23] = 87
        XCTAssertTrue(BoardFiles.cartridgeInfo(header)?.contains("Magic Desk Plus") == true)
        header[23] = 88
        XCTAssertTrue(BoardFiles.cartridgeInfo(header)?.contains("TwoMegabyter") == true)
    }

    func testPC64CollisionSuffixAndRelativeRecords() throws {
        var data = Data("C64File\0NAME".utf8) + Data(repeating: 0, count: 16)
        data[25] = 32
        let relative = try PC64File(data: data, filename: "file.R12")
        XCTAssertEqual(relative.recordLength, 32)
        XCTAssertThrowsError(try relative.programData())
        data[25] = 0
        XCTAssertEqual(try PC64File(data: data, filename: "test.P99").programData().count, 2)
        XCTAssertFalse(PC64File.accepts("x00"))
    }

    func testBasicPRGAndLiterals() throws {
        let expected = Data([1,8,11,8,10,0,153,34,5,65,34,0,0,0])
        for keyword in ["print", "PRINT", "?", "pR"] {
            XCTAssertEqual(try BasicProgram.compile("10 \(keyword)\"{white}a\""), expected)
        }
        let program = try BasicProgram.compile("10 DATA \"PRINT:\",1:PRINT 2\n20 REM GOTO")
        XCTAssertEqual(program[2], UInt8(0x01 + 5 + 16))
        XCTAssertTrue(program.contains(Data("PRINT:".utf8)))
        XCTAssertTrue(program.contains(Data([0x8f] + Array(" GOTO".utf8))))
        XCTAssertTrue(program.contains(0x99))
        XCTAssertEqual(try BasicProgram.compile("10 goS100")[6], 0x8d)
        XCTAssertEqual(BasicProgram.keywords.count, 76)
    }

    func testBasicRejectsInvalidSource() {
        for source in ["RUN","64000 END","10 END\n10 END","10 ?\"{unknown}\"","20 PRINT \"{$00}\"", "99 " + String(repeating: "X", count: 251)] {
            XCTAssertThrowsError(try BasicProgram.compile(source)) { XCTAssertTrue($0.localizedDescription.contains("Line")) }
        }
    }

    func testIECProgramsAndInputValidation() throws {
        for operation in IECOperation.allCases {
            let program = try XCTUnwrap(operation.program(bus: 11, number: 2, name: "DEMO"))
            XCTAssertTrue(program.contains("OPEN15,11,15"))
            XCTAssertNoThrow(try BasicProgram.compile(program))
        }
        for name in ["*", "$", "A,B", "A\":NEW", "foo{clear}"] {
            XCTAssertNil(IECOperation.lock.program(bus: 11, number: 1, name: name))
        }
        XCTAssertNil(IECOperation.partition.program(bus: 8, number: 256, name: ""))
    }

    @MainActor
    func testUDPLogReceptionAndBound() async throws {
        let log = BoardLog()
        log.start(host: "127.0.0.1")
        defer { log.stop() }
        for _ in 0..<50 where !log.status.contains(":") { try await Task.sleep(for: .milliseconds(20)) }
        let port = try XCTUnwrap(UInt16(log.status.split(separator: ":").last ?? ""))
        let sender = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!, using: .udp)
        defer { sender.cancel() }
        sender.start(queue: .main)
        sender.send(content: Data("IEC operation\n".utf8), completion: .idempotent)
        for _ in 0..<50 where log.messages.isEmpty { try await Task.sleep(for: .milliseconds(30)) }
        XCTAssertEqual(log.messages, ["IEC operation"])
        for i in 0..<510 { log.append(Data("\(i)".utf8)) }
        try await Task.sleep(for: .milliseconds(350))
        XCTAssertEqual(log.messages.count, 500)
        XCTAssertEqual(log.messages.first, "10")
        log.clear()
        XCTAssertTrue(log.messages.isEmpty)
    }
}
