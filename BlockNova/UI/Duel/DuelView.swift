import SpriteKit
import SwiftUI

struct DuelView: View {
    let match: DuelMatch
    let onReturnToHome: () -> Void

    @Environment(\.theme) private var theme
    @State private var asksToLeave = false

    var body: some View {
        ZStack {
            ThemeGradient(theme: theme)

            if let session = match.session {
                // Her turun oturumu yenidir; `id` sahneyi de baştan kurdurur.
                DuelBoardView(session: session, onMove: { _, _ in match.moveMade() })
                    .id(ObjectIdentifier(session))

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
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .defersSystemGestures(on: .bottom)
        .alert("Maçtan çıkılsın mı?", isPresented: $asksToLeave) {
            Button("Çık", role: .destructive, action: onReturnToHome)
            Button("Devam et", role: .cancel) {}
        } message: {
            Text("Çıkarsan \(match.opponentName) kazanır.")
        }
        .task { await match.run() }
        .onChange(of: match.phase) { _, phase in react(to: phase) }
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

/// Bir turun tahtası. Sahne, görünümün ömrü boyunca bir kez kurulur.
struct DuelBoardView: View {
    let session: GameSession
    let onMove: (_ slot: Int, _ origin: GridPoint) -> Void

    @Environment(\.theme) private var theme
    @State private var scene: GameScene?
    @State private var isReady = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                if let scene {
                    SpriteView(scene: scene, preferredFramesPerSecond: 120)
                        .overlay { if !isReady { ThemeGradient(theme: theme) } }
                        .ignoresSafeArea()
                        .onChange(of: SceneMetrics(proxy), initial: true) { _, metrics in scene.updateLayout(metrics) }
                }
            }
        }
        .onAppear {
            guard scene == nil else { return }
            let scene = GameScene(session: session, theme: theme)
            scene.onMove = onMove
            scene.onFirstFrame = { isReady = true }
            self.scene = scene
        }
    }
}
