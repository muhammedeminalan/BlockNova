import Observation

@Observable
final class AppRouter {
    enum Screen {
        case loading
        case home
        case game(GameScreenModel)
    }

    private(set) var screen = Screen.loading
    var isSettingsPresented = false
    var isFriendsPresented = false
    /// Yükleme sürerken gelen istek; ekran açılınca oynatılır.
    @ObservationIgnored private var hasPendingChallenge = false

    @ObservationIgnored let services: AppServices

    init(services: AppServices = AppServices()) {
        self.services = services
        services.challenges.onPlayRequest = { [weak self] in self?.openChallenge() }
    }

    var isInGame: Bool {
        if case .game = screen { true } else { false }
    }

    func showHome() {
        leaveScreen()
        screen = .home
        if hasPendingChallenge { showGame(.challenge) }
    }

    func showGame(_ mode: GameMode = .solo) {
        leaveScreen()
        hasPendingChallenge = false
        screen = .game(GameScreenModel(services: services, theme: SettingsManager.shared.theme, mode: mode))
    }

    /// Games uygulamasından gelen "Oyna".
    func openChallenge() {
        if case .loading = screen {
            hasPendingChallenge = true
        } else {
            showGame(.challenge)
        }
    }

    private func leaveScreen() {
        if case .game(let model) = screen { model.leave() }
        isSettingsPresented = false
        isFriendsPresented = false
    }
}
