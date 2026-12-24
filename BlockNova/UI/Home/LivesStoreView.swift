import SwiftUI

/// Can satın alma ekranı.
struct LivesStoreView: View {
    let owned: Int
    /// Satın alınamıyorsa nil.
    let price: (LifePack) -> String?
    let onBuy: (LifePack) async -> PurchaseResult

    @Environment(\.theme) private var theme
    @State private var isPurchasing = false
    @State private var lastResult: PurchaseResult?

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Text("Canlar")
                        .font(theme.font(25))
                        .accessibilityAddTraits(.isHeader)
                    LifeCount(count: owned, fontSize: 34)
                    Text("Oyun bitince canınla kaldığın yerden devam edersin. Aynı oyunda ilk devam 1, ikincisi 2, üçüncüsü 4 can ister.")
                        .font(theme.font(15, .body))
                }

                VStack(spacing: 14) {
                    ForEach(LifePack.allCases, id: \.self, content: buyButton)
                }
                .disabled(isPurchasing)
                .opacity(isPurchasing ? 0.5 : 1)
                .overlay { if isPurchasing { ProgressView().controlSize(.large).tint(Color(\.ink, of: theme)) } }

                VStack(spacing: 4) {
                    if let message { Text(message) }
                    Text("Devam edilen oyun liderlik tablosuna girmez.")
                }
                .font(theme.font(13, .body))
                .foregroundStyle(Color(\.soft, of: theme))
            }
            .foregroundStyle(Color(\.ink, of: theme))
            .multilineTextAlignment(.center)
            .padding(24)
            .padding(.top, 12)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.fraction(0.72), .large])
        .presentationDragIndicator(.visible)
        .presentationBackground { ThemeGradient(theme: theme) }
    }

    @ViewBuilder
    private func buyButton(_ pack: LifePack) -> some View {
        if let price = price(pack) {
            PrimaryButton(title: "\(pack.lives) can · \(price)", fontSize: 20) {
                TapFeedback.play(.medium)
                Task { await buy(pack) }
            }
        }
    }

    private var message: String? {
        if LifePack.allCases.allSatisfy({ price($0) == nil }) { return "Satın alma şu an kullanılamıyor" }
        return switch lastResult {
        case .bought: "Canların eklendi"
        case .pending: "Onay bekleniyor. Onaylanınca canların eklenir."
        case .failed: "Satın alma tamamlanamadı"
        case .cancelled, nil: nil
        }
    }

    private func buy(_ pack: LifePack) async {
        guard !isPurchasing else { return }
        isPurchasing = true
        lastResult = nil
        lastResult = await onBuy(pack)
        isPurchasing = false
    }
}

/// Kalp ve can sayısı.
struct LifeCount: View {
    @Environment(\.theme) private var theme
    let count: Int
    let fontSize: CGFloat

    var body: some View {
        HStack(spacing: fontSize * 0.35) {
            Image(systemName: "heart.fill")
                .foregroundStyle(Color(\.accent, of: theme))
            Text(count, format: .number)
                .foregroundStyle(Color(\.ink, of: theme))
                .lineLimit(1)
        }
        .font(theme.font(fontSize))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) can")
    }
}

/// Ana ekranın köşesindeki sayaç; dokununca can ekranı açılır.
struct LivesButton: View {
    @Environment(\.theme) private var theme
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                LifeCount(count: count, fontSize: 16)
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(Color(\.soft, of: theme))
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(Color(\.panel, of: theme), in: PanelShape(theme: theme))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(count) can, can al")
    }
}

#Preview("Nova") {
    LivesStoreView(owned: 3, price: { $0 == .single ? "₺19,99" : "₺79,99" }, onBuy: { _ in .cancelled })
}

#Preview("Jöle") {
    LivesStoreView(owned: 0, price: { $0 == .single ? "₺19,99" : "₺79,99" }, onBuy: { _ in .failed })
        .environment(\.theme, .jole)
}
