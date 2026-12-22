import SwiftUI

/// Live picture and CRT adjustments for a single device.
struct PictureControlsView: View {
    let display: DisplaySettings
    let onDone: () -> Void

    @State private var values: PictureValues
    @StateObject private var profiles: PictureProfileStore
    @State private var selection: UUID?

    init(
        display: DisplaySettings,
        onDone: @escaping () -> Void = {}
    ) {
        self.display = display
        self.onDone = onDone
        let current = PictureValues(display)
        let store = PictureProfileStore(deviceID: display.deviceID)
        _values = State(initialValue: current)
        _profiles = StateObject(wrappedValue: store)
        _selection = State(initialValue: store.profiles.first { $0.values == current }?.id)
    }

    var body: some View {
        VStack(spacing: 0) {
            PictureProfileBar(store: profiles, values: $values,
                              selection: $selection, display: display)
            Divider()
            Form {
                Section {
                    control("Brightness", value: $values.brightness)
                    control("Color", value: $values.color)
                    control("Tint", value: $values.tint)
                    control("Contrast", value: $values.contrast)
                } header: {
                    Text("Picture")
                } footer: {
                    Text(
                        "The center position is neutral. In CRT modes, higher "
                            + "brightness lifts the raster and stronger contrast "
                            + "drives highlights; both increase phosphor glow. "
                            + "Bloom controls the light spreading."
                    )
                }

                Section {
                    control("Scanlines", value: $values.scanlineStrength)
                    control("Bloom", value: $values.bloomAmount)
                    control("Phosphor Mask", value: $values.maskIntensity)
                    control("Barrel Distortion", value: $values.barrelDistortion)
                    Toggle("Glass reflection", isOn: $values.reflection)
                        .disabled(!isCRTTube)
                    Picker("Mask type", selection: $values.maskType) {
                        ForEach(CRTMaskType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .disabled(display.filterMode != .crt && !isCRTTube)
                    Picker("Phosphor pitch", selection: $values.bezelStyle) {
                        ForEach(BezelChoice.allCases) { choice in
                            Text(choice.rawValue).tag(choice)
                        }
                    }
                    .disabled(!isCRTTube)
                } header: {
                    Text("CRT Optics")
                } footer: {
                    Text(
                        "Center is the previous hardcoded CRT look. Lower "
                            + "values soften the effect; the right half "
                            + "ramps up to about 4× that strength. Glass "
                            + "reflection and phosphor pitch apply in CRT "
                            + "Tube mode."
                    )
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Button("Reset to Neutral") {
                    values.brightness = 0.5
                    values.color = 0.5
                    values.tint = 0.5
                    values.contrast = 0.5
                    values.scanlineStrength = 0.5
                    values.bloomAmount = 0.5
                    values.maskIntensity = 0.5
                    values.barrelDistortion = 0.5
                }
                Spacer()
                Button("Done") { onDone() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .frame(width: 440, height: 700)
        .navigationTitle("Picture Controls")
        .onChange(of: values) { values.preview(on: display) }
        .onDisappear { values.apply(to: display) }
    }

    private var isCRTTube: Bool {
        display.filterMode == .crtTube
    }

    private func control(
        _ label: String,
        value: Binding<Double>
    ) -> some View {
        LabeledContent {
            HStack(spacing: 10) {
                Slider(value: value, in: 0...1)
                    .frame(width: 230)
                Text(value.wrappedValue, format: .percent.precision(.fractionLength(0)))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 42, alignment: .trailing)
            }
        } label: {
            Text(label)
        }
    }
}

private struct PictureProfileBar: View {
    @ObservedObject var store: PictureProfileStore
    @Binding var values: PictureValues
    @Binding var selection: UUID?
    let display: DisplaySettings
    @State private var name = ""
    @State private var editingName = false
    @State private var renaming = false
    @State private var confirmingDelete = false

    private var selected: PictureProfile? {
        store.profiles.first { $0.id == selection }
    }

    var body: some View {
        HStack {
            Menu {
                ForEach(store.profiles) { profile in
                    Button {
                        selection = profile.id
                        values = profile.values
                        values.apply(to: display)
                    } label: {
                        if profile.id == selection && profile.values == values {
                            Label(profile.name, systemImage: "checkmark")
                        } else {
                            Text(profile.name)
                        }
                    }
                }
            } label: {
                Text(selected.map { $0.name + ($0.values == values ? "" : " (modified)") }
                    ?? "Current settings")
                    .lineLimit(1)
            }
            .disabled(store.profiles.isEmpty)
            .accessibilityLabel("Picture profile")

            Button("Save As…") {
                name = ""
                renaming = false
                editingName = true
            }
            Menu {
                Button("Update Profile") {
                    if let selection { store.update(selection, values: values) }
                }
                .disabled(selected?.values == values)
                Button("Rename…") {
                    name = selected?.name ?? ""
                    renaming = true
                    editingName = true
                }
                Divider()
                Button("Delete…", role: .destructive) { confirmingDelete = true }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .disabled(selected == nil)
            .help("Update, rename or delete the selected profile")
            .accessibilityLabel("Manage picture profile")
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .sheet(isPresented: $editingName) {
            VStack(alignment: .leading, spacing: 12) {
                Text(renaming ? "Rename Picture Profile" : "Save Picture Profile")
                    .font(.headline)
                TextField("Profile name", text: $name)
                let valid = store.validName(name, excluding: renaming ? selection : nil) != nil
                Text(!valid && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                     ? "This device already has a profile with that name."
                     : "Enter a unique name for this device.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                HStack {
                    Spacer()
                    Button("Cancel") { editingName = false }
                        .keyboardShortcut(.cancelAction)
                    Button(renaming ? "Rename" : "Save") {
                        if renaming, let selection {
                            store.rename(selection, to: name)
                        } else {
                            selection = store.create(name: name, values: values)
                        }
                        editingName = false
                    }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!valid)
                }
            }
            .padding(20)
            .frame(width: 350)
        }
        .alert("Delete “\(selected?.name ?? "")”?", isPresented: $confirmingDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                if let selection { store.delete(selection) }
                selection = nil
            }
        } message: {
            Text("Your current picture settings will stay in place.")
        }
    }
}

/// Owns one movable non-modal controls panel per device. A sheet is
/// intentionally not used: sheets cannot move and dim/deactivate the viewer
/// whose picture the user is trying to adjust.
@MainActor
final class PictureControlsPanelController:
    NSWindowController, NSWindowDelegate {
    private static var panels: [
        UUID: PictureControlsPanelController
    ] = [:]

    private let deviceID: UUID
    private let workspaceTracker: WorkspaceWindowTracker

    static func show(display: DisplaySettings, frame: NSRect? = nil) {
        if let existing = panels[display.deviceID],
           let window = existing.window {
            if let frame {
                window.setFrame(frame, display: true)
            }
            existing.workspaceTracker.upsertFromWindow()
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let controller = PictureControlsPanelController(display: display)
        panels[display.deviceID] = controller
        if let frame {
            controller.window?.setFrame(frame, display: false)
        }
        controller.showWindow(nil)
        controller.workspaceTracker.upsertFromWindow()
        controller.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    static func captureOpenWindows() -> [WorkspaceWindowEntry] {
        panels.values.compactMap { controller in
            guard let window = controller.window else { return nil }
            return WorkspaceRestorer.entry(
                kind: .pictureControls,
                window: window,
                deviceID: controller.deviceID)
        }
    }

    private init(display: DisplaySettings) {
        deviceID = display.deviceID
        workspaceTracker = WorkspaceWindowTracker(
            kind: .pictureControls, deviceID: display.deviceID)
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 440, height: 620),
            styleMask: [.titled, .closable, .utilityWindow],
            backing: .buffered,
            defer: false
        )
        panel.title = "Picture Controls"
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.center()

        super.init(window: panel)
        panel.delegate = self
        panel.contentViewController = NSHostingController(
            rootView: PictureControlsView(
                display: display,
                onDone: { [weak self] in self?.close() }
            )
        )
        workspaceTracker.attach(to: panel)
    }

    required init?(coder: NSCoder) {
        nil
    }

    func windowWillClose(_ notification: Notification) {
        workspaceTracker.noteClosed()
        Self.panels.removeValue(forKey: deviceID)
    }
}
