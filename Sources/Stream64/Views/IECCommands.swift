import SwiftUI

enum IECOperation: String, CaseIterable {
    case status = "Read status", path = "Current path", partition = "Change partition"
    case directory = "Change directory", create = "Make directory"
    case lock = "Lock file", unlock = "Unlock file", protect = "Protect image", unprotect = "Unprotect image"

    var needsName: Bool { [.directory, .create, .lock, .unlock].contains(self) }

    func program(bus: Int, number: Int, name: String) -> String? {
        guard (8...30).contains(bus), (1...255).contains(number) else { return nil }
        if needsName {
            guard !name.isEmpty, name.count <= 16, name != "$",
                  name.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || " ._-".contains($0)) })
            else { return nil }
        }
        let command: String
        switch self {
        case .status: command = ""
        case .path: command = "XPWD"
        case .partition: command = "CP\(number)"
        case .directory: command = "CD:\(name)"
        case .create: command = "MD:\(name)"
        case .lock: command = "EL:\(name)"
        case .unlock: command = "EU:\(name)"
        case .protect: command = "EL:$"
        case .unprotect: command = "EU:$"
        }
        return """
        10 OPEN15,\(bus),15\(command.isEmpty ? "" : ",\"\(command)\"")
        20 GET#15,A$:IF ST=0 THEN PRINT A$;:GOTO20
        30 PRINT A$:CLOSE15
        """
    }
}

struct IECCommands: View {
    @ObservedObject var session: DeviceSession
    @State private var drive: UltimateAPIClient.DriveInfo?
    @State private var operation = IECOperation.status
    @State private var number = 1
    @State private var name = ""
    @State private var message = ""
    @State private var confirm = false
    @State private var busy = false

    var body: some View {
        GroupBox("CMD DOS · command channel") {
            VStack(alignment: .leading) {
                HStack {
                    Picker("Operation", selection: $operation) {
                        ForEach(IECOperation.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    if operation.needsName { TextField("Exact CBM name", text: $name) }
                    if operation == .partition { Stepper("Partition \(number)", value: $number, in: 1...255) }
                    Button("Refresh Drive") { Task { await refresh() } }
                }
                if let drive, let bus = drive.busID {
                    Text("Device \(bus) · \(drive.enabled ? "Enabled" : "Off bus") · \(drive.lastError ?? "")")
                    ForEach(drive.partitions, id: \.id) { Text("\($0.id) · \($0.path)") }
                    if let program = operation.program(bus: bus, number: number, name: name) {
                        Text(program).font(.caption.monospaced()).textSelection(.enabled)
                        Button("Run Command on C64…") { confirm = true }
                            .disabled(!drive.enabled || busy || !session.isConnected)
                            .confirmationDialog("Replace the running program and execute \(operation.rawValue) on device \(bus)?", isPresented: $confirm) {
                                Button("Run Command", role: .destructive) { Task { await run(program, bus: bus) } }
                            }
                    } else { Text("Use 1–16 letters, numbers, spaces, dots, underscores or hyphens.") }
                }
                Text(message).font(.caption)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(6)
        }.task { await refresh() }
    }

    private func refresh() async {
        do {
            drive = try await session.api.fetchDrives().first(where: \.isSoftIEC)
            message = drive == nil ? "Software IEC unavailable" : "Enable IEC Drive and refresh before running. Results appear on the C64."
        } catch { drive = nil; message = error.localizedDescription }
    }

    private func run(_ source: String, bus: Int) async {
        busy = true
        defer { busy = false }
        await refresh()
        guard drive?.busID == bus, drive?.enabled == true else { return }
        do {
            let data = try BasicProgram.compile(source)
            message = await session.loadData(data, filename: "iec.prg") == nil ? "Transfer failed" : "See C64 display for drive response."
        } catch { message = error.localizedDescription }
    }
}
