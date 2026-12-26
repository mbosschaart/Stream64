import SwiftUI
import AppKit

/// Drives a Telnet session to the Ultimate (port 23, VT100) so the on-device
/// menu system and Machine Code Monitor — native firmware UI with no REST
/// equivalent — can be viewed and driven remotely, without interrupting
/// whatever's running on the C64 (unlike the REST-based `RemoteMenuView`,
/// which pauses the machine while its menu is open). In everyday use this
/// is mostly a live, non-interrupting view of the on-screen menu — hence
/// the user-facing name "Ultimate Menu" rather than "Machine Monitor,"
/// even though the same window can also reach the real Machine Code
/// Monitor if navigated there. See `UltimateTelnetClient` and
/// `VT100Screen` for the transport/decode halves.
@MainActor
final class TelnetMonitorViewModel: ObservableObject {
    let screen: VT100Screen
    /// Bumped on every received chunk so the `Canvas` (which reads directly
    /// from the class-backed `screen`, not through `@Published` storage)
    /// knows to redraw.
    @Published private(set) var revision = 0
    @Published private(set) var status = "Connecting…"
    @Published private(set) var actionBusy = false
    private var actionTask: Task<Void, Never>?

    let session: DeviceSession
    private let client = UltimateTelnetClient()

    init(session: DeviceSession, columns: Int = 80, rows: Int = 25) {
        self.session = session
        self.screen = VT100Screen(columns: columns, rows: rows)
    }

    func start() {
        client.onData = { [weak self] data in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.screen.feed(data)
                self.revision += 1
            }
        }
        client.onStateChange = { [weak self] state in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch state {
                case .connecting: self.status = "Connecting…"
                case .ready: self.status = "Live"
                case .failed(let message): self.status = "Disconnected: \(message)"
                case .cancelled: self.status = "Disconnected"
                }
            }
        }
        screen.reset()
        client.connect(host: session.device.host)
    }

    func stop() {
        actionTask?.cancel()
        client.disconnect()
    }

    var monitorMode: MonitorMode {
        MonitorMode(lines: (0..<screen.rows).map { row in
            String((0..<screen.columns).map { screen.cell(atColumn: $0, row: row).character })
        })
    }

    func performMonitorKey(_ key: UInt8, in mode: MonitorMode) {
        guard !actionBusy, monitorMode == mode,
              mode.commands.contains(where: { $0.1 == key }),
              session.monitorDebugger || (session.board316 && mode == .browser && key == 16)
        else { return }
        send(Data([key]))
    }

    func send(_ data: Data) {
        actionTask?.cancel()
        client.send(data)
    }

    /// Read the menu after each navigation step. Never send Return based on
    /// a guessed row number: category order and available actions vary by build.
    func perform(_ action: FirmwareMenuAction) {
        guard !actionBusy else { return }
        actionBusy = true
        status = "Opening \(action.rawValue)…"
        actionTask = Task { [weak self] in
            guard let self else { return }
            defer { self.actionBusy = false }
            do {
                if action == .startTape {
                    self.client.send(Data([13])) // Open the selected TAP's context menu.
                } else {
                    try await self.openTaskCategory(for: action)
                    if action == .stopTape, FirmwareMenuSelection.contains("Pause Tape Playback", in: self.screen) {
                        try await self.selectMenuLabel("Pause Tape Playback")
                        self.client.send(Data([13]))
                        try await Task.sleep(for: .milliseconds(150))
                        try await self.openTaskCategory(for: action)
                    }
                }
                try await self.waitFor { FirmwareMenuSelection.contains(action.rawValue, in: self.screen) }
                try await self.selectMenuLabel(action.rawValue)
                try Task.checkCancellation()
                self.client.send(Data([13]))
                self.status = action == .saveCartridge || action == .saveDebugLog
                    ? "Enter a filename in the firmware dialog; the current folder is the destination."
                    : "Requested \(action.rawValue)."
            } catch is CancellationError { }
            catch {
                self.status = "\(action.rawValue) unavailable here. Return to the file browser and select a writable folder; cartridge/tape actions require active media."
            }
        }
    }

    private func openTaskCategory(for action: FirmwareMenuAction) async throws {
        client.send(Data("\u{1B}OP".utf8)) // F1 on released C64U 1.2.1
        try await waitFor { action.categories.contains { FirmwareMenuSelection.contains($0, in: self.screen) } }
        guard let category = action.categories.first(where: { FirmwareMenuSelection.contains($0, in: screen) }) else { throw CancellationError() }
        try await selectMenuLabel(category)
        client.send(Data([13]))
        try await Task.sleep(for: .milliseconds(150))
    }

    private func waitFor(_ predicate: () -> Bool) async throws {
        for _ in 0..<60 {
            try Task.checkCancellation()
            if predicate() { return }
            try await Task.sleep(for: .milliseconds(50))
        }
        throw FileSystemError.invalidResponse("Firmware menu did not show the expected action")
    }

    func selectMenuLabel(_ label: String) async throws {
        // Space executes a firmware menu item. Do not type names: released
        // builds also interpret some letters as navigation keys. Start at
        // the top and inspect each highlight before advancing.
        for _ in 0..<32 {
            if !(try await moveMenuSelection(up: true)) { break }
        }
        for _ in 0..<32 {
            try Task.checkCancellation()
            if FirmwareMenuSelection.contains(label, in: screen, selected: true) { return }
            if !(try await moveMenuSelection(up: false)) { break }
        }
        throw FileSystemError.invalidResponse("The requested menu item is unavailable")
    }

    private func moveMenuSelection(up: Bool) async throws -> Bool {
        let previous = FirmwareMenuSelection.highlights(in: screen)
        client.send(Data((up ? "\u{1B}[A" : "\u{1B}[B").utf8))
        for _ in 0..<30 {
            try await Task.sleep(for: .milliseconds(25))
            if FirmwareMenuSelection.highlights(in: screen) != previous {
                try await Task.sleep(for: .milliseconds(40))
                return true
            }
        }
        return false
    }
}

