// Düello göstergesi. InGameHUDView gibi SceneMetrics.hudHeight'a sığmalıdır.

import SwiftUI

struct DuelHUDView: View {
    let score: Int
    let multiplier: Int
    let secondsLeft: Int
    let opponentName: String
    let opponentScore: Int
    let opponentBoard: UInt64
    let isOpponentConnected: Bool
    /// Kendi bağlantımız. Yalnızca oda kodlu düello bildirir.
    var isConnected = true
    let onLeave: () -> Void

    @Environment(\.theme) private var theme

    private var isHurried: Bool { secondsLeft <= 10 }

    var body: some View {
        VStack {
            HStack(alignment: .top, spacing: 8) {
                mine.frame(maxWidth: .infinity, alignment: .leading)
                center
                opponent.frame(maxWidth: .infinity, alignment: .trailing)
            }
            .frame(height: 108, alignment: .top)
            Spacer()
        }
        .foregroundStyle(Color(\.ink, of: theme))
        .padding(.top, 4)
        .padding(.horizontal, 16)
    }

    private var mine: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Sen")
                .font(theme.font(14, .body))
                .foregroundStyle(Color(\.soft, of: theme))
            RollingNumber(value: Double(score))
                .font(theme.font(32))
                .animation(.easeOut(duration: 0.4), value: score)
            Text(isConnected ? (multiplier > 1 ? "Kombo ×\(multiplier)" : " ") : "Bağlanıyor…")
                .font(theme.font(13, .body))
                .foregroundStyle(Color(\.accent, of: theme))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Senin skorun \(score)")
    }

    private var center: some View {
        VStack(spacing: 2) {
            Text(Duration.seconds(secondsLeft), format: .time(pattern: .minuteSecond))
                .font(theme.font(22))
                .monospacedDigit()
                .foregroundStyle(Color(isHurried ? \.accent : \.ink, of: theme))
                .padding(.horizontal, 12)
                .frame(height: 40)
                .background(Color(\.panel, of: theme), in: PanelShape(theme: theme))
                .scaleEffect(isHurried && secondsLeft.isMultiple(of: 2) ? 1.08 : 1)
                .animation(.easeInOut(duration: 0.3), value: secondsLeft)
                .accessibilityLabel("Kalan süre \(secondsLeft) saniye")
            Button(action: onLeave) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Maçtan çık")
        }
        .fixedSize()
    }

    private var opponent: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(isOpponentConnected ? opponentName : "Bağlanıyor…")
                .font(theme.font(14, .body))
                .foregroundStyle(Color(isOpponentConnected ? \.soft : \.accent, of: theme))
                .lineLimit(1)
            RollingNumber(value: Double(opponentScore))
                .font(theme.font(20))
                .animation(.easeOut(duration: 0.4), value: opponentScore)
            MiniBoardView(bits: opponentBoard)
                .frame(width: 54, height: 54)
                .opacity(isOpponentConnected ? 1 : 0.4)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(opponentName), skor \(opponentScore)")
    }
}

/// Rakibin tahtası: yalnızca dolu ve boş hücreler.
struct MiniBoardView: View {
    let bits: UInt64
    @Environment(\.theme) private var theme

    var body: some View {
        Canvas { context, size in
            let cell = size.width / CGFloat(GameBoard.size)
            for index in 0..<(GameBoard.size * GameBoard.size) where bits & (1 << UInt64(index)) != 0 {
                let rect = CGRect(
                    x: CGFloat(index % GameBoard.size) * cell, y: CGFloat(index / GameBoard.size) * cell,
                    width: cell, height: cell
                )
                context.fill(Path(roundedRect: rect.insetBy(dx: 0.6, dy: 0.6), cornerRadius: 1.5), with: .color(Color(\.accent, of: theme)))
            }
        }
        .padding(3)
        .background(Color(\.panel, of: theme), in: .rect(cornerRadius: 7))
    }
}

#Preview {
    ZStack {
        BackdropView(theme: .nova)
        DuelHUDView(
            score: 12_480, multiplier: 3, secondsLeft: 74, opponentName: "Efe", opponentScore: 9_300,
            opponentBoard: 0xFF00_1818_3C00_0F0F, isOpponentConnected: true, onLeave: {}
        )
    }
}
