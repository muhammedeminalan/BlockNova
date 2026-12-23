// Oyun ekranının durumu: oturumu, sahneyi ve SwiftUI katmanlarını birbirine bağlar.

import Observation

@Observable
final class GameScreenModel {
    let mode: GameMode
    let session: GameSession
    private(set) var gameOver: GameOverPresentation?
    private(set) var isSceneReady = false

    @ObservationIgnored let scene: GameScene
    @ObservationIgnored private let scores: any ScoreSubmitting
    @ObservationIgnored private var didSubmit = false

    init(services: AppServices, theme: Theme, mode: GameMode = .solo) {
        self.mode = mode
        session = GameSession(saves: mode == .solo ? services.saves : nil, highScores: services.highScores)
        scene = GameScene(session: session, theme: theme)
        scores = services.scores
        scene.onFirstFrame = { [weak self] in self?.isSceneReady = true }
        scene.onGameOver = { [weak self] in self?.finish() }
    }

    func restart() {
        gameOver = nil
        didSubmit = false
        scene.restart()
    }

    /// Ekrandan çıkarken çağrılır. Yarıda bırakılan meydan okuma da bir denemedir, skoru gönderilir.
    func leave() {
        if mode == .challenge { submitOnce() }
    }

    private func finish() {
        gameOver = GameOverPresentation(
            score: session.score,
            highScore: session.highScore,
            isNewRecord: session.isNewRecord
        )
        submitOnce()
    }

    /// Bir deneme en fazla bir kez gönderilir.
    private func submitOnce() {
        guard !didSubmit else { return }
        didSubmit = true
        scores.submit(session.score, mode: mode)
    }
}
