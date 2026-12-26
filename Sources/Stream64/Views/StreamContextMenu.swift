import SwiftUI

/// Right-click menu with the full per-stream control set — connection,
/// machine controls, file actions, and this device's display settings.
/// Attached to the video surface in both single view and grid tiles, so
/// the menu always controls the stream under the pointer.
///
/// Also embedded in the macOS **Stream** menu bar dropdown via
/// `StreamSessionCommands` (same items, selected device).
///
/// Hosts (`ViewerPane` / `ViewerTile`) must not observe `DeviceSession`
/// on the same view that owns `.contextMenu` — session fps / presentFPS
/// publishes would rebuild the host and dismiss this menu mid-selection.
struct StreamContextMenu: View {
    /// Deliberately NOT @ObservedObject: menu items read state once when
    /// the menu opens. Observing would re-render the open menu on every
    /// session publish (fps ticks each second), which collapses submenus
    /// while the user is traversing them.
    let session: DeviceSession
    /// Observed, unlike the session: these change only on user action, and
    /// without observation SwiftUI keeps serving the menu built from the old
    /// values, so a toggle stays ticked after being switched off.
    @ObservedObject var display: DisplaySettings
    @ObservedObject var input: InputSettings
    @EnvironmentObject var settings: AppSettings
    /// Host view's power-off path (shows the confirmation dialog when the
    /// preference asks for it).
    let requestPowerOff: () -> Void
    let requestPictureControls: () -> Void
    let monitorCaseVisible: Bool

    init(
        session: DeviceSession,
        monitorCaseVisible: Bool = false,
        requestPictureControls: @escaping () -> Void = {},
        requestPowerOff: @escaping () -> Void
    ) {
        self.session = session
        self._display = ObservedObject(wrappedValue: session.display)
        self._input = ObservedObject(wrappedValue: session.input.settings)
        self.monitorCaseVisible = monitorCaseVisible
        self.requestPictureControls = requestPictureControls
        self.requestPowerOff = requestPowerOff
    }

    /// Binding into the observed display settings.
    private func bind<T>(_ keyPath: ReferenceWritableKeyPath<DisplaySettings, T>) -> Binding<T> {
        Binding(get: { display[keyPath: keyPath] },
                set: { display[keyPath: keyPath] = $0 })
    }

    private func inputBind<T>(
        _ keyPath: ReferenceWritableKeyPath<InputSettings, T>
    ) -> Binding<T> {
        Binding(
            get: { input[keyPath: keyPath] },
            set: { input[keyPath: keyPath] = $0 })
    }

