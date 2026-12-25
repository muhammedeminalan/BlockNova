import Foundation
import Testing
@testable import BlockNova

struct RoomDuelModelTests {
    private let server = FakeRoomServer()
    private let settings = SettingsManager(defaults: .isolated())
    private let history = DuelHistoryStore(defaults: .isolated())
    private let model: RoomDuelModel

    init() {
        model = RoomDuelModel(settings: settings, connector: server, history: history)
    }

    @Test func finishedRoundGoesToTheHistory() throws {
        model.createRoom()
        server.link.onEvent(.opened)
        server.receive(#"{"type":"room","code":"ABC234","token":"gizli"}"#)
        server.receive(#"{"type":"opponent","name":"Efe","connected":true}"#)
        server.receive(#"{"type":"start","round":1,"countdownMs":3000,"durationMs":120000,"pieces":[["single","single","single"]]}"#)
        server.receive(#"{"type":"result","outcome":"won","score":70,"opponentScore":20,"reason":"score"}"#)
        let record = try #require(history.records.first)
        #expect(record.opponentName == "Efe")
        #expect(record.myScore == 70)
        #expect(record.opponentScore == 20)
        #expect(record.outcome == .won)
    }

    /// Kodu girmek kabul etmektir: son harfte kendiliğinden odaya girilir.
    @Test func lastLetterJoinsTheRoom() {
        model.type("abc-23")
        #expect(model.typedCode == "ABC23")
        #expect(model.match == nil)
        model.type("ABC234")
        #expect(model.match?.code == "ABC234")
        #expect(server.links.count == 1)
    }

    /// Yanlış kodda oyuncu yazdığını kaybetmeden düzeltebilmeli.
    @Test func wrongCodeReturnsToTheLobby() {
        model.type("ABC234")
        server.link.onEvent(.opened)
        server.receive(#"{"type":"error","reason":"room_not_found"}"#)
        model.returnToLobbyIfFailed()
        #expect(model.match == nil)
        #expect(model.lobbyError == "room_not_found")
        #expect(model.typedCode == "ABC234")

        model.joinTypedRoom()
        #expect(server.links.count == 2)
        #expect(model.lobbyError == nil)
    }

    @Test func failureAfterTheGameStartedStaysOnScreen() throws {
        model.createRoom()
        server.link.onEvent(.opened)
        server.receive(#"{"type":"room","code":"ABC234","token":"gizli"}"#)
        server.receive(#"{"type":"start","round":1,"countdownMs":3000,"durationMs":120000,"pieces":[["single","single","single"]]}"#)
        server.receive(#"{"type":"closed","reason":"expired"}"#)
        model.returnToLobbyIfFailed()
        #expect(try #require(model.match).isOver)
    }

    @Test func nameIsTrimmedSavedAndLimited() {
        model.playerName = "  Ada "
        model.createRoom()
        server.link.onEvent(.opened)
        #expect(server.link.sent.first?.name == "Ada")
        model.playerName = String(repeating: "a", count: 50)
        #expect(settings.playerName.count == RoomDuelModel.maxNameLength)
    }

    @Test func leavingClosesTheRoom() {
        model.createRoom()
        server.link.onEvent(.opened)
        #expect(model.isBusy)
        model.leave()
        #expect(server.link.sent.last?.type == .leave)
        #expect(!model.isBusy)
    }

    /// Oda açıkken gelen Game Center daveti odayı bozmamalı.
    @Test func openRoomIsNotInterrupted() throws {
        let defaults = UserDefaults.isolated()
        let router = AppRouter(services: AppServices(
            saves: GameSaveStore(defaults: defaults), highScores: HighScoreStore(defaults: defaults, cloud: nil), rooms: server,
            duelHistory: history
        ))
        router.finishLoading()
        router.showRoomDuel()
        #expect(router.services.matchmaking.canAcceptInvite())
        guard case .room(let model) = router.screen else { Issue.record("Oda ekranı açılmadı"); return }
        model.createRoom()
        server.link.onEvent(.opened)
        #expect(!router.services.matchmaking.canAcceptInvite())
        router.openChallenge()
        #expect(model.isBusy)
        router.showHome()
        #expect(server.link.sent.last?.type == .leave)
        #expect(server.link.isClosed)
    }
}
