import SwiftUI
import AppKit

struct BasicEditor: View {
    @ObservedObject var session: DeviceSession
    @State private var source = ""
    @State private var editor: NSTextView?
    @State private var status = ""
    @State private var busy = false
    @State private var table = false
    private var draft: String { "basicDraft.\(session.device.id)" }

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Button("Open BAS…") { open() }
                Button("Save BAS…") { save(program: false) }
                Button("Export PRG…") { save(program: true) }
                Spacer()
                Button("PETSCII") { table.toggle() }
                    .popover(isPresented: $table) { characters }
                Button("Check") {
                    do { status = "\(try BasicProgram.compile(source).count) bytes · ready to transfer" }
                    catch { status = error.localizedDescription }
                }
                Button("Run on C64") {
                    Task {
                        busy = true
                        defer { busy = false }
                        do {
                            let data = try BasicProgram.compile(source)
                            status = await session.loadData(data, filename: "editor.prg") == nil
                                ? "Transfer failed. See the viewer for details." : "Sent to \(session.device.name)"
                        } catch { status = error.localizedDescription }
                    }
                }.disabled(!session.isConnected || busy)
                    .help("Replaces the program running on this C64")
            }
            BasicText(source: $source, editor: $editor)
                .border(.secondary.opacity(0.3))
            Text(status.isEmpty ? "BASIC V2 · Use ? or pR for PRINT and {white} or {$05} in strings. Check validates encoding and line numbers." : status)
                .font(.caption).textSelection(.enabled)
        }.padding()
        .onAppear { source = UserDefaults.standard.string(forKey: draft) ?? "" }
        .onChange(of: source) { _, value in
            status = ""
            UserDefaults.standard.set(value, forKey: draft)
        }
    }

    private var characters: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8)) {
                ForEach(1...255, id: \.self) { i in
                    let byte = UInt8(i)
                    let tag = BasicProgram.tags.first { $0.value == byte }?.key ?? String(format: "$%02X", i)
                    Button {
                        table = false
                        editor?.insertText("{\(tag)}", replacementRange: editor?.selectedRange() ?? NSRange())
                    } label: {
                        VStack {
                            Text(String(PETSCIIGlyph.character(for: byte))).font(.title3)
                            Text(tag).font(.caption2).lineLimit(1)
                        }.frame(width: 56)
                    }.help("Insert {\(tag)}")
                }
            }.padding()
        }.frame(width: 660, height: 360)
    }

    private func open() {
        let panel = NSOpenPanel()
        panel.message = "Open UTF-8 BASIC source and replace the current draft."
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let text = try String(contentsOf: url, encoding: .utf8)
            guard text.utf8.count <= 256 * 1024, !text.contains("\0") else { status = "Choose BASIC text up to 256 KB."; return }
            source = text
        } catch { status = error.localizedDescription }
    }

    private func save(program: Bool) {
        do {
            let data = program ? try BasicProgram.compile(source) : Data(source.utf8)
            let panel = NSSavePanel()
            panel.nameFieldStringValue = program ? "program.prg" : "program.bas"
            guard panel.runModal() == .OK, let url = panel.url else { return }
            try data.write(to: url, options: .atomic)
            status = "Saved \(url.lastPathComponent)"
        } catch { status = error.localizedDescription }
    }
}

private struct BasicText: NSViewRepresentable {
    @Binding var source: String
    @Binding var editor: NSTextView?

    func makeCoordinator() -> Coordinator { Coordinator(source: $source) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        let text = scroll.documentView as! NSTextView
        text.isRichText = false
        text.allowsUndo = true
        text.isAutomaticQuoteSubstitutionEnabled = false
        text.isAutomaticDashSubstitutionEnabled = false
        text.isAutomaticTextReplacementEnabled = false
        text.isAutomaticSpellingCorrectionEnabled = false
        text.font = .monospacedSystemFont(ofSize: 15, weight: .regular)
        text.textContainerInset = NSSize(width: 8, height: 8)
        text.delegate = context.coordinator
        DispatchQueue.main.async { editor = text }
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let text = scroll.documentView as? NSTextView, text.string != source else { return }
        text.string = source
        context.coordinator.highlight(text)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        @Binding var source: String
        init(source: Binding<String>) { _source = source }
        private let syntax: NSRegularExpression = {
            let names = BasicProgram.keywords.filter { $0.count > 1 }.map(NSRegularExpression.escapedPattern(for:))
            return try! NSRegularExpression(pattern: #"(?im)(^\s*\d+)|(REM.*)|("[^"\n]*"?)|("# + names.joined(separator: "|") + #"|\?)"#)
        }()

        func textDidChange(_ notification: Notification) {
            guard let text = notification.object as? NSTextView else { return }
            source = text.string
            highlight(text)
        }

        func highlight(_ text: NSTextView) {
            let range = NSRange(location: 0, length: text.string.utf16.count)
            text.layoutManager?.removeTemporaryAttribute(.foregroundColor, forCharacterRange: range)
            for match in syntax.matches(in: text.string, range: range) {
                let colors: [NSColor] = [.systemOrange, .secondaryLabelColor, .systemGreen, .systemBlue]
                if let group = (1...4).first(where: { match.range(at: $0).location != NSNotFound }) {
                    text.layoutManager?.addTemporaryAttribute(.foregroundColor, value: colors[group-1], forCharacterRange: match.range)
                }
            }
        }
    }
}
