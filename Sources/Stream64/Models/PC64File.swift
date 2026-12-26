import Foundation

/// PC64 wraps a C64 file in a 26-byte header. Only P00 contains a runnable PRG.
struct PC64File: Equatable {
    let name: String
    let payload: Data
    let kind: String
    let recordLength: UInt8?
    static func accepts(_ ext: String) -> Bool {
        ext.lowercased().wholeMatch(of: #/[psur][0-9]{2}/#) != nil
    }
    static func programExtension(_ filename: String) -> String {
        let ext = (filename as NSString).pathExtension.lowercased()
        return accepts(ext) && ext.hasPrefix("p") ? "p00" : ext
    }

    init(data: Data, filename: String) throws {
        let kind = (filename as NSString).pathExtension.lowercased()
        guard Self.accepts(kind), data.count >= 26,
              Array(data.prefix(8)) == Array("C64File\0".utf8) else {
            throw FileSystemError.invalidResponse("Invalid PC64 header")
        }
        let bytes = data.dropFirst(8).prefix(17).prefix { $0 != 0 }
        let name = bytes.map { byte -> Character in
            let value = byte == 0xA0 ? 32 : (byte >= 0xC1 && byte <= 0xDA ? byte - 128 : byte)
            return Character(UnicodeScalar(value))
        }
        self.name = String(name).trimmingCharacters(in: .whitespacesAndNewlines)
        self.kind = kind
        payload = Data(data.dropFirst(26))
        recordLength = kind.hasPrefix("r") ? data[data.startIndex + 25] : nil
        if kind.hasPrefix("p"), (data[data.startIndex + 25] != 0 || payload.count < 2) {
            throw FileSystemError.invalidResponse("P00 has no valid PRG payload")
        }
    }

    func programData() throws -> Data {
        guard kind.hasPrefix("p") else { throw FileSystemError.unsupported("Running a \(kind.uppercased()) file") }
        return payload
    }
}
