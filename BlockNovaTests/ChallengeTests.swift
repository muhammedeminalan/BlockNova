import Foundation
import Testing
@testable import BlockNova

struct ChallengeTests {
    private final class ScoreSpy: ScoreSubmitting {
        var sent: [(score: Int, mode: GameMode)] = []
        func submit(_ score: Int, mode: GameMode) { sent.append((score, mode)) }
    }

    private let defaults = UserDefaults.isolated()
    private let spy = ScoreSpy()

    private func makeServices() -> AppServices {
        AppServices(
            saves: GameSaveStore(defaults: defaults),
            highScores: HighScoreStore(defaults: defaults, cloud: nil),
            scores: spy
        )
    }

    private func playOneMove(_ session: GameSession) throws {
        let shape = try #require(session.tray[0]).shape
        let origin = try #require(GameBoard.allPoints.first { session.board.canPlace(shape, at: $0) })
        _ = try #require(session.place(slot: 0, at: origin))
    }

    private func currentGame(_ router: AppRouter) -> GameScreenModel? {
        if case .game(let model) = router.screen { model } else { nil }
    }

    @Test func challengeStartsEmptyAndKeepsTheSoloSave() throws {
        let services = makeServices()
        let saved = SavedGame(score: 700, board: GameBoard(["XX"]), tray: [.single, nil, nil])
        services.saves.save(saved)

        let model = GameScreenModel(services: services, theme: .nova, mode: .challenge)
        #expect(model.session.score == 0)
        #expect(model.session.board == GameBoard())
        try playOneMove(model.session)
        model.restart()
        #expect(services.saves.load() == saved)
    }

    @Test func leavingAChallengeSubmitsItsScoreOnce() throws {
        let router = AppRouter(services: makeServices())
        router.showGame(.challenge)
        let model = try #require(currentGame(router))
        try playOneMove(model.session)

        router.showHome()
        model.scene.onGameOver?()
        #expect(spy.sent.map(\.score) == [model.session.score])
        #expect(spy.sent.first?.mode == .challenge)
    }

    @Test func leavingASoloGameSubmitsNothing() throws {
        let router = AppRouter(services: makeServices())
        router.showGame()
        try playOneMove(try #require(currentGame(router)).session)
        router.showHome()
        #expect(spy.sent.isEmpty)
    }

    @Test func everyAttemptIsSubmitted() {
        let model = GameScreenModel(services: makeServices(), theme: .nova, mode: .challenge)
        model.scene.onGameOver?()
        model.restart()
        model.scene.onGameOver?()
        #expect(spy.sent.count == 2)
    }

    @Test func linkDuringLoadingWaitsForHome() {
        let router = AppRouter(services: makeServices())
        router.services.challenges.onPlayRequest?()
        #expect(currentGame(router) == nil)

        router.finishLoading()
        #expect(currentGame(router)?.mode == .challenge)

        router.showHome()
        #expect(currentGame(router) == nil)
    }

    @Test func soloScoresNeverReachTheChallengeBoard() {
        #expect(GameCenterService.leaderboardIDs(for: .solo) == ["com.novablock.highscore"])
        #expect(GameCenterService.leaderboardIDs(for: .challenge) == ["com.novablock.highscore", "com.novablock.challenge"])
    }
}
