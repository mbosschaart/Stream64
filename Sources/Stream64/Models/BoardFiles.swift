import Foundation

enum BoardFiles {
    static func displayName(_ name: String) -> String {
        name.replacing(#/\{(?:[0-9A-Fa-f]{2})+\}/#) { match in
            var hex = match.output.dropFirst().dropLast()
            var result = ""
            while !hex.isEmpty {
                guard let byte = UInt8(hex.prefix(2), radix: 16),
                      byte >= 32, !(127...159).contains(byte) else { return String(match.output) }
                hex = hex.dropFirst(2)
                switch byte {
                case 0xC1...0xDA: result.append(Character(UnicodeScalar(byte - 128)))
                case 0x41...0x5A: result.append(Character(UnicodeScalar(byte + 32)))
                case 0x5C: result.append("£")
                case 0x5E: result.append("↑")
                case 0x5F: result.append("←")
                default: result.append(PETSCIIGlyph.character(for: byte))
                }
            }
            return result
        }
    }

    static func saves(for title: FilesystemItem, in items: [FilesystemItem]) -> [FilesystemItem] {
        guard title.kind == .crt else { return [] }
        let name = title.name.lowercased()
        let stem = (name as NSString).deletingPathExtension
        return items.filter { item in
            guard item.kind == .regular, item.endpoint == title.endpoint, item.path.parent == title.path.parent,
                  ["sram", "eeprom"].contains(item.fileExtension) else { return false }
            let base = (item.name.lowercased() as NSString).deletingPathExtension
            return base == stem || base == name
        }
    }

    static func cartridgeInfo(_ data: Data) -> String? {
        guard data.count >= 64, data.starts(with: "C64 CARTRIDGE   ".utf8) else { return nil }
        let type = data.dropFirst(22).prefix(2).reduce(0) { $0 * 256 + Int($1) }
        switch type {
        case 87: return "Type 87 is Magic Desk Plus in 3.16. If this is an older TwoMegabyter cartridge, it needs type 88. Verify its origin before changing the header."
        case 88: return "Type 88 · TwoMegabyter"
        default: return "CRT type \(type)"
        }
    }
}
