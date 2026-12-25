import Foundation
import Testing
@testable import BlockNova

struct DuelHistoryTests {
    private let defaults = UserDefaults.isolated()

    private func result(_ outcome: RoomResult.Outcome, reason: String = "score") -> RoomResult {
        RoomResult(outcome: outcome, myScore: 70, opponentScore: 20, reason: reason)
    }

    @Test func newestMatchComesFirstAndSurvivesARestart() {
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let history = DuelHistoryStore(defaults: defaults)
        history.add(result(.won), against: "Efe", at: date)
        history.add(result(.lost, reason: "opponent_dropped"), against: "Ece", at: date + 60)

        let reopened = DuelHistoryStore(defaults: defaults)
        #expect(reopened.records == history.records)
        #expect(reopened.records.map(\.opponentName) == ["Ece", "Efe"])
        #expect(reopened.records.first?.date == date + 60)
        #expect(reopened.records.first?.reason == "opponent_dropped")
        #expect(reopened.records.last?.myScore == 70)
        #expect(reopened.records.last?.opponentScore == 20)
    }

    @Test func voidMatchIsNotKept() {
        let history = DuelHistoryStore(defaults: defaults)
        history.add(result(.void), against: "Efe")
        #expect(history.records.isEmpty)
    }

    @Test func countsEachOutcome() {
        let history = DuelHistoryStore(defaults: defaults)
        for outcome in [RoomResult.Outcome.won, .won, .won, .lost, .lost, .draw] { history.add(result(outcome), against: "Efe") }
        #expect(history.count(.won) == 3)
        #expect(history.count(.lost) == 2)
        #expect(history.count(.draw) == 1)
    }

    @Test func gameCenterDuelsShareTheList() {
        let history = DuelHistoryStore(defaults: defaults)
        history.add(DuelResult(myScore: 5, opponentScore: 9), against: "Ada")
        history.add(DuelResult(myScore: 5, opponentScore: 9, opponentLeft: true), against: "Ada")
        history.add(DuelResult(myScore: 9, opponentScore: 5, youLeft: true), against: "Ada")
        #expect(history.records.map(\.outcome) == [.lost, .won, .lost])
        #expect(history.records.map(\.reason) == ["you_left", "opponent_left", "score"])
    }

    @Test func oldestMatchesAreDroppedAtTheLimit() {
        let history = DuelHistoryStore(defaults: defaults)
        for number in 0...DuelHistoryStore.limit { history.add(result(.won), against: "\(number)") }
        #expect(history.records.count == DuelHistoryStore.limit)
        #expect(history.records.first?.opponentName == "\(DuelHistoryStore.limit)")
        #expect(history.records.last?.opponentName == "1")
    }

    @Test func clearingIsPermanent() {
        let history = DuelHistoryStore(defaults: defaults)
        history.add(result(.won), against: "Efe")
        history.clear()
        #expect(history.records.isEmpty)
        #expect(DuelHistoryStore(defaults: defaults).records.isEmpty)
    }

    /// Bozuk kayıt uygulamayı açılışta düşürmemeli; sonraki maç yine kaydedilir.
    @Test func corruptFileStartsEmpty() {
        defaults.set(Data("bozuk".utf8), forKey: DuelHistoryStore.key)
        let history = DuelHistoryStore(defaults: defaults)
        #expect(history.records.isEmpty)
        history.add(result(.won), against: "Efe")
        #expect(DuelHistoryStore(defaults: defaults).records.count == 1)
    }
}
