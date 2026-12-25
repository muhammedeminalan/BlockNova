import Observation

@Observable
final class AppRouter {
    enum Screen {
        case loading
        case home
        case game(GameScreenModel)
        case duel(DuelMatch)
        case room(RoomDuelModel)
    }

    private(set) var screen = Screen.loading
    var isSettingsPresented = false
    var isFriendsPresented = false
    var isLivesStorePresented = false
    /// Yükleme sürerken gelen istek; ekran açılınca oynatılır.
    @ObservationIgnored private var hasPendingChallenge = false

    @ObservationIgnored let services: AppServices

    init(services: AppServices = AppServices()) {
        self.services = services
        services.challenges.onPlayRequest = { [weak self] in self?.openChallenge() }
        services.matchmaking.onMatch = { [weak self] in self?.showDuel($0) }
        services.matchmaking.canAcceptInvite = { [weak self] in self?.isDueling == false }
    }

    var isInGame: Bool {
        if case .game = screen { true } else { false }
    }

    /// Süren bir düello ya da arkadaş bekleyen bir oda var mı? Sonuç ekranı sayılmaz.
    private var isDueling: Bool {
        switch screen {
        case .duel(let match): !match.isOver
        case .room(let model): model.isBusy
        case .loading, .home, .game: false
        }
    }

    /// Yükleme sürerken davet kabul edildiyse düello ekranı korunur.
    func finishLoading() {
        guard case .loading = screen else { return }
        #if DEBUG
        if DuelDemo.isRequested { return showDuel(DuelDemo.start()) }
        #endif
        showHome()
    }

    func showDuel(_ transport: any DuelTransport) {
        leaveScreen()
        let match = DuelMatch(transport: transport)
        match.onFinish = { [history = services.duelHistory, name = match.opponentName] in history.add($0, against: name) }
        screen = .duel(match)
    }

    func showRoomDuel() {
        leaveScreen()
        screen = .room(RoomDuelModel(settings: .shared, connector: services.rooms, history: services.duelHistory))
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
        } else if !isDueling {
            showGame(.challenge)
        }
    }

    private func leaveScreen() {
        switch screen {
        case .game(let model): model.leave()
        case .duel(let match): match.leave()
        case .room(let model): model.leave()
        case .loading, .home: break
        }
        isSettingsPresented = false
        isFriendsPresented = false
        isLivesStorePresented = false
    }
}
