import SwiftUI

struct GameOverOverlayView: View {
    let presentation: GameOverPresentation
    var replayTitle = "Tekrar oyna"
    var continueOffer: ContinueOffer?
    var didPurchaseFail = false
    var onContinue: () -> Void = {}
    let onReplay: () -> Void
    let onHome: () -> Void

    @Environment(\.theme) private var theme
    @State private var isRevealed = false
    @State private var displayedScore: Double = 0

    var body: some View {
        ZStack {
            DimBackground(theme: theme)

            VStack(spacing: 16) {
                Text("Oyun bitti")
                    .font(theme.font(27))
                    .foregroundStyle(Color(\.ink, of: theme))
                    .accessibilityAddTraits(.isHeader)

                blocks

                RollingNumber(value: displayedScore)
                    .font(theme.font(50))
                    .foregroundStyle(Color(\.accent, of: theme))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Skor \(presentation.score)")

                record

                if let continueOffer { continueSection(continueOffer) }

                Group {
                    PrimaryButton(title: replayTitle, fontSize: 20, action: onReplay)
                        .padding(.top, continueOffer == nil ? 6 : 0)

                    Button(action: onHome) {
                        Text("Ana menü")
                            .font(theme.font(15, .body))
                            .foregroundStyle(Color(\.ink, of: theme))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
                // Ödeme sürerken oyun silinmesin.
                .disabled(continueOffer == .purchasing)
                .opacity(continueOffer == .purchasing ? 0.5 : 1)
            }
            .padding(.horizontal, 32)
            .padding(.top, 30)
            .padding(.bottom, 16)
            .frame(maxWidth: 330)
            .background { CardBackground(theme: theme) }
            .scaleEffect(isRevealed ? 1 : 0.7)
            .opacity(isRevealed ? 1 : 0)
            .padding(.horizontal, 24)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.68)) { isRevealed = true }
            withAnimation(.easeOut(duration: 1).delay(0.35)) { displayedScore = Double(presentation.score) }
        }
    }

    private func continueSection(_ offer: ContinueOffer) -> some View {
        VStack(spacing: 8) {
            PrimaryButton(title: offer.title, fontSize: 20, action: onContinue)
                .opacity(offer.isAvailable ? 1 : 0.5)
                .disabled(!offer.isAvailable)
                .accessibilityLabel(offer == .purchasing ? "Ödeme sürüyor" : offer.title)
                .overlay { if offer == .purchasing { ProgressView().tint(Color(\.ink, of: theme)) } }

            VStack(spacing: 2) {
                if case .credit(let count) = offer { Text("\(count) hakkın var") }
                if didPurchaseFail { Text("Satın alma tamamlanamadı") }
                Text("Devam edilen oyun liderlik tablosuna girmez.")
            }
            .font(theme.font(12, .body))
            .foregroundStyle(Color(\.soft, of: theme))
            .multilineTextAlignment(.center)
            // Oyuncu bu notu ödemeden önce okumalı; kesilmesin, alt satıra insin.
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 6)
    }

    private var blocks: some View {
        HStack(spacing: 18) {
            ForEach(Array([0, 2, 4].enumerated()), id: \.offset) { index, color in
                BlockImage(theme: theme, color: color, side: 54)
                    .rotationEffect(.degrees(Double(index - 1) * 10))
                    .offset(y: index == 1 ? -8 : 0)
                    .scaleEffect(isRevealed ? 1 : 0.01)
                    .animation(.spring(response: 0.4, dampingFraction: 0.5).delay(0.35 + Double(index) * 0.15), value: isRevealed)
            }
        }
        .padding(.top, 8)
    }

    @ViewBuilder
    private var record: some View {
        if presentation.isNewRecord {
            Label("Yeni rekor!", systemImage: "crown.fill")
                .font(theme.font(16))
                .foregroundStyle(Color(\.accent, of: theme))
                .padding(.vertical, 8)
                .padding(.horizontal, 16)
                .background(Color(\.accent, of: theme).opacity(0.16), in: PanelShape(theme: theme))
        } else {
            Text("En yüksek \(presentation.highScore, format: .number)")
                .font(theme.font(15, .body))
                .foregroundStyle(Color(\.soft, of: theme))
        }
    }
}

#Preview("Nova") {
    GameOverOverlayView(
        presentation: GameOverPresentation(score: 1240, highScore: 1980, isNewRecord: false), onReplay: {}, onHome: {}
    )
}

#Preview("Devam et") {
    GameOverOverlayView(
        presentation: GameOverPresentation(score: 1240, highScore: 1980, isNewRecord: false),
        continueOffer: .buy(price: "₺39,99"), onReplay: {}, onHome: {}
    )
}

#Preview("Jöle, rekor") {
    GameOverOverlayView(
        presentation: GameOverPresentation(score: 2400, highScore: 2400, isNewRecord: true), onReplay: {}, onHome: {}
    )
    .environment(\.theme, .jole)
}
