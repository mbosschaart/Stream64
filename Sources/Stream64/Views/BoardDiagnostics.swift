import SwiftUI
import Network

@MainActor
final class BoardLog: ObservableObject {
    @Published private(set) var messages: [String] = []
    @Published private(set) var listening = false
    @Published private(set) var status = ""
    private var listener: NWListener?
    private var connections = [ObjectIdentifier: NWConnection]()
    private var pending = [String]()
    private var flush: Task<Void, Never>?

    func start(host: String) {
        guard listener == nil else { return }
        guard let source = IPv4Address(host) else { status = "Connect by IPv4 address to filter log senders."; return }
        do {
            let socket = try NWListener(using: .udp, on: .any)
            listener = socket
            listening = true
            status = "Opening UDP listener…"
            socket.stateUpdateHandler = { [weak self, weak socket] state in
                MainActor.assumeIsolated {
                    guard let self, let socket, self.listener === socket else { return }
                    switch state {
                    case .ready:
                        if let port = socket.port, let ip = LocalNetwork.primaryIPv4Address(reachingDevice: host) {
                            self.status = "\(ip):\(port.rawValue)"
                        }
                    case .failed(let error):
                        self.stop()
                        self.status = error.localizedDescription
                    default: break
                    }
                }
            }
            socket.newConnectionHandler = { [weak self, weak socket] connection in
                MainActor.assumeIsolated {
                    guard let self, let socket, self.listener === socket,
                          case .hostPort(.ipv4(let remote), _) = connection.endpoint,
                          remote.rawValue == source.rawValue, self.connections.count < 8
                    else { connection.cancel(); return }
                    self.connections[ObjectIdentifier(connection)] = connection
                    connection.start(queue: .main)
                    self.receive(connection)
                }
            }
            socket.start(queue: .main)
        } catch { status = error.localizedDescription }
    }

    private func receive(_ connection: NWConnection) {
        connection.receiveMessage { [weak self] data, _, _, error in
            MainActor.assumeIsolated {
                guard let self, self.connections[ObjectIdentifier(connection)] != nil else { return }
                if error != nil {
                    self.connections.removeValue(forKey: ObjectIdentifier(connection))
                    connection.cancel()
                    return
                }
                if let data { self.append(data) }
                self.receive(connection)
            }
        }
    }

    func append(_ data: Data) {
        pending.append(String(decoding: data.prefix(2048), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
        if pending.count > 500 { pending.removeFirst() }
        guard flush == nil else { return }
        flush = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(200))
            guard let self, !Task.isCancelled else { return }
            self.messages = Array((self.messages + self.pending).suffix(500))
            self.pending.removeAll()
            self.flush = nil
        }
    }

    func clear() { pending.removeAll(); messages.removeAll() }
    func stop() {
        listener?.cancel()
        listener = nil
        for connection in connections.values { connection.cancel() }
        connections.removeAll()
        listening = false
        status = "Stopped. Clear or restore Log to Syslog Server on the board."
    }
}

struct BoardDiagnostics: View {
    @ObservedObject var session: DeviceSession
    @ObservedObject var log: BoardLog
    @State private var summary = ""
    @State private var query = ""
    @State private var iecOnly = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                HStack {
                    Text("Network").font(.headline)
                    Spacer()
                    Button("Check Connection") { Task { await refresh() } }
                }
                Text(summary).font(.callout.monospaced()).textSelection(.enabled)
                GroupBox("Syslog · recent 500 datagrams") {
                    VStack(alignment: .leading) {
                        HStack {
                            Button(log.listening ? "Stop" : "Listen") {
                                if log.listening { log.stop() } else { log.start(host: session.device.host) }
                            }
                            Text(log.status).textSelection(.enabled)
                            Spacer()
                            Button("Clear") { log.clear() }
                        }
                        Text("Copy the listener address into Log to Syslog Server and apply. Enable Log Every Operation under Software IEC for drive traffic. Restore both settings when done.")
                            .font(.caption).foregroundStyle(.secondary)
                        HStack {
                            TextField("Filter messages", text: $query)
                            Toggle("Software IEC only", isOn: $iecOnly)
                        }
                        ScrollView {
                            Text(verbatim: log.messages.reversed().filter { (!iecOnly || $0.contains("SoftIEC:")) && (query.isEmpty || $0.localizedCaseInsensitiveContains(query)) }.joined(separator: "\n"))
                                .font(.caption.monospaced()).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                        }.frame(height: 155)
                    }.padding(6)
                }
                FirmwareSettingSection(api: session.api, category: "Network Settings", title: "Logging & time",
                    keys: ["Log to Syslog Server","TimeZone","SNTP Enable","Time Server 1","Time Server 2","Time Server 3"])
                FirmwareSettingSection(api: session.api, category: "User Interface Settings", title: "File browser",
                    keys: ["Filename view"])
            }.padding()
        }.task { await refresh() }
    }

    private func refresh() async {
        let api = session.api
        let host = session.device.host
        let start = Date()
        do {
            let info = try await api.fetchInfo()
            let ms = Int(Date().timeIntervalSince(start) * 1000)
            var lines = ["\(info.connectionDescription) · \(host) · HTTP \(ms) ms"]
            if let local = LocalNetwork.primaryInterface(reachingDevice: host) {
                let medium = LocalNetwork.isWiFiInterface(named: local.name) ? "Wi-Fi" : "Wired / other"
                lines.append("Mac \(local.address) · \(local.name) · \(medium)")
            }
            for category in ["Ethernet Settings", "WiFi settings"] {
                guard let items = try? await api.fetchConfigItems(category: category) else { continue }
                let keys = ["WiFi Enabled", "Use DHCP", "Status", "Connected to", "Active IP address"]
                let details = items.filter { keys.contains($0.key) }.map { "\($0.key) \($0.value)" }
                if !details.isEmpty { lines.append(category + " · " + details.joined(separator: " · ")) }
            }
            summary = lines.joined(separator: "\n")
        } catch { summary = error.localizedDescription }
    }
}