    var body: some View {
        // Native menus need their enabled state while SwiftUI constructs the
        // items. An onAppear mutation can arrive too late (or not run for
        // menu content), leaving connected grid tiles with disabled actions.
        // Read the clicked session directly, without subscribing to FPS ticks.
        let isConnectedSnapshot = session.isConnected
        Group {
        // Connection
        if isConnectedSnapshot {
            Button("Disconnect", systemImage: "bolt.slash") {
                Task { await session.disconnect() }
            }
            if session.isStreaming {
                Button("Stop Streaming", systemImage: "stop.circle") {
                    Task { await session.stopStreams() }
                }
            } else {
                Button("Start Streaming", systemImage: "dot.radiowaves.left.and.right") {
                    Task { await session.restartStreams() }
                }
            }
        } else {
            if session.canWake {
                Button("Wake C64", systemImage: "sun.max") { Task { await session.wake() } }
            }
            Button("Connect", systemImage: "bolt") {
                Task { await session.connect() }
            }
        }

        Divider()

        // Machine control
        Button("Reset C64", systemImage: "arrow.counterclockwise") {
            Task { await session.reset() }
        }
        .disabled(!isConnectedSnapshot)

        Button(session.isPaused ? "Resume" : "Pause",
               systemImage: session.isPaused ? "play.fill" : "pause.fill") {
            Task { await session.togglePause() }
        }
        .disabled(!isConnectedSnapshot)

        Menu("Power", systemImage: "power") {
            Button("Reboot Ultimate", systemImage: "power.circle") {
                Task { await session.reboot() }
            }
            .disabled(!isConnectedSnapshot)
            Button("Power Off…", systemImage: "power", role: .destructive) {
                requestPowerOff()
            }
            .disabled(!isConnectedSnapshot)
        }

        Button("Save Screenshot…", systemImage: "camera") {
            session.saveScreenshot()
        }
        .disabled(!isConnectedSnapshot)

        Button(
            session.isRecording ? "Stop Recording" : "Record Movie…",
            systemImage: session.isRecording ? "stop.circle.fill" : "record.circle"
        ) {
            session.toggleRecording()
        }
        .disabled(!isConnectedSnapshot)

        Button("Assembly64…", systemImage: "books.vertical") {
            Stream64ToolWindows.showAssembly64()
        }

        Button("HVSC Browser…", systemImage: "music.note.list") {
            Stream64ToolWindows.showHVSC()
        }

        Button("File Manager…", systemImage: "rectangle.split.2x1") {
            Stream64ToolWindows.showFileManager()
        }

        Button("Drive Bay…", systemImage: "externaldrive") {
            DriveBayWindowController.show(session: session)
        }
        .disabled(!isConnectedSnapshot)

        Button("Device Controls…", systemImage: "slider.horizontal.3") {
            FirmwareControlsWindowController.show(session: session)
        }.disabled(!isConnectedSnapshot)

        Button("Ultimate Config…", systemImage: "gearshape.2") {
            UltimateConfigWindowController.show(session: session)
        }
        .disabled(!isConnectedSnapshot)

        Button("Memory Console…", systemImage: "memorychip") {
            MemoryConsoleWindowController.show(session: session)
        }
        .disabled(!isConnectedSnapshot)

        if session.supportsDebugFeatures {
            Button("Debug Trace…", systemImage: "waveform.path.ecg") {
                DebugTraceWindowController.show(session: session)
            }
            .disabled(!isConnectedSnapshot)
        }
        if session.supportsDebugFeatures || session.board316 {
            Button("Ultimate Menu…", systemImage: "terminal") {
                TelnetMonitorWindowController.performMenuCommand(
                    session: session, event: NSApp.currentEvent)
            }
            .keyboardShortcut("§", modifiers: .command)
            .disabled(!isConnectedSnapshot)
        }

        // Keep visualization access visible while the asynchronous debug
        // capability probe settles. The window itself will report a trace
        // failure if this device ultimately lacks debug support.
        SIDVisualizationsMenu(session: session)
            .disabled(!isConnectedSnapshot)

        Divider()

        // Display settings — this stream only
        Menu("Scaling", systemImage: "arrow.up.left.and.arrow.down.right") {
            Picker("Scaling", selection: bind(\.scalingMode)) {
                ForEach(ScalingMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }

        Menu("Filter", systemImage: "camera.filters") {
            Picker("Filter", selection: bind(\.filterMode)) {
                ForEach(FilterMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }

        Menu("Input Signal", systemImage: "antenna.radiowaves.left.and.right") {
            Picker("Input Signal", selection: bind(\.tubeInput)) {
                ForEach(TubeInput.allCases) { input in
                    Text(input.rawValue).tag(input)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }
        .disabled(!isCRTFilter)

        Menu("Screen Color", systemImage: "circle.lefthalf.filled") {
            Picker("Screen Color", selection: bind(\.crtScreenColor)) {
                ForEach(CRTScreenColor.allCases) { color in
                    Text(color.rawValue).tag(color)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }
        .disabled(!isCRTFilter)

        Toggle("Dirty Glass", systemImage: "aqi.medium",
               isOn: bind(\.crtDirtyGlass))
            .disabled(!isCRTFilter)

        Menu("Palette", systemImage: "paintpalette") {
            PaletteContextPicker(display: display)
        }

        Toggle("Show Frame Rate", isOn: bind(\.showFPS))
        Toggle("Show Stream Health", isOn: bind(\.showStreamDiagnostics))

        if isCRTFilter && !monitorCaseVisible {
            Button("Picture Controls…", systemImage: "slider.horizontal.3") {
                requestPictureControls()
            }
        }

        Divider()

        Menu("Input", systemImage: "gamecontroller") {
            Toggle(
                "Capture Keyboard",
                isOn: $settings.captureKeyboardWhenFocused)
            Toggle("Mouse Input", isOn: inputBind(\.mouseEnabled))
                .disabled(!input.mouseAvailable || input.capability != .supported || input.transport == .legacy)
            Picker("Keymap", selection: inputBind(\.keymap)) {
                ForEach(C64KeymapChoice.allCases) {
                    Text($0.rawValue).tag($0)
                }
            }
            Toggle(
                "Joystick Mode (F10)",
                isOn: inputBind(\.joystickEnabled))
                .disabled(input.capability != .supported)
            Picker("Joystick Port", selection: inputBind(\.joystickPort)) {
                Text("Port 1").tag(1)
                Text("Port 2").tag(2)
            }
            Picker(
                "Fire Key",
                selection: inputBind(\.joystickFireKey)
            ) {
                ForEach(JoystickFireKey.allCases) {
                    Text($0.rawValue).tag($0)
                }
            }
            Text(input.capability.label)
            Button("Recheck Input Capability") {
                Task { await session.input.probeCapability() }
            }
        }
        }
    }

    private var isCRTFilter: Bool {
        display.filterMode == .crt || display.filterMode == .crtTube
    }
}

private struct PaletteContextPicker: View {
    @ObservedObject var display: DisplaySettings
    @ObservedObject private var library = PaletteLibrary.shared

    var body: some View {
        Section("Built-in") {
            ForEach((display.supportsLivePalette ? [PaletteChoice.live] : []) + PaletteChoice.builtInCases) { palette in
                Button {
                    display.palette = palette
                } label: {
                    Label(
                        palette.rawValue,
                        systemImage: display.palette == palette ? "checkmark" : "")
                }
            }
        }
        Section("Custom") {
            if library.palettes.isEmpty {
                Text("No custom palettes")
            } else {
                ForEach(library.palettes) { palette in
                    Button {
                        display.palette = .custom
                        display.selectedCustomPaletteID = palette.id
                    } label: {
                        Label(
                            palette.name,
                            systemImage: display.palette == .custom
                                && display.selectedCustomPaletteID == palette.id
                                ? "checkmark" : "")
                    }
                }
            }
        }
    }
}

/// SID visualization submenu shared by the stream context menu, menu bar,
/// and toolbar.
struct SIDVisualizationsMenu: View {
    let session: DeviceSession

    var body: some View {
        Menu("SID Visualizations", systemImage: "waveform") {
            ForEach(SIDVisualizationMode.activeModes) { mode in
                Button {
                    SIDOscilloscopeWindowController.showNewWindow(
                        session: session, mode: mode)
                } label: {
                    Label(mode.displayName, systemImage: mode.systemImage)
                }
            }
            Divider()
            Button("Open All in Grid", systemImage: "square.grid.3x3") {
                session.openAllSIDVisualizations()
            }
            Button("Close All Visualizations", systemImage: "xmark.circle") {
                session.closeAllSIDVisualizations()
            }
            .disabled(!session.hasOpenSIDWindows)
            Divider()
            Button("Save Window Layout", systemImage: "square.and.arrow.down") {
                session.saveWindowLayout()
            }
            Button("Restore Window Layout", systemImage: "square.and.arrow.up") {
                session.restoreWindowLayout()
            }
            .disabled(!session.hasSavedWindowLayout)
        }
    }
}

/// Menu bar **Stream** dropdown — same actions as the video right-click menu,
/// targeting `DeviceStore.selectedDevice` (not window focus). Focus-based
/// lookup goes nil when the full-screen viewer lives on another Space and
/// the user is back on the desktop.
struct StreamSessionCommands: Commands {
    @ObservedObject var deviceStore: DeviceStore
    @ObservedObject var settings: AppSettings
    @ObservedObject var sessionManager: SessionManager

    var body: some Commands {
        CommandMenu("Stream") {
            if let device = deviceStore.selectedDevice {
                let session = sessionManager.session(
                    for: device, settings: settings)
                StreamContextMenu(
                    session: session,
                    requestPictureControls: {
                        PictureControlsPanelController.show(
                            display: session.display)
                    },
                    requestPowerOff: {
                        NotificationCenter.default.post(
                            name: .powerOffRequested, object: session)
                    }
                )
                .environmentObject(settings)
            } else {
                Text("No Device Selected")
                    .disabled(true)
            }
        }
    }
}
