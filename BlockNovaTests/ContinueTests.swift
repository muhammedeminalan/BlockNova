import Foundation
import Testing
@testable import BlockNova

/// Hiçbir ikilinin yan yana gelmediği dolu tahta: yalnızca tek hücrelik parça sığar.
private let checkerboard = GameBoard((0..<8).map { row in
    String((0..<8).map { ($0 + row).isMultiple(of: 2) ? "X" : "." })
})

struct ContinueRulesTests {
    @Test func fullestRowsAreCleared() {
        let board = GameBoard(["XXXXXXX", "X", "XXXXXX", "", "XXXXX", "XX"])
        #expect(ContinueRules.rowsToClear(on: board) == [0, 2, 4])
    }

    @Test func lowerRowWinsATie() {
        #expect(ContinueRules.rowsToClear(on: checkerboard) == [5, 6, 7])
    }
}

struct RankedScoreTests {
    let defaults = UserDefaults.isolated()

    @Test func continuedScoreNeverReachesTheRankedRecord() {
        let store = HighScoreStore(defaults: defaults, cloud: nil)
        store.record(300)
        store.record(900, isContinued: true)
        #expect(store.best == 900)
        #expect(store.ranked == 300)
        // Eski sürümler bu anahtarı Game Center'a gönderir.
        #expect(defaults.integer(forKey: HighScoreStore.key) == 300)

        let reopened = HighScoreStore(defaults: defaults, cloud: nil)
        #expect(reopened.best == 900)
        #expect(reopened.ranked == 300)
    }

    @Test func rankedRecordStillGrowsBelowTheContinuedOne() {
        let store = HighScoreStore(defaults: defaults, cloud: nil)
        store.record(900, isContinued: true)
        store.record(500)
        #expect(store.ranked == 500)
        #expect(store.best == 900)
    }
}

struct ContinueSessionTests {
    let defaults = UserDefaults.isolated()

    private var saves: GameSaveStore { GameSaveStore(defaults: defaults) }
    private var scores: HighScoreStore { HighScoreStore(defaults: defaults, cloud: nil) }

    private func makeSession(_ saved: SavedGame? = nil, allowsContinue: Bool = true) -> GameSession {
        if let saved { saves.save(saved) }
        return GameSession(
            saves: saves, highScores: scores,
            pieces: ShapeDispenser(generator: SeededGenerator(state: 1)), allowsContinue: allowsContinue
        )
    }

    private let stuck = SavedGame(score: 640, board: checkerboard, tray: [.square2x2, nil, nil], streak: 2, movesSinceClear: 2)

    @Test func finishedGameIsKeptUntilThePlayerDecides() {
        #expect(makeSession(stuck).canContinue)
        let reopened = makeSession()
        #expect(reopened.canContinue)
        #expect(reopened.score == 640)

        reopened.discardFinishedGame()
        #expect(saves.load() == nil)
    }

    /// Son hamleyle biten oyun da saklanır.
    @Test func gameEndedByAMoveIsKept() throws {
        let session = makeSession(SavedGame(score: 10, board: checkerboard, tray: [.single, .square3x3, nil]))
        _ = try #require(session.place(slot: 0, at: GridPoint(0, 1)))
        #expect(session.canContinue)
        #expect(saves.load()?.score == session.score)
    }

    @Test func gameWithoutContinueIsDeletedAsBefore() {
        let session = makeSession(stuck, allowsContinue: false)
        #expect(session.isGameOver)
        #expect(!session.canContinue)
        #expect(!session.continueGame(with: "1"))
        #expect(saves.load() == nil)
    }

    @Test func discardingNeverTouchesARunningGame() {
        let session = makeSession(SavedGame(score: 5, board: GameBoard(), tray: [.single, nil, nil]))
        session.discardFinishedGame()
        #expect(saves.load() != nil)
    }

    @Test func continuingOpensTheBoardAndKeepsTheScore() {
        let session = makeSession(stuck)
        #expect(session.continueGame(with: "1"))
        #expect(!session.isGameOver)
        #expect((5...7).allSatisfy { session.board.filledCount(inRow: $0) == 0 })
        #expect(session.board.filledCount(inRow: 0) == 4)
        #expect(session.score == 640)
        #expect(session.streak == 2)
        #expect(session.streakMovesLeft == GameSession.streakGraceMoves)
        #expect(session.tray.compactMap { $0 }.count == 3)
        #expect(session.tray.contains { type in type.map { session.board.hasRoom(for: $0.shape) } ?? false })
        #expect(saves.load()?.continuedWith == "1")
    }

    @Test func aGameContinuesOnlyOnce() {
        let session = makeSession(stuck)
        #expect(session.continueGame(with: "1"))
        #expect(!session.continueGame(with: "2"))

        var again = stuck
        again.continuedWith = "1"
        let reopened = makeSession(again)
        #expect(reopened.isGameOver)
        #expect(!reopened.canContinue)
        #expect(saves.load() == nil)
    }

    @Test func newGameCanBeContinuedAgain() {
        let session = makeSession(stuck)
        #expect(session.continueGame(with: "1"))
        session.restart()
        #expect(!session.isContinued)
    }

    @Test func pointsAfterContinuingAreNotRanked() throws {
        let session = makeSession(stuck)
        #expect(session.continueGame(with: "1"))
        let slot = try #require(session.tray.firstIndex { type in type.map { session.board.hasRoom(for: $0.shape) } ?? false })
        let shape = try #require(session.tray[slot]).shape
        let origin = try #require(GameBoard.allPoints.first { session.board.canPlace(shape, at: $0) })
        _ = try #require(session.place(slot: slot, at: origin))

        #expect(scores.best == session.score)
        #expect(scores.ranked == 640)
        // Kayıttan açılınca da sızmamalı.
        _ = makeSession()
        #expect(scores.ranked == 640)
    }

    /// 1.1.0 kaydında bu alan yoktur.
    @Test func readsSaveFromVersion110() throws {
        saves.save(SavedGame(score: 70, board: GameBoard(["XX"]), tray: [.single, nil, nil]))
        let data = try #require(defaults.data(forKey: GameSaveStore.key))
        #expect(!String(decoding: data, as: UTF8.self).contains("continuedWith"))
        #expect(saves.load()?.continuedWith == nil)
        #expect(saves.load()?.score == 70)
    }
}
