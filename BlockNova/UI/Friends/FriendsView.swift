import SwiftUI

struct FriendsView: View {
    private enum Problem {
        case signedOut, restricted
    }

    let history: DuelHistoryStore
    /// Oda kodlu düello Game Center girişi istemez; diğerleri ister.
    let isSignedIn: Bool
    /// nil: bu iOS sürümünde meydan okuma yok.
    let hasActiveChallenge: Bool?
    /// Hesapta çok oyunculu oyunlar kapalıysa false döner.
    let onInvite: () -> Bool
    let onOpenRooms: () -> Void
    let onCreateChallenge: () -> Void
    let onPlayChallenge: () -> Void

    @Environment(\.theme) private var theme
    @State private var problem: Problem?
    @State private var showsHistory = false

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                section("1v1 Düello", "Aynı anda, aynı parçalarla 2 dakika. Yüksek skor kazanır.") {
                    PrimaryButton(title: "Arkadaşını davet et", fontSize: 20) {
                        guard isSignedIn else { return problem = .signedOut }
                        if !onInvite() { problem = .restricted }
                    }
                }
                section("Kodla Düello", "Oda kur, kodu gönder. iPhone ve Android birbirine karşı oynar.") {
                    PrimaryButton(title: "Oda kur ya da katıl", fontSize: 20, action: onOpenRooms)
                }
                DuelTextButton(title: "Düello geçmişi") {
                    TapFeedback.play()
                    showsHistory = true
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
        .presentationDetents(hasActiveChallenge == nil ? [.fraction(0.6), .large] : [.fraction(0.9)])
        .presentationDragIndicator(.visible)
        .presentationBackground { ThemeGradient(theme: theme) }
        .sheet(isPresented: $showsHistory) { DuelHistoryView(history: history) }
        .alert("Game Center'a giriş yapılmamış", isPresented: isShowing(.signedOut)) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Davet ve meydan okuma için iPhone Ayarları > Game Center bölümünden giriş yap. Kodla düello girişsiz de oynanır.")
        }
        .alert("Çok oyunculu oyunlar kapalı", isPresented: isShowing(.restricted)) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Bu iPhone'daki Ekran Süresi ya da Game Center ayarları arkadaşlarla oynamaya izin vermiyor.")
        }
    }

    private func isShowing(_ shown: Problem) -> Binding<Bool> {
        Binding { problem == shown } set: { if !$0 { problem = nil } }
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
        PrimaryButton(title: "Meydan oku", fontSize: 20) {
            if isSignedIn { onCreateChallenge() } else { problem = .signedOut }
        }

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
    FriendsView(history: DuelHistoryStore(), isSignedIn: true, hasActiveChallenge: true, onInvite: { true }, onOpenRooms: {}, onCreateChallenge: {}, onPlayChallenge: {})
}

#Preview("iOS 26 öncesi") {
    FriendsView(history: DuelHistoryStore(), isSignedIn: false, hasActiveChallenge: nil, onInvite: { false }, onOpenRooms: {}, onCreateChallenge: {}, onPlayChallenge: {})
        .environment(\.theme, .jole)
}
