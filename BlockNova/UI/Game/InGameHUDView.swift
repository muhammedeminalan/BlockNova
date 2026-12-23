// Skor, rekor ve seri göstergesi. Toplam yüksekliği SceneMetrics.hudHeight'a sığmalıdır.

import SwiftUI

struct InGameHUDView: View {
    let score: Int
    let highScore: Int
    /// Kombo çarpanı; 1 ise gösterilmez.
    let multiplier: Int
    /// Kombonun bozulmasına kaç hamle kaldı.
    let streakMovesLeft: Int
    let onSettingsTap: () -> Void

    @Environment(\.theme) private var theme
    @State private var displayedScore: Double = 0
    @State private var scoreScale: CGFloat = 1

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                RecordPill(score: highScore)
                Spacer()
                Button(action: onSettingsTap) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color(\.ink, of: theme))
                        .frame(width: 38, height: 38)
                        .background(Color(\.panel, of: theme), in: PanelShape(theme: theme))
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Ayarlar")
            }
            .frame(height: 44)

            RollingNumber(value: displayedScore)
                .font(theme.font(44))
                .foregroundStyle(Color(\.ink, of: theme))
                .scaleEffect(scoreScale)
                .frame(height: 50)
                .allowsHitTesting(false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Skor \(score)")

            streakRow
                .frame(height: 18)
                .allowsHitTesting(false)

            Spacer()
        }
        .padding(.top, 4)
        .padding(.horizontal, 16)
        .onAppear { displayedScore = Double(score) }
        .onChange(of: score) { old, new in animateScore(from: old, to: new) }
    }

    @ViewBuilder
    private var streakRow: some View {
        if multiplier > 1 {
            HStack(spacing: 10) {
                Text("Kombo ×\(multiplier)")
                    .contentTransition(.numericText())
                    .font(theme.font(14, .body))
                HStack(spacing: 5) {
                    ForEach(0..<GameSession.streakGraceMoves, id: \.self) { index in
                        Circle()
                            .frame(width: 8, height: 8)
                            .opacity(index < streakMovesLeft ? 1 : 0.25)
                    }
                }
            }
            .foregroundStyle(Color(\.accent, of: theme))
            .transition(.opacity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Kombo \(multiplier), bozulmasına \(streakMovesLeft) hamle")
        }
    }

    private func animateScore(from old: Int, to new: Int) {
        guard new > old else {
            displayedScore = Double(new)
            return
        }
        withAnimation(.easeOut(duration: 0.5)) { displayedScore = Double(new) }
        // Büyük kazançta skor daha çok büyür.
        withAnimation(.easeOut(duration: 0.12)) { scoreScale = new - old >= 100 ? 1.16 : 1.05 }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.6).delay(0.14)) { scoreScale = 1 }
    }
}

struct RollingNumber: View, Animatable {
    var value: Double

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(max(0, Int(value.rounded())), format: .number)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }
}

#Preview {
    ZStack {
        BackdropView(theme: .nova)
        InGameHUDView(score: 8760, highScore: 20000, multiplier: 3, streakMovesLeft: 2, onSettingsTap: {})
    }
}
