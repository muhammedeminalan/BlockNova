// Oda kodlu düellonun bütün ekranları: giriş → bekleme → oyun. Android karşılığı: DuelScreen.kt

import SwiftUI

struct RoomDuelView: View {
    let model: RoomDuelModel
    let onReturnToHome: () -> Void

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        // Group olsaydı `onDisappear` her ekran değişiminde çalışır, bekleme sırasında ekran kapanırdı.
        ZStack {
            if let match = model.match {
                ZStack {
                    if let session = match.session {
                        RoomMatchView(match: match, session: session, onReturnToHome: onReturnToHome)
                    } else {
                        RoomWaitingView(match: match) {
                            TapFeedback.play()
                            model.leave()
                        }
                    }
                }
                .task(id: ObjectIdentifier(match)) { await match.run() }
            } else {
                RoomLobbyView(model: model, onClose: onReturnToHome)
            }
        }
        .onChange(of: model.match?.phase) { _, phase in
            if let phase { react(to: phase) }
            model.returnToLobbyIfFailed()
        }
        // Kontrol Merkezi ya da paylaşım ekranı açıkken oyuncu hâlâ buradadır.
        .onChange(of: scenePhase) { _, phase in model.match?.setVisible(phase != .background) }
        // Arkadaş beklenirken ekran kapanmasın.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func react(to phase: RoomMatch.Phase) {
        switch phase {
        case .countdown: TapFeedback.play()
        case .playing: TapFeedback.play(.heavy)
        case .finished(let result): SoundPlayer.shared.play(result.outcome == .lost ? .gameOver : .record)
        case .failed: SoundPlayer.shared.play(.invalid)
        case .connecting, .waiting, .finishing: break
        }
    }
}
