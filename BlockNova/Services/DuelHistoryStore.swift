// Biten düelloların listesi. Yalnızca bu telefonda durur, sunucuya gönderilmez.
// Android karşılığı: DuelHistory.kt

import Foundation
import Observation
import OSLog

nonisolated struct DuelRecord: Codable, Equatable, Identifiable, Sendable {
    enum Outcome: String, Codable { case won, lost, draw }

    var id = UUID()
    let date: Date
    let opponentName: String
    let myScore: Int
    let opponentScore: Int
    let outcome: Outcome
    /// Maçın nasıl bittiği: `score`, `opponent_left`, `opponent_dropped` ya da `you_left`.
    let reason: String
}

@Observable
final class DuelHistoryStore {
    static let key = "BlockNova_DuelHistory_v1"
    static let limit = 500

    /// En yeni maç başta.
    private(set) var records: [DuelRecord]

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let logger = Logger(subsystem: "BlockNova", category: "DuelHistory")

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        do {
            records = try defaults.data(forKey: Self.key).map { try JSONDecoder().decode([DuelRecord].self, from: $0) } ?? []
        } catch {
            records = []
            logger.error("Düello geçmişi okunamadı: \(error.localizedDescription)")
        }
    }

    /// Sayılmayan maç yazılmaz.
    func add(_ result: RoomResult, against opponentName: String, at date: Date = .now) {
        guard let outcome = DuelRecord.Outcome(rawValue: result.outcome.rawValue) else { return }
        insert(DuelRecord(
            date: date, opponentName: opponentName, myScore: result.myScore, opponentScore: result.opponentScore,
            outcome: outcome, reason: result.reason
        ))
    }

    func add(_ result: DuelResult, against opponentName: String, at date: Date = .now) {
        let outcome: DuelRecord.Outcome = switch result.outcome {
        case .won: .won
        case .lost: .lost
        case .draw: .draw
        }
        insert(DuelRecord(
            date: date, opponentName: opponentName, myScore: result.myScore, opponentScore: result.opponentScore,
            outcome: outcome, reason: result.youLeft ? RoomResult.youLeft : result.opponentLeft ? "opponent_left" : "score"
        ))
    }

    func count(_ outcome: DuelRecord.Outcome) -> Int {
        records.count { $0.outcome == outcome }
    }

    func clear() {
        records = []
        defaults.removeObject(forKey: Self.key)
    }

    private func insert(_ record: DuelRecord) {
        records.insert(record, at: 0)
        if records.count > Self.limit { records.removeLast(records.count - Self.limit) }
        do {
            defaults.set(try JSONEncoder().encode(records), forKey: Self.key)
        } catch {
            logger.error("Düello geçmişi yazılamadı: \(error.localizedDescription)")
        }
    }
}
