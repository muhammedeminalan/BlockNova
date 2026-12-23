import SwiftUI

struct RootView: View {
    @Bindable var router: AppRouter
    @State private var settings = SettingsManager.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        content
            .fullScreenCover(isPresented: $router.isSettingsPresented) {
                SettingsView(
                    settings: settings,
                    onClose: { router.isSettingsPresented = false },
                    onReturnToHome: router.isInGame ? { router.showHome() } : nil
                )
            }
            .sheet(isPresented: $router.isFriendsPresented) {
                FriendsView(
                    hasActiveChallenge: router.services.challenges.hasActiveChallenge,
                    onCreate: {
                        TapFeedback.play(.medium)
                        router.isFriendsPresented = false
                        router.services.challenges.showCreator()
                    },
                    onPlay: {
                        TapFeedback.play(.medium)
                        router.showGame(.challenge)
                    }
                )
                .task { await router.services.challenges.refresh() }
            }
            .environment(\.theme, settings.theme)
            // Durum çubuğu ve uyarılar temanın zemininde okunur kalsın.
            .preferredColorScheme(settings.theme.isLight ? .light : .dark)
            .onChange(of: settings.theme, initial: true) { SoundPlayer.shared.use(settings.theme) }
            .onChange(of: settings.isMusicEnabled) { SoundPlayer.shared.updateMusic() }
            .onChange(of: scenePhase, initial: true) { SoundPlayer.shared.setActive(scenePhase == .active) }
            .task { await SoundPlayer.shared.observeOtherAudio() }
            .task {
                router.services.gameCenter.signIn()
                await router.services.highScores.observeCloudChanges()
            }
    }

    @ViewBuilder
    private var content: some View {
        switch router.screen {
        case .loading:
            LoadingView(onFinish: router.showHome)
        case .home:
            HomeView(
                highScore: router.services.highScores.best,
                onPlay: {
                    TapFeedback.play(.medium)
                    router.showGame()
                },
                onOpenLeaderboard: {
                    TapFeedback.play()
                    return router.services.gameCenter.showLeaderboard()
                },
                onOpenFriends: friendsAction,
                onOpenSettings: openSettings
            )
        case .game(let model):
            GameContainerView(model: model, onReturnToHome: router.showHome, onOpenSettings: openSettings)
        }
    }

    /// Meydan okuma iOS 26 ister; daha eskisinde düğme hiç görünmez.
    private var friendsAction: (() -> Bool)? {
        guard ChallengeService.isSupported else { return nil }
        return {
            TapFeedback.play()
            guard router.services.gameCenter.isSignedIn else { return false }
            router.isFriendsPresented = true
            return true
        }
    }

    private func openSettings() {
        TapFeedback.play()
        router.isSettingsPresented = true
    }
}
