import SwiftUI

struct GameOverOverlayView: View {
    let presentation: GameOverPresentation
    var replayTitle = "Tekrar oyna"
    let onReplay: () -> Void
    let onHome: () -> Void

    @Environment(\.theme) private var theme
    @State private var isRevealed = false
    @State private var displayedScore: Double = 0

    var body: some View {
        ZStack {
            (theme.isLight ? Color(red: 0.35, green: 0.27, blue: 0.67).opacity(0.5) : Color.black.opacity(0.7))
                .ignoresSafeArea()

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

                PrimaryButton(title: replayTitle, fontSize: 20, action: onReplay)
                    .padding(.top, 6)

                Button(action: onHome) {
                    Text("Ana menü")
                        .font(theme.font(15, .body))
                        .foregroundStyle(Color(\.ink, of: theme))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 32)
            .padding(.top, 30)
            .padding(.bottom, 16)
            .frame(maxWidth: 330)
            .background { card }
            .scaleEffect(isRevealed ? 1 : 0.7)
            .opacity(isRevealed ? 1 : 0)
            .padding(.horizontal, 24)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.68)) { isRevealed = true }
            withAnimation(.easeOut(duration: 1).delay(0.35)) { displayedScore = Double(presentation.score) }
        }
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

    private var card: some View {
        RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous)
            .fill(LinearGradient(colors: theme.card.map { Color(uiColor: $0) }, startPoint: .top, endPoint: .bottom))
            .overlay {
                RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous)
                    .strokeBorder(Color(\.cardBorder, of: theme), lineWidth: theme.isLight ? 6 : 2)
            }
    }
}

#Preview("Nova") {
    GameOverOverlayView(
        presentation: GameOverPresentation(score: 1240, highScore: 1980, isNewRecord: false), onReplay: {}, onHome: {}
    )
}

#Preview("Jöle, rekor") {
    GameOverOverlayView(
        presentation: GameOverPresentation(score: 2400, highScore: 2400, isNewRecord: true), onReplay: {}, onHome: {}
    )
    .environment(\.theme, .jole)
}