struct TelnetMonitorView: View {
    @ObservedObject var model: TelnetMonitorViewModel
    let close: () -> Void

    var body: some View {
        GeometryReader { geometry in
            // Terminal characters are roughly twice as tall as they are
            // wide; scale the grid to fit while preserving that shape.
            let aspect = CGFloat(model.screen.columns)
                / CGFloat(model.screen.rows) / 2.0
            let width = min(geometry.size.width, geometry.size.height * aspect)
            let height = width / aspect
            TerminalCanvas(model: model)
                .frame(width: width, height: height)
                .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                .overlay {
                    TelnetKeyCapture(model: model)
                        .allowsHitTesting(false)
                }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                Divider()
                if model.session.board316 {
                    let mode = model.monitorMode
                    HStack {
                        ForEach(mode.commands.filter { model.session.monitorDebugger || ($0.1 == 16 && mode == .browser) }, id: \.0) { command in
                            Button(command.0) { model.performMonitorKey(command.1, in: mode) }
                        }
                    }.controlSize(.small).disabled(model.actionBusy).padding(.top, 5)
                    if model.session.monitorDebugger {
                        Text(mode == .debugging || mode == .blocked
                             ? "Breakpoints 0–9 · S set · L label · E enable/disable · Esc back"
                             : "Ctrl+O monitor · A assembly · D debug · " + (model.session.display.supportsLivePalette ? "RAM, BASIC and KERNAL ROM" : "RAM only"))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                HStack {
                    Text(model.status)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Arrow/function keys navigate · C=+letter is best-effort")
                        .foregroundStyle(.secondary)
                    Button("Close", action: close)
                }
                .font(.caption)
                .padding(8)
            }
            .background(.bar)
        }
        .background(Color.black)
        .toolbar {
            ToolbarItemGroup {
                Menu("Tape") {
                    ForEach([FirmwareMenuAction.startTape, .pauseTape, .resumeTape, .stopTape]) { action in
                        Button(action.rawValue) { model.perform(action) }
                    }
                }.disabled(model.actionBusy)
                Button("Save Cartridge…") { model.perform(.saveCartridge) }.disabled(model.actionBusy)
                Button("Save Debug Log…") { model.perform(.saveDebugLog) }.disabled(model.actionBusy)
            }
        }
    }
}

private struct TerminalCanvas: View {
    @ObservedObject var model: TelnetMonitorViewModel

