// Oyunun üstündeki her şey: bağlanma, geri sayım, sonuç ve hata kartları.

import SwiftUI

struct DuelOverlayView: View {
    let match: DuelMatch
    let onReturnToHome: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        content
            .animation(.easeInOut(duration: 0.2), value: match.phase)
    }

    @ViewBuilder
    private var content: some View {
        switch match.phase {
        case .connecting:
            DuelCard {
                ProgressView().controlSize(.large).tint(Color(\.accent, of: theme))
                DuelCardTitle(text: match.round == 1 ? "\(match.opponentName) bekleniyor" : "Tekrar için \(match.opponentName) bekleniyor")
                homeButton("Vazgeç")
            }
        case .countdown(let seconds):
            DuelCountdownNumber(seconds: seconds)
        case .playing:
            EmptyView()
        case .finishing:
            DuelCard {
                ProgressView().controlSize(.large).tint(Color(\.accent, of: theme))
                DuelCardTitle(text: "Süre bitti, skorlar geliyor")
            }
        case .finished(let result):
            resultCard(result)
        case .failed(let failure):
            DuelCard {
                DuelCardTitle(text: failureText(failure).title)
                DuelCardNote(text: failureText(failure).detail)
                PrimaryButton(title: "Ana menü", fontSize: 20, action: goHome)
            }
        }
    }

    private func resultCard(_ result: DuelResult) -> some View {
        DuelCard {
            Text(resultTitle(result.outcome))
                .font(theme.font(30))
                .foregroundStyle(Color(\.accent, of: theme))
                .accessibilityAddTraits(.isHeader)
            DuelScoreRow(myScore: result.myScore, opponentName: match.opponentName, opponentScore: result.opponentScore)
            if result.opponentLeft {
                DuelCardNote(text: "\(match.opponentName) maçtan çıktı.")
            } else if match.opponentWantsRematch {
                DuelCardNote(text: "\(match.opponentName) tekrar oynamak istiyor!")
            }
            if match.canRematch {
                PrimaryButton(title: "Tekrar oyna", fontSize: 20) {
                    TapFeedback.play(.medium)
                    match.rematch()
                }
                homeButton("Ana menü")
            } else {
                PrimaryButton(title: "Ana menü", fontSize: 20, action: goHome)
            }
        }
    }

    private func resultTitle(_ outcome: DuelResult.Outcome) -> String {
        switch outcome {
        case .won: "Kazandın!"
        case .lost: "Kaybettin"
        case .draw: "Berabere"
        }
    }

    private func failureText(_ failure: DuelMatch.Failure) -> (title: String, detail: String) {
        switch failure {
        case .timedOut: ("Bağlantı kurulamadı", "\(match.opponentName) cevap vermedi. Yeniden davet edebilirsin.")
        case .versionMismatch: ("Sürümler farklı", "İkiniz de uygulamayı App Store'dan güncelleyin.")
        case .connectionLost: ("Bağlantı koptu", "Maç sayılmadı. Yeniden davet edebilirsin.")
        case .opponentLeft: ("Rakip çıktı", "\(match.opponentName) maç başlamadan ayrıldı.")
        }
    }

    private func homeButton(_ title: String) -> some View {
        DuelTextButton(title: title, action: goHome)
    }

    private func goHome() {
        TapFeedback.play()
        onReturnToHome()
    }
}
