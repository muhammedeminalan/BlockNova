import SwiftUI

struct FriendsView: View {
    let hasActiveChallenge: Bool
    let onCreate: () -> Void
    let onPlay: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("Meydan Okuma")
                    .font(theme.font(27))
                    .accessibilityAddTraits(.isHeader)
                Text("Arkadaşlarını seç, süreyi belirle. En yüksek skoru yapan kazanır.")
                    .font(theme.font(15, .body))
                    .multilineTextAlignment(.center)

                PrimaryButton(title: "Meydan oku", fontSize: 20, action: onCreate)

                Button(action: onPlay) {
                    Text("Sıramı oyna")
                        .font(theme.font(17, .body))
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Color(\.panel, of: theme), in: PanelShape(theme: theme))
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .disabled(!hasActiveChallenge)
                .opacity(hasActiveChallenge ? 1 : 0.45)

                Text(hasActiveChallenge
                    ? "Her oyun bir deneme sayılır. Yarıda çıkarsan o anki skorun gönderilir."
                    : "Süren bir meydan okuman yok.")
                    .font(theme.font(13, .body))
                    .foregroundStyle(Color(\.soft, of: theme))
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(Color(\.ink, of: theme))
            .padding(24)
            .padding(.top, 12)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground { ThemeGradient(theme: theme) }
    }
}

#Preview("Nova") {
    FriendsView(hasActiveChallenge: true, onCreate: {}, onPlay: {})
}