    var body: some View {
        Canvas { context, size in
            _ = model.revision // dependency: redraw whenever new bytes arrive
            let screen = model.screen
            let cellWidth = size.width / CGFloat(screen.columns)
            let cellHeight = size.height / CGFloat(screen.rows)
            for row in 0..<screen.rows {
                for column in 0..<screen.columns {
                    let cell = screen.cell(atColumn: column, row: row)
                    var foreground = Self.palette[Int(cell.foreground) % 8]
                    var background = Self.palette[Int(cell.background) % 8]
                    if cell.reversed { swap(&foreground, &background) }
                    let rect = CGRect(
                        x: CGFloat(column) * cellWidth,
                        y: CGFloat(row) * cellHeight,
                        width: cellWidth + 0.5,
                        height: cellHeight + 0.5)
                    context.fill(Path(rect), with: .color(background))
                    let text = Text(String(cell.character))
                        .font(.system(
                            size: cellHeight * 0.82,
                            weight: cell.bold ? .bold : .regular,
                            design: .monospaced))
                        .foregroundColor(foreground)
                    context.draw(
                        text,
                        at: CGPoint(x: rect.midX, y: rect.midY),
                        anchor: .center)
                }
            }
            let cursorRect = CGRect(
                x: CGFloat(screen.cursorColumn) * cellWidth,
                y: CGFloat(screen.cursorRow) * cellHeight,
                width: cellWidth, height: cellHeight)
            context.fill(Path(cursorRect), with: .color(.white.opacity(0.25)))
        }
        .background(Color.black)
    }

    private static let palette: [Color] = [
        .black, .red, .green, .yellow, .blue, .purple, .cyan, .white,
    ]
}

private struct TelnetKeyCapture: NSViewRepresentable {
    let model: TelnetMonitorViewModel

    func makeNSView(context: Context) -> TelnetKeyCaptureNSView {
        let view = TelnetKeyCaptureNSView()
        view.model = model
        DispatchQueue.main.async {
            view.window?.makeFirstResponder(view)
        }
        return view
    }

    func updateNSView(_ nsView: TelnetKeyCaptureNSView, context: Context) {
        nsView.model = model
    }
}

private final class TelnetKeyCaptureNSView: NSView {
    weak var model: TelnetMonitorViewModel?
    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.window?.makeFirstResponder(self)
        }
    }

    override func keyDown(with event: NSEvent) {
        guard let model, let bytes = Self.encode(event) else {
            super.keyDown(with: event)
            return
        }
        model.send(bytes)
    }

    /// Best-effort VT100/xterm encoding for a keystroke. Arrow keys and the
    /// first eight function keys use their standard xterm escape
    /// sequences, which any VT100-compatible session — including
    /// Ultimate's Telnet server — should understand.
    ///
    /// `Command+letter` is sent using the conventional "Meta sends escape"
    /// terminal prefix, as a stand-in for the physical `C=` (Commodore)
    /// modifier Ultimate's own keyboard shortcuts use (`C=+O` opens the
    /// monitor, `C=+I` swaps overlay/freeze, etc.). **This mapping is
    /// unverified** — Ultimate's own contributors have noted
    /// modifier-heavy shortcuts can be "problematic" over Telnet; if it
    /// doesn't reach the monitor, navigate the on-device menu with the
    /// arrow/function keys instead (see HANDOVER.md).
    static func encode(_ event: NSEvent) -> Data? {
        if event.modifierFlags.contains(.command),
           let characters = event.charactersIgnoringModifiers,
           !characters.isEmpty {
            return Data([0x1B] + Array(characters.utf8))
        }
        switch event.keyCode {
        case 123: return Data([0x1B, UInt8(ascii: "["), UInt8(ascii: "D")]) // Left
        case 124: return Data([0x1B, UInt8(ascii: "["), UInt8(ascii: "C")]) // Right
        case 125: return Data([0x1B, UInt8(ascii: "["), UInt8(ascii: "B")]) // Down
        case 126: return Data([0x1B, UInt8(ascii: "["), UInt8(ascii: "A")]) // Up
        case 36: return Data([0x0D])  // Return
        case 51: return Data([0x7F])  // Backspace/Delete
        case 53: return Data([0x1B])  // Escape
        case 48: return Data([0x09])  // Tab
        case 122: return Data("\u{1B}OP".utf8) // F1
        case 120: return Data("\u{1B}OQ".utf8) // F2
        case 99: return Data("\u{1B}OR".utf8)  // F3
        case 118: return Data("\u{1B}OS".utf8) // F4
        case 96: return Data("\u{1B}[15~".utf8) // F5
        case 97: return Data("\u{1B}[17~".utf8) // F6
        case 98: return Data("\u{1B}[18~".utf8) // F7
        case 100: return Data("\u{1B}[19~".utf8) // F8
        default:
            guard let characters = event.characters, !characters.isEmpty else { return nil }
            return Data(characters.utf8)
        }
    }
}

