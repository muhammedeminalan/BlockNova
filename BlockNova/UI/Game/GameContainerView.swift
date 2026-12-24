import SpriteKit
import SwiftUI

struct GameContainerView: View {
    let model: GameScreenModel
    let onReturnToHome: () -> Void
    let onOpenSettings: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                SpriteView(scene: model.scene, preferredFramesPerSecond: 120)
                    .overlay { if !model.isSceneReady { ThemeGradient(theme: theme) } }
                    .ignoresSafeArea()
                    .onChange(of: SceneMetrics(proxy), initial: true) { _, metrics in
                        model.scene.updateLayout(metrics)
                    }
                    .onChange(of: theme) { model.scene.apply(theme) }

                InGameHUDView(
                    score: model.session.score,
                    highScore: model.session.highScore,
                    multiplier: model.session.multiplier,
                    streakMovesLeft: model.session.streakMovesLeft,
                    onSettingsTap: onOpenSettings
                )
                // Oyun sonu kartı skoru zaten gösterir.
                .opacity(model.gameOver == nil ? 1 : 0)

                if let gameOver = model.gameOver {
                    GameOverOverlayView(
                        presentation: gameOver,
                        replayTitle: model.mode == .challenge ? "Yeni deneme" : "Tekrar oyna",
                        continueOffer: model.continueOffer,
                        didPurchaseFail: model.didPurchaseFail,
                        onContinue: {
                            TapFeedback.play(.medium)
                            Task { await model.continueGame() }
                        },
                        onReplay: {
                            TapFeedback.play(.medium)
                            model.restart()
                        },
                        onHome: {
                            TapFeedback.play()
                            model.giveUp()
                            onReturnToHome()
                        }
                    )
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: model.gameOver)
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        // Alt kenardan sürüklemeye başlayınca uygulama kapanmasın.
        .defersSystemGestures(on: .bottom)
    }
}
