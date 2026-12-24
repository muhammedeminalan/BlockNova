import SwiftUI

struct HomeView: View {
    let highScore: Int
    /// nil ise sayaç yoktur: satın alınamıyor ve oyuncunun canı da yok.
    let lives: Int?
    let onPlay: () -> Void
    /// Liderlik tablosu açılamadıysa false döner.
    let onOpenLeaderboard: () -> Bool
    /// Giriş yoksa false döner.
    let onOpenFriends: () -> Bool
    let onOpenSettings: () -> Void
    let onOpenLives: () -> Void

    @Environment(\.theme) private var theme
    @State private var heroFrame: CGRect?
    @State private var isRevealed = false
    @State private var showsSignInHint = false

    var body: some View {
        ZStack {
            BackdropView(theme: theme, hero: heroFrame)

            VStack(spacing: 0) {
                GameLogo()
                    // Geniş yazılı temalarda logo can sayacına değmesin.
                    .padding(.top, lives == nil ? 28 : 52)
                    .scaleEffect(isRevealed ? 1 : 0.6)
                    .opacity(isRevealed ? 1 : 0)

                Color.clear
                    .frame(maxHeight: .infinity)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { heroFrame = $0 }

                RecordPill(score: highScore, fontSize: 18)
                    .padding(.bottom, 28)

                PrimaryButton(title: "OYNA", action: onPlay)
                    .frame(maxWidth: 280)
                    .padding(.bottom, 28)

                HStack(spacing: 36) {
                    RoundButton(title: "Liderlik", symbol: "trophy.fill") { showsSignInHint = !onOpenLeaderboard() }
                    RoundButton(title: "Arkadaşlar", symbol: "person.2.fill") { showsSignInHint = !onOpenFriends() }
                    RoundButton(title: "Ayarlar", symbol: "gearshape.fill", action: onOpenSettings)
                }
                .padding(.bottom, 20)
            }
            .padding(.horizontal, 24)
            .overlay(alignment: .topTrailing) {
                if let lives { LivesButton(count: lives, action: onOpenLives).padding(.trailing, 16) }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) { isRevealed = true }
        }
        .alert("Game Center'a giriş yapılmamış", isPresented: $showsSignInHint) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Liderlik tablosu ve arkadaşlarınla oynamak için iPhone Ayarları > Game Center bölümünden giriş yap.")
        }
    }
}

private struct RoundButton: View {
    @Environment(\.theme) private var theme
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 20, weight: .bold))
                    .frame(width: 54, height: 54)
                    .background(Color(\.panel, of: theme), in: PanelShape(theme: theme))
                Text(title)
                    .font(theme.font(13, .body))
            }
            .foregroundStyle(Color(\.ink, of: theme))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

#Preview("Nova") {
    HomeView(highScore: 12_480, lives: 3, onPlay: {}, onOpenLeaderboard: { false }, onOpenFriends: { false }, onOpenSettings: {}, onOpenLives: {})
}

#Preview("Jöle") {
    HomeView(highScore: 12_480, lives: 3, onPlay: {}, onOpenLeaderboard: { false }, onOpenFriends: { false }, onOpenSettings: {}, onOpenLives: {})
        .environment(\.theme, .jole)
}

#Preview("Kristal") {
    HomeView(highScore: 12_480, lives: 3, onPlay: {}, onOpenLeaderboard: { false }, onOpenFriends: { false }, onOpenSettings: {}, onOpenLives: {})
        .environment(\.theme, .kristal)
}
