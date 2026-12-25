import SwiftUI

struct RootView: View {
    @Bindable var router: AppRouter
    @State private var settings = SettingsManager.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        content
            // Temalar denenirken her dokunuşta uyarı çıkmasın diye simge, Ayarlar kapanınca değişir.
            .fullScreenCover(isPresented: $router.isSettingsPresented, onDismiss: { AppIcon.apply(settings.theme) }) {
                SettingsView(
                    settings: settings,
                    onClose: { router.isSettingsPresented = false },
                    onReturnToHome: router.isInGame ? { router.showHome() } : nil
                )
            }
            .sheet(isPresented: $router.isFriendsPresented) {
                FriendsView(
                    history: router.services.duelHistory,
                    isSignedIn: router.services.gameCenter.isSignedIn,
                    hasActiveChallenge: ChallengeService.isSupported ? router.services.challenges.hasActiveChallenge : nil,
                    onInvite: {
                        TapFeedback.play(.medium)
                        return router.services.matchmaking.showInviter()
                    },
                    onOpenRooms: {
                        TapFeedback.play(.medium)
                        router.showRoomDuel()
                    },
                    onCreateChallenge: {
                        TapFeedback.play(.medium)
                        router.isFriendsPresented = false
                        router.services.challenges.showCreator()
                    },
                    onPlayChallenge: {
                        TapFeedback.play(.medium)
                        router.showGame(.challenge)
                    }
                )
                .task { await router.services.challenges.refresh() }
            }
            .sheet(isPresented: $router.isLivesStorePresented) {
                LivesStoreView(
                    owned: router.services.lives.available,
                    price: { router.services.purchases.price(of: $0, quantity: 1) },
                    onBuy: { await router.services.purchases.buy($0, quantity: 1) }
                )
                .task { await router.services.purchases.loadProducts() }
            }
            .environment(\.theme, settings.theme)
            // Durum çubuğu ve uyarılar temanın zemininde okunur kalsın.
            .preferredColorScheme(settings.theme.isLight ? .light : .dark)
            .onChange(of: settings.theme, initial: true) { SoundPlayer.shared.use(settings.theme) }
            .onChange(of: settings.isMusicEnabled) { SoundPlayer.shared.updateMusic() }
            .onChange(of: scenePhase, initial: true) { SoundPlayer.shared.setActive(scenePhase == .active) }
            .task { await SoundPlayer.shared.observeOtherAudio() }
            // Dinleyici geç başlarsa ebeveyn onayı gibi dışarıdan gelen ödemeler kaçar.
            .task { if usesStore { await router.services.purchases.listen() } }
            .task { if usesStore { await router.services.purchases.loadProducts() } }
            .task { await router.services.lives.observeCloudChanges() }
            .task {
                router.services.gameCenter.signIn()
                await router.services.highScores.observeCloudChanges()
            }
    }

    /// Birim testlerinde mağazaya testler bağlanır. Uygulama önce bağlanırsa test mağazası hiç görünmez.
    private var usesStore: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil
        #else
        true
        #endif
    }

    @ViewBuilder
    private var content: some View {
        switch router.screen {
        case .loading:
            LoadingView(onFinish: router.finishLoading)
        case .home:
            HomeView(
                highScore: router.services.highScores.best,
                lives: homeLives,
                onPlay: {
                    TapFeedback.play(.medium)
                    router.showGame()
                },
                onOpenLeaderboard: {
                    TapFeedback.play()
                    return router.services.gameCenter.showLeaderboard()
                },
                onOpenFriends: openFriends,
                onOpenSettings: openSettings,
                onOpenLives: {
                    TapFeedback.play()
                    router.isLivesStorePresented = true
                }
            )
        case .game(let model):
            GameContainerView(model: model, onReturnToHome: router.showHome, onOpenSettings: openSettings)
        case .duel(let match):
            DuelView(match: match, onReturnToHome: router.showHome)
                .id(ObjectIdentifier(match))
        case .room(let model):
            RoomDuelView(model: model, onReturnToHome: router.showHome)
        }
    }

    private var homeLives: Int? {
        let services = router.services
        let canBuy = LifePack.allCases.contains { services.purchases.price(of: $0, quantity: 1) != nil }
        return canBuy || services.lives.available > 0 ? services.lives.available : nil
    }

    private func openFriends() {
        TapFeedback.play()
        router.isFriendsPresented = true
    }

    private func openSettings() {
        TapFeedback.play()
        router.isSettingsPresented = true
    }
}
