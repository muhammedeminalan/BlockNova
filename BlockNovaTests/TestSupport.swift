import Foundation
@testable import BlockNova

/// Tekrarlanabilir rastgelelik (SplitMix64).
struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

extension UserDefaults {
    /// Her test kendi boş deposunu kullanır; gerçek oyun kaydına dokunulmaz.
    static func isolated() -> UserDefaults {
        let name = "test-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }
}

extension GridPoint {
    init(_ row: Int, _ col: Int) { self.init(row: row, col: col) }
}

extension GameBoard {
    /// "X" dolu hücre; eksik satırlar boş kabul edilir.
    init(_ rows: [String]) {
        self.init()
        for (row, line) in rows.enumerated() {
            for (col, mark) in line.enumerated() where mark == "X" {
                self[GridPoint(row, col)] = .single
            }
        }
    }
}
