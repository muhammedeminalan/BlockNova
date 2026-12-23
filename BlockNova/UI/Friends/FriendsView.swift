import SwiftUI

struct FriendsView: View {
    /// nil: bu iOS sürümünde meydan okuma yok.
    let hasActiveChallenge: Bool?
    /// Hesapta çok oyunculu oyunlar kapalıysa false döner.
    let onInvite: () -> Bool
    let onCreateChallenge: () -> Void
    let onPlayChallenge: () -> Void

    @Environment(\.theme) private var theme
    @State private var showsRestriction = false

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                section("1v1 Düello", "Aynı anda, aynı parçalarla 2 dakika. Yüksek skor kazanır.") {
                    PrimaryButton(title: "Arkadaşını davet et", fontSize: 20) { showsRestriction = !onInvite() }
                }
                if let hasActiveChallenge {
                    section("Meydan Okuma", "Arkadaşlarını seç, süreyi belirle. Herkes istediği zaman oynar.") {
                        challengeButtons(isActive: hasActiveChallenge)
                    }
                }
            }
            .foregroundStyle(Color(\.ink, of: theme))
            .padding(24)
            .padding(.top, 12)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents(hasActiveChallenge == nil ? [.medium] : [.fraction(0.72), .large])
        .presentationDragIndicator(.visible)
        .presentationBackground { ThemeGradient(theme: theme) }
        .alert("Çok oyunculu oyunlar kapalı", isPresented: $showsRestriction) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Bu iPhone'daki Ekran Süresi ya da Game Center ayarları arkadaşlarla oynamaya izin vermiyor.")
        }
    }

    private func section(_ title: String, _ detail: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 12) {
            Text(title)
                .font(theme.font(25))
                .accessibilityAddTraits(.isHeader)
            Text(detail)
                .font(theme.font(15, .body))
                .multilineTextAlignment(.center)
            content()
        }
    }

    @ViewBuilder
    private func challengeButtons(isActive: Bool) -> some View {
        PrimaryButton(title: "Meydan oku", fontSize: 20, action: onCreateChallenge)

        Button(action: onPlayChallenge) {
            Text("Sıramı oyna")
                .font(theme.font(17, .body))
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(Color(\.panel, of: theme), in: PanelShape(theme: theme))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!isActive)
        .opacity(isActive ? 1 : 0.45)

        Text(isActive
            ? "Her oyun bir deneme sayılır. Yarıda çıkarsan o anki skorun gönderilir."
            : "Süren bir meydan okuman yok.")
            .font(theme.font(13, .body))
            .foregroundStyle(Color(\.soft, of: theme))
            .multilineTextAlignment(.center)
    }
}

#Preview("Nova") {
    FriendsView(hasActiveChallenge: true, onInvite: { true }, onCreateChallenge: {}, onPlayChallenge: {})
}

#Preview("iOS 26 öncesi") {
    FriendsView(hasActiveChallenge: nil, onInvite: { false }, onCreateChallenge: {}, onPlayChallenge: {})
        .environment(\.theme, .jole)
}
