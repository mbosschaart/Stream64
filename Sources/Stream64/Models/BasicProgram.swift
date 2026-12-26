import Foundation

/// Commodore BASIC V2, token order $80 ... $CB.
enum BasicProgram {
    static let keywords = """
    END FOR NEXT DATA INPUT# INPUT DIM READ LET GOTO RUN IF RESTORE GOSUB RETURN REM STOP ON WAIT LOAD SAVE VERIFY DEF POKE PRINT# PRINT CONT LIST CLR CMD SYS OPEN CLOSE GET NEW TAB( TO FN SPC( THEN NOT STEP + - * / ^ AND OR > = < SGN INT ABS USR FRE POS SQR RND LOG EXP COS SIN TAN ATN PEEK LEN STR$ VAL ASC CHR$ LEFT$ RIGHT$ MID$ GO
    """.split(separator: " ").map(String.init)
    static let tags: [String: UInt8] = [
        "black":144, "white":5, "red":28, "cyan":159, "purple":156, "green":30,
        "blue":31, "yellow":158, "orange":129, "brown":149, "light red":150, "dark grey":151,
        "grey":152, "light green":153, "light blue":154, "light grey":155, "clear":147,
        "home":19, "down":17, "up":145, "right":29, "left":157, "rvon":18, "rvof":146,
        "space":32, "return":13, "lower":14, "upper":142, "pi":255
    ]
    struct Issue: LocalizedError {
        let line: String
        let reason: String
        var errorDescription: String? { "Line \(line) — \(reason)" }
    }

    static func compile(_ source: String) throws -> Data {
        var result = Data([1, 8])
        var previous = -1
        for (index, raw) in source.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).enumerated() {
            let line = raw.drop(while: { $0.isWhitespace })
            if line.isEmpty { continue }
            let digits = line.prefix(while: { $0.isNumber })
            guard let number = Int(digits), number <= 63999 else {
                throw Issue(line: "at row \(index + 1)", reason: "Expected a number from 0 to 63999")
            }
            func issue(_ reason: String) -> Issue { Issue(line: String(number), reason: reason) }
            guard number > previous else { throw issue("Use distinct, ascending line numbers") }
            previous = number
            var text = line.dropFirst(digits.count).drop(while: { $0.isWhitespace })
            guard !text.isEmpty else { throw issue("Missing statement") }
            var body = [UInt8]()
            var quoted = false, literal = false, comment = false
            while let c = text.first {
                if c == "{" {
                    guard let end = text.firstIndex(of: "}") else { throw issue("Unclosed PETSCII tag") }
                    let name = text[text.index(after: text.startIndex)..<end].lowercased()
                    let value = tags[name] ?? (name.hasPrefix("$") ? UInt8(name.dropFirst(), radix: 16) : nil)
                    guard let value, value > 0 else { throw issue("Invalid PETSCII tag {\(name)}") }
                    body.append(value)
                    text = text[text.index(after: end)...]
                    continue
                }
                if !comment && !quoted && !literal {
                    if c == "?" { body.append(0x99); text.removeFirst(); continue }
                    if let (token, length) = token(at: text) {
                        body.append(token)
                        comment = token == 0x8f
                        literal = token == 0x83
                        text = text.dropFirst(length)
                        continue
                    }
                }
                if !comment {
                    if c == "\"" { quoted.toggle() }
                    if !quoted && c == ":" { literal = false }
                }
                if let byte = c.asciiValue, (32...126).contains(byte) {
                    body.append((97...122).contains(byte) ? byte - 32 : byte)
                } else if let byte = ["£":92, "↑":94, "←":95, "π":255, "\t":32][String(c)] {
                    body.append(UInt8(byte))
                } else { throw issue("Unsupported character \(c)") }
                text.removeFirst()
            }
            guard body.first.map({ $0 >= 128 || (65...90).contains($0) || $0 == 58 }) == true else {
                throw issue("Expected a BASIC statement")
            }
            guard body.count <= 250 else { throw issue("Tokenized line exceeds 250 bytes") }
            let next = 0x0801 + result.count - 2 + body.count + 5
            guard next + 2 <= 0xA000 else { throw issue("Program exceeds BASIC memory") }
            for value in [next, number] { result.append(UInt8(value & 255)); result.append(UInt8(value >> 8)) }
            result.append(contentsOf: body)
            result.append(0)
        }
        guard previous >= 0 else { throw Issue(line: "1", reason: "Enter a program") }
        result.append(contentsOf: [0,0])
        return result
    }

    private static let words = keywords.enumerated().map { (UInt8(128 + $0.offset), $0.element) }
    private static func token(at text: Substring) -> (UInt8, Int)? {
        let prefix = text.prefix(7)
        let upper = prefix.uppercased()
        let full = words.first(where: { upper.hasPrefix($0.1) })
        // A shifted final letter abbreviates a keyword. PRINT and INPUT take
        // precedence over their channel forms.
        let lower = prefix.prefix(while: { $0.isLowercase })
        if !lower.isEmpty, prefix.dropFirst(lower.count).first?.isUppercase == true {
            let count = lower.count + 1
            if (full?.1.count ?? 0) < count, let match = words.first(where: { !$0.1.hasSuffix("#") && $0.1.hasPrefix(upper.prefix(count)) }) {
                return (match.0, count)
            }
        }
        return full.map { ($0.0, $0.1.count) }
    }
}
