// Oda kodlu düellonun oyun ekranı. Tahta, gösterge ve kart parçaları Game Center düellosuyla ortaktır.

import SwiftUI

struct RoomMatchView: View {
    let match: RoomMatch
    let session: GameSession
    let onReturnToHome: () -> Void

    @Environment(\.theme) private var theme
    @State private var asksToLeave = false

    var body: some View {
        ZStack {
            ThemeGradient(theme: theme)

            // Her turun oturumu yenidir; `id` sahneyi de baştan kurdurur.
            DuelBoardView(session: session, onMove: match.moveMade)
                .id(ObjectIdentifier(session))

            DuelHUDView(
                score: session.score,
                multiplier: session.multiplier,
                secondsLeft: match.secondsLeft,
                opponentName: match.opponentName,
                opponentScore: match.opponentScore,
                opponentBoard: match.opponentBoard,
                isOpponentConnected: match.isOpponentConnected,
                isConnected: match.isConnected,
                onLeave: { asksToLeave = true }
            )
            .opacity(match.isOver ? 0 : 1)

            overlay.animation(.easeInOut(duration: 0.2), value: match.phase)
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
        .onChange(of: match.isOver) { _, isOver in if isOver { asksToLeave = false } }
    }

    @ViewBuilder
    private var overlay: some View {
        switch match.phase {
        case .countdown(let seconds):
            DuelCountdownNumber(seconds: seconds)
        case .finishing:
            DuelCard {
                ProgressView().controlSize(.large).tint(Color(\.accent, of: theme))
                DuelCardTitle(text: "Süre bitti, skorlar geliyor")
            }
        case .finished(let result):
            resultCard(result)
        case .failed:
            DuelCard {
                DuelCardTitle(text: "Bağlantı koptu")
                DuelCardNote(text: "Sunucuya yeniden ulaşılamadı.")
                PrimaryButton(title: "Ana menü", fontSize: 20, action: goHome)
            }
        case .connecting, .waiting, .playing:
            EmptyView()
        }
    }

    private func resultCard(_ result: RoomResult) -> some View {
        DuelCard {
            Text(Self.title(result.outcome))
                .font(theme.font(30))
                .foregroundStyle(Color(\.accent, of: theme))
                .accessibilityAddTraits(.isHeader)
            DuelScoreRow(myScore: result.myScore, opponentName: match.opponentName, opponentScore: result.opponentScore)
            if let note = note(result) { DuelCardNote(text: note) }

            if !match.canRematch {
                PrimaryButton(title: "Ana menü", fontSize: 20, action: goHome)
            } else {
                if match.wantsRematch {
                    DuelCardNote(text: "\(match.opponentName) bekleniyor…")
                } else {
                    PrimaryButton(title: "Tekrar oyna", fontSize: 20) {
                        TapFeedback.play(.medium)
                        match.rematch()
                    }
                }
                DuelTextButton(title: "Ana menü", action: goHome)
            }
        }
    }

    private static func title(_ outcome: RoomResult.Outcome) -> String {
        switch outcome {
        case .won: "Kazandın!"
        case .lost: "Kaybettin"
        case .draw: "Berabere"
        case .void: "Maç sayılmadı"
        }
    }

    private func note(_ result: RoomResult) -> String? {
        if match.opponentWantsRematch, !match.wantsRematch { return "\(match.opponentName) tekrar oynamak istiyor!" }
        switch (result.reason, result.outcome) {
        case ("opponent_left", _): return "\(match.opponentName) maçtan çıktı."
        case ("opponent_dropped", .lost): return "Bağlantın koptu, zamanında dönemedin."
        case ("opponent_dropped", _): return "\(match.opponentName) oyuna dönemedi."
        case (_, .void): return "Bir bağlantı sorunu oldu. Kimse kaybetmedi."
        default: return nil
        }
    }

    private func goHome() {
        TapFeedback.play()
        onReturnToHome()
    }
}
