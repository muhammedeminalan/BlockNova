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
            card {
                ProgressView().controlSize(.large).tint(Color(\.accent, of: theme))
                title(match.round == 1 ? "\(match.opponentName) bekleniyor" : "Tekrar için \(match.opponentName) bekleniyor")
                homeButton("Vazgeç")
            }
        case .countdown(let seconds):
            Text(seconds, format: .number)
                .font(theme.font(120))
                .foregroundStyle(Color(\.accent, of: theme))
                .shadow(color: .black.opacity(0.5), radius: 12)
                .id(seconds)
                .transition(.scale(scale: 1.6).combined(with: .opacity))
                .allowsHitTesting(false)
        case .playing:
            EmptyView()
        case .finishing:
            card {
                ProgressView().controlSize(.large).tint(Color(\.accent, of: theme))
                title("Süre bitti, skorlar geliyor")
            }
        case .finished(let result):
            resultCard(result)
        case .failed(let failure):
            card {
                title(failureText(failure).title)
                note(failureText(failure).detail)
                PrimaryButton(title: "Ana menü", fontSize: 20, action: goHome)
            }
        }
    }

    private func resultCard(_ result: DuelResult) -> some View {
        card {
            Text(resultTitle(result.outcome))
                .font(theme.font(30))
                .foregroundStyle(Color(\.accent, of: theme))
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .top) {
                scoreColumn("Sen", result.myScore)
                scoreColumn(match.opponentName, result.opponentScore)
            }
            if result.opponentLeft {
                note("\(match.opponentName) maçtan çıktı.")
            } else if match.opponentWantsRematch {
                note("\(match.opponentName) tekrar oynamak istiyor!")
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

    private func scoreColumn(_ name: String, _ score: Int) -> some View {
        VStack(spacing: 4) {
            Text(name)
                .font(theme.font(15, .body))
                .foregroundStyle(Color(\.soft, of: theme))
                .lineLimit(1)
            Text(score, format: .number)
                .font(theme.font(28))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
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

    // MARK: - Parçalar

    private func card(@ViewBuilder _ content: () -> some View) -> some View {
        ZStack {
            DimBackground(theme: theme)
            VStack(spacing: 18, content: content)
                .foregroundStyle(Color(\.ink, of: theme))
                .padding(.horizontal, 28)
                .padding(.vertical, 26)
                .frame(maxWidth: 330)
                .background { CardBackground(theme: theme) }
                .padding(.horizontal, 24)
        }
        .transition(.opacity)
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(theme.font(21))
            .multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(theme.font(15, .body))
            .foregroundStyle(Color(\.soft, of: theme))
            .multilineTextAlignment(.center)
    }

    private func homeButton(_ title: String) -> some View {
        Button(action: goHome) {
            Text(title)
                .font(theme.font(15, .body))
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func goHome() {
        TapFeedback.play()
        onReturnToHome()
    }
}
