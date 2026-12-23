import SpriteKit
import SwiftUI

struct DuelView: View {
    let match: DuelMatch
    let onReturnToHome: () -> Void

    @Environment(\.theme) private var theme
    /// Her turun oturumu, dolayısıyla sahnesi yenidir.
    @State private var scene: GameScene?
    @State private var asksToLeave = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                ThemeGradient(theme: theme)

                if let scene, let session = match.session {
                    SpriteView(scene: scene, preferredFramesPerSecond: 120)
                        .id(ObjectIdentifier(scene))
                        .ignoresSafeArea()
                        .onChange(of: SceneMetrics(proxy), initial: true) { _, metrics in scene.updateLayout(metrics) }

                    DuelHUDView(
                        score: session.score,
                        multiplier: session.multiplier,
                        secondsLeft: match.secondsLeft,
                        opponentName: match.opponentName,
                        opponentScore: match.opponentScore,
                        opponentBoard: match.opponentBoard,
                        isOpponentConnected: match.isOpponentConnected,
                        onLeave: { asksToLeave = true }
                    )
                    .opacity(match.isOver ? 0 : 1)
                }

                DuelOverlayView(match: match, onReturnToHome: onReturnToHome)
            }
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .defersSystemGestures(on: .bottom)
        .confirmationDialog("Maçtan çıkılsın mı?", isPresented: $asksToLeave, titleVisibility: .visible) {
            Button("Çık", role: .destructive, action: onReturnToHome)
            Button("Devam et", role: .cancel) {}
        } message: {
            Text("Çıkarsan \(match.opponentName) kazanır.")
        }
        .task { await match.run() }
        .onChange(of: match.session.map(ObjectIdentifier.init), initial: true) { makeScene() }
        .onChange(of: match.phase) { _, phase in react(to: phase) }
    }

    private func makeScene() {
        guard let session = match.session else { return }
        let scene = GameScene(session: session, theme: theme)
        scene.onMove = { [weak match] in match?.moveMade() }
        self.scene = scene
    }

    private func react(to phase: DuelMatch.Phase) {
        switch phase {
        case .countdown: TapFeedback.play()
        case .playing: TapFeedback.play(.heavy)
        case .finished(let result):
            asksToLeave = false
            SoundPlayer.shared.play(result.outcome == .lost ? .gameOver : .record)
        case .failed:
            asksToLeave = false
            SoundPlayer.shared.play(.invalid)
        case .connecting, .finishing: break
        }
    }
}
