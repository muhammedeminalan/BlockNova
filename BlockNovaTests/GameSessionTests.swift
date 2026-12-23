import Foundation
import Testing
@testable import BlockNova

struct GameSessionTests {
    let defaults = UserDefaults.isolated()

    private func makeSession(_ saved: SavedGame? = nil) -> GameSession {
        let saves = GameSaveStore(defaults: defaults)
        if let saved { saves.save(saved) }
        return GameSession(
            saves: saves,
            highScores: HighScoreStore(defaults: defaults, cloud: nil),
            dispenser: ShapeDispenser(generator: SeededGenerator(state: 1))
        )
    }

    /// Hata: patlama sürerken konan ikinci parça aynı satırı tekrar puanlıyordu.
    @Test func clearedLineIsScoredOnlyOnce() throws {
        let session = makeSession(SavedGame(
            score: 0, board: GameBoard(["XXXXXXX", "X"]), tray: [.single, .single, .single]
        ))
        let first = try #require(session.place(slot: 0, at: GridPoint(0, 7)))
        #expect(first.lines.count == 1)
        #expect(first.cleared.count == 8)
        #expect(session.score == 105)

        let second = try #require(session.place(slot: 1, at: GridPoint(5, 5)))
        #expect(second.lines.isEmpty)
        #expect(session.score == 110)
    }

    /// Hata: ana menüye dönünce oyun kaydedilmiyordu.
    @Test func everyMoveSurvivesLeavingTheGame() {
        let session = makeSession(SavedGame(score: 40, board: GameBoard(), tray: [.square2x2, .single, .miniL]))
        _ = session.place(slot: 0, at: GridPoint(3, 3))

        let reopened = makeSession()
        #expect(reopened.board == session.board)
        #expect(reopened.score == session.score)
        #expect(reopened.tray == [nil, .single, .miniL])
    }

    /// Hata: seri hiç sıfırlanmıyordu.
    @Test func streakEndsAfterThreeMovesWithoutClear() throws {
        let session = makeSession(SavedGame(
            score: 0, board: GameBoard(["XXXXXXX"]), tray: [.single, .single, .single]
        ))
        _ = session.place(slot: 0, at: GridPoint(0, 7))
        #expect(session.streak == 1)

        for move in 1...3 {
            let slot = try #require(session.tray.firstIndex { type in type.map { session.board.hasRoom(for: $0.shape) } ?? false })
            let shape = try #require(session.tray[slot]).shape
            let origin = try #require(GameBoard.allPoints.first {
                session.board.canPlace(shape, at: $0) && session.board.linesCompleted(byPlacing: shape, at: $0).isEmpty
            })
            _ = session.place(slot: slot, at: origin)
            #expect(session.streak == (move < 3 ? 1 : 0))
        }
    }

    @Test func comboMultipliesLinePoints() throws {
        let session = makeSession(SavedGame(
            score: 0, board: GameBoard(["XXXXXXX", "XXXXXXX", "X"]), tray: [.single, .single, .single]
        ))
        #expect(try #require(session.place(slot: 0, at: GridPoint(0, 7))).linePoints == 100)
        let second = try #require(session.place(slot: 1, at: GridPoint(1, 7)))
        #expect(second.multiplier == 2)
        #expect(second.linePoints == 200)
        #expect(second.didClearBoard == false)
        #expect(session.score == 310)
    }

    @Test func emptyingTheBoardGivesABonus() throws {
        let session = makeSession(SavedGame(score: 0, board: GameBoard(["XXXXXXX"]), tray: [.single, .single, .single]))
        let outcome = try #require(session.place(slot: 0, at: GridPoint(0, 7)))
        #expect(outcome.didClearBoard)
        #expect(outcome.linePoints == 100 + ScoreRules.boardClearBonus)
    }

    @Test func multiplierHasALimit() {
        #expect(ScoreRules.multiplier(forStreak: 0) == 1)
        #expect(ScoreRules.multiplier(forStreak: 99) == ScoreRules.maxMultiplier)
    }

    @Test func invalidMoveChangesNothing() {
        let session = makeSession(SavedGame(score: 9, board: GameBoard(["X"]), tray: [.single, nil, nil]))
        #expect(session.place(slot: 0, at: GridPoint(0, 0)) == nil)
        #expect(session.place(slot: 1, at: GridPoint(4, 4)) == nil)
        #expect(session.place(slot: 9, at: GridPoint(4, 4)) == nil)
        #expect(session.score == 9)
        #expect(session.tray == [.single, nil, nil])
    }

    @Test func newTrayIsDealtWhenEmpty() throws {
        let session = makeSession(SavedGame(score: 0, board: GameBoard(), tray: [nil, .single, nil]))
        let outcome = try #require(session.place(slot: 1, at: GridPoint(0, 0)))
        #expect(outcome.didDealNewTray)
        #expect(session.tray.compactMap { $0 }.count == 3)
    }

    /// Hata: hiçbir parçanın sığmadığı kayıt açılınca oyun kilitleniyordu.
    @Test func restoredGameWithoutMovesIsOver() {
        let checker = (0..<8).map { row in String((0..<8).map { ($0 + row).isMultiple(of: 2) ? "X" : "." }) }
        let session = makeSession(SavedGame(score: 50, board: GameBoard(checker), tray: [.square2x2, nil, nil]))
        #expect(session.isGameOver)
        #expect(GameSaveStore(defaults: defaults).load() == nil)
    }

    @Test func recordIsCelebratedOnceAndNotOnFirstGame() throws {
        let firstGame = makeSession(SavedGame(score: 0, board: GameBoard(), tray: [.single, .single, .single], recordToBeat: 0))
        #expect(try #require(firstGame.place(slot: 0, at: GridPoint(0, 0))).didBreakRecord == false)

        let session = makeSession(SavedGame(score: 98, board: GameBoard(), tray: [.single, .single, .single], recordToBeat: 100))
        #expect(try #require(session.place(slot: 0, at: GridPoint(0, 0))).didBreakRecord)
        #expect(try #require(session.place(slot: 1, at: GridPoint(2, 0))).didBreakRecord == false)
        #expect(session.isNewRecord)
    }

    @Test func restartKeepsHighScore() {
        let session = makeSession(SavedGame(score: 500, board: GameBoard(), tray: [.single, nil, nil]))
        session.restart()
        #expect(session.score == 0)
        #expect(session.highScore == 500)
        #expect(session.board == GameBoard())
    }
}