@MainActor
final class TelnetMonitorWindowController: NSWindowController, NSWindowDelegate {
    private static var windows: [UUID: TelnetMonitorWindowController] = [:]

    private let deviceID: UUID
    private let model: TelnetMonitorViewModel
    private let workspaceTracker: WorkspaceWindowTracker

    static func performMenuCommand(session: DeviceSession, event: NSEvent?) {
        // Only the shortcut toggles. A menu click still brings the window forward.
        if let event, event.type == .keyDown, event.modifierFlags.contains(.command) {
            guard !event.isARepeat else { return }
            if let existing = windows[session.device.id] {
                existing.close()
                return
            }
        }
        show(session: session)
    }

    static func show(session: DeviceSession, frame: NSRect? = nil) {
        if let existing = windows[session.device.id] {
            if let frame {
                existing.window?.setFrame(frame, display: true)
            }
            existing.workspaceTracker.upsertFromWindow()
            existing.window?.makeKeyAndOrderFront(nil)
            return
        }
        let controller = TelnetMonitorWindowController(session: session)
        windows[session.device.id] = controller
        if let frame {
            controller.window?.setFrame(frame, display: false)
        }
        controller.showWindow(nil)
        controller.workspaceTracker.upsertFromWindow()
        controller.window?.makeKeyAndOrderFront(nil)
        controller.model.start()
        NSApp.activate(ignoringOtherApps: true)
    }

    static func captureOpenWindows() -> [WorkspaceWindowEntry] {
        windows.values.compactMap { controller in
            guard let window = controller.window else { return nil }
            return WorkspaceRestorer.entry(
                kind: .telnetMonitor,
                window: window,
                deviceID: controller.deviceID)
        }
    }

    private init(session: DeviceSession) {
        deviceID = session.device.id
        workspaceTracker = WorkspaceWindowTracker(
            kind: .telnetMonitor, deviceID: session.device.id)
        model = TelnetMonitorViewModel(session: session, columns: session.board316 ? 60 : 80)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 560),
            styleMask: [
                .titled, .closable, .miniaturizable, .resizable,
            ],
            backing: .buffered, defer: false)
        window.title = "\(session.device.name) Ultimate Menu"
        window.minSize = NSSize(width: 560, height: 360)
        window.isReleasedWhenClosed = false
        window.center()
        super.init(window: window)
        window.delegate = self
        window.contentViewController = NSHostingController(
            rootView: TelnetMonitorView(
                model: model,
                close: { [weak self] in self?.close() }))
        Stream64WindowPolicy.applyIndependentFullScreenSupport(to: window)
        workspaceTracker.attach(to: window)
    }

    required init?(coder: NSCoder) { nil }

    func windowWillClose(_ notification: Notification) {
        model.stop()
        workspaceTracker.noteClosed()
        Self.windows.removeValue(forKey: deviceID)
    }
}
