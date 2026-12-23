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

    @ObservationIgnored let services: AppServices

    init(services: AppServices = AppServices()) {
        self.services = services
    }

    var isInGame: Bool {
        if case .game = screen { true } else { false }
    }

    func showHome() {
        isSettingsPresented = false
        screen = .home
    }

    func showGame() {
        isSettingsPresented = false
        screen = .game(GameScreenModel(services: services, theme: SettingsManager.shared.theme))
    }
}
