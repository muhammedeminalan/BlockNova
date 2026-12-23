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
                    .onChange(of: metrics(for: proxy), initial: true) { _, metrics in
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
                        onReplay: {
                            TapFeedback.play(.medium)
                            model.restart()
                        },
                        onHome: {
                            TapFeedback.play()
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

    private func metrics(for proxy: GeometryProxy) -> SceneMetrics {
        let insets = proxy.safeAreaInsets
        return SceneMetrics(
            size: CGSize(
                width: proxy.size.width + insets.leading + insets.trailing,
                height: proxy.size.height + insets.top + insets.bottom
            ),
            insets: UIEdgeInsets(top: insets.top, left: insets.leading, bottom: insets.bottom, right: insets.trailing)
        )
    }
}
