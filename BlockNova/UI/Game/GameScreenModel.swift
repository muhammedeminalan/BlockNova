// Oyun ekranının durumu: oturumu, sahneyi ve SwiftUI katmanlarını birbirine bağlar.

import Observation

@Observable
final class GameScreenModel {
    let session: GameSession
    private(set) var gameOver: GameOverPresentation?
    private(set) var isSceneReady = false

    @ObservationIgnored let scene: GameScene
    @ObservationIgnored private let gameCenter: GameCenterService

    init(services: AppServices, theme: Theme) {
        session = GameSession(saves: services.saves, highScores: services.highScores)
        scene = GameScene(session: session, theme: theme)
        gameCenter = services.gameCenter
        scene.onFirstFrame = { [weak self] in self?.isSceneReady = true }
        scene.onGameOver = { [weak self] in self?.finish() }
    }

    func restart() {
        gameOver = nil
        scene.restart()
    }

    private func finish() {
        gameOver = GameOverPresentation(
            score: session.score,
            highScore: session.highScore,
            isNewRecord: session.isNewRecord
        )
        gameCenter.submit(session.score)
    }
}
