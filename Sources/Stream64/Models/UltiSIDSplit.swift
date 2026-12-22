import Foundation

/// The two emulated SID banks share a decoder. Split address bits select
/// independent sub-SIDs within a bank, with one filter curve per bank.
/// https://1541u-documentation.readthedocs.io/en/latest/config/multi_sid.html
struct UltiSIDSplit {
    static let item = "UltiSID Range Split"
    static let modes: [UltiSIDSplit] = [
        .init(value: "1/2 (A6)", mask: 0x40),
        .init(value: "1/2 (A5)", mask: 0x20),
        .init(value: "1/2 (A7)", mask: 0x80),
        .init(value: "1/2 (A8)", mask: 0x100),
        .init(value: "1/4 (A5,A6)", mask: 0x60),
        .init(value: "1/4 (A5,A8)", mask: 0x120),
        .init(value: "1/4 (A7,A8)", mask: 0x180)
    ]

    let value: String
    let mask: UInt16

    func base(_ address: UInt16) -> UInt16 { address & ~mask }

    func addresses(for address: UInt16) -> [UInt16] {
        stride(from: UInt16(0), through: mask, by: 0x20)
            .filter { $0 & mask == $0 }.map { base(address) | $0 }
    }

    struct Bank {
        let address: UInt16
        let model: String?
    }

    struct Plan {
        let mode: UltiSIDSplit
        let banks: [Bank]
        let conflicts: Int
    }

    static func plan(_ requirements: [(UInt16, String?)], supported: [String]) -> Plan? {
        guard Set(requirements.map { $0.0 }).count == 3 else { return nil }
        var best: Plan?
        for mode in modes where supported.isEmpty || supported.contains(mode.value) {
            var banks: [Bank] = []
            var conflicts = 0
            for (address, model) in requirements {
                let base = mode.base(address)
                guard !banks.contains(where: { $0.address == base }) else { continue }
                let models = requirements.filter { mode.base($0.0) == base }.compactMap { $0.1 }
                let curve = model ?? models.first
                conflicts += models.filter { $0 != curve }.count
                banks.append(Bank(address: base, model: curve))
            }
            // Avoid overlapping decoders. Prefer a half split and the usual
            // $D400 / $D420 stereo order when model compatibility is equal.
            guard banks.count == 2 else { continue }
            let candidate = Plan(mode: mode, banks: banks, conflicts: conflicts)
            if conflicts == 0 { return candidate }
            if conflicts < (best?.conflicts ?? Int.max) { best = candidate }
        }
        return best
    }
}