struct StorageTests {
    let defaults = UserDefaults.isolated()

    /// App Store'daki 1.0.4 sürümünden güncelleyen oyuncunun yarım oyunu kaybolmamalı.
    @Test func readsSaveFromVersion104() throws {
        let row = "[\"#FF4668\",\"#123456\",null,null,null,null,null,null]"
        let empty = "[null,null,null,null,null,null,null,null]"
        let json = """
        {"score":275,"highScore":900,"gridColors":[\(([row] + Array(repeating: empty, count: 7)).joined(separator: ","))],
        "currentPieceTypes":["horizontal3","single"]}
        """
        defaults.set(Data(json.utf8), forKey: GameSaveStore.legacyKey)

        let saved = try #require(GameSaveStore(defaults: defaults).load())
        #expect(saved.score == 275)
        #expect(saved.board == GameBoard(["XX"]))
        #expect(saved.tray == [.horizontal3, .single])
    }

    @Test func corruptSaveIsDiscarded() {
        defaults.set(Data("bozuk".utf8), forKey: GameSaveStore.key)
        #expect(GameSaveStore(defaults: defaults).load() == nil)
        #expect(defaults.data(forKey: GameSaveStore.key) == nil)
    }

    /// Eski puan kurallarıyla kırılmış rekor yeni liderlik tablosuna gitmemeli.
    @Test func oldRecordIsNotRanked() {
        defaults.set(9000, forKey: HighScoreStore.key)
        let store = HighScoreStore(defaults: defaults, cloud: nil)
        #expect(store.best == 9000)
        #expect(store.rankedBest == 0)

        store.recordRanked(500)
        store.recordRanked(200)
        #expect(HighScoreStore(defaults: defaults, cloud: nil).rankedBest == 500)
        #expect(store.best == 9000)
    }

    @Test func highScoreNeverDecreases() {
        let store = HighScoreStore(defaults: defaults, cloud: nil)
        store.record(300)
        store.record(120)
        #expect(store.best == 300)
        #expect(HighScoreStore(defaults: defaults, cloud: nil).best == 300)
    }
}
