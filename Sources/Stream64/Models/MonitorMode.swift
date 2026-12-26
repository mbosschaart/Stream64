import Foundation

enum MonitorMode: Equatable {
    case browser, memory, assembly, debugging, blocked

    init(lines: [String]) {
        let text = lines.joined(separator: "\n")
        guard let header = lines.prefix(4).first(where: { $0.contains(#/MONITOR (ASM|HEX|ASC|BIN|SCR)( [UL]\/[UG])? \$[0-9A-F]{4}/#) }) else {
            self = text.contains("Ultimate") && text.contains("F3=HELP") && !text.contains("HELP ASM") ? .browser : .blocked
            return
        }
        guard !header.contains("Edit"), !text.contains("Lbl"), !text.contains("BREAKPOINTS"),
              !text.contains("RETURN jumps") else { self = .blocked; return }
        if header.contains("MONITOR ASM $") {
            self = header.contains("Dbg") ? .debugging : .assembly
        } else {
            self = header.contains("Dbg") ? .blocked : .memory
        }
    }

    var commands: [(String, UInt8)] {
        switch self {
        case .browser: return [("Monitor", 15), ("PETSCII Names", 16)]
        case .memory: return [("Debug", 68), ("Assembly", 65), ("Jump…", 74)]
        case .assembly: return [("Debug", 68), ("Jump…", 74), ("Assemble", 69)]
        case .debugging:
            return [("Into", 84), ("Over", 68), ("Out", 85), ("Continue", 71),
                    ("Run to Cursor", 75), ("Toggle Break", 80), ("Breakpoints", 16)]
        case .blocked: return []
        }
    }
}
