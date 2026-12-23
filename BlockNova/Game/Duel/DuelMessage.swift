// İki telefon arasındaki mesajlar.

import Foundation

nonisolated enum DuelMessage: Codable, Equatable, Sendable {
    /// `nonce`ların birleşimi parça sırasının tohumudur; hiçbir taraf tek başına belirleyemez.
    case hello(version: Int, round: Int, nonce: UInt64)
    case ready(round: Int)
    /// `board`: dolu hücreler (bkz. BoardMask).
    case progress(round: Int, score: Int, board: UInt64)
    case final(round: Int, score: Int)
    case leave
}

/// Karşıdan gelen veri güvenilmezdir; beklenen biçimde değilse yok sayılır.
nonisolated extension DuelMessage {
    private static let maxSize = 1024
    private static let maxScore = 10_000_000

    init?(data: Data) {
        guard data.count <= Self.maxSize,
              let message = try? JSONDecoder().decode(DuelMessage.self, from: data),
              message.isPlausible else { return nil }
        self = message
    }

    func encoded() throws -> Data { try JSONEncoder().encode(self) }

    private var isPlausible: Bool {
        switch self {
        case .hello, .ready, .leave: true
        case .progress(_, let score, _), .final(_, let score): (0...Self.maxScore).contains(score)
        }
    }
}
