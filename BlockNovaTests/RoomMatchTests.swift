import Foundation
import Testing
@testable import BlockNova

/// Sahte sunucu: gidenleri biriktirir, gelenleri test verir.
final class FakeRoomServer: RoomConnector {
    final class Link: RoomConnection {
        let onEvent: (RoomConnectionEvent) -> Void
        private(set) var sent: [RoomClientMessage] = []
        private(set) var isClosed = false

        init(onEvent: @escaping (RoomConnectionEvent) -> Void) { self.onEvent = onEvent }

        func send(_ text: String) {
            guard let message = try? JSONDecoder().decode(RoomClientMessage.self, from: Data(text.utf8)) else {
                Issue.record("Çözülemeyen mesaj: \(text)")
                return
            }
            sent.append(message)
        }

        func close() { isClosed = true }
    }

    private(set) var links: [Link] = []
    var link: Link { links[links.count - 1] }

    func open(onEvent: @escaping (RoomConnectionEvent) -> Void) -> any RoomConnection {
        let link = Link(onEvent: onEvent)
        links.append(link)
        return link
    }

    func receive(_ text: String) { link.onEvent(.message(text)) }
}

struct RoomMatchTests {
    /// Bir telefon, sunucu ve saat.
    private final class Table {
        var time: Duration = .seconds(1)
        let server = FakeRoomServer()
        private(set) var match: RoomMatch! = nil

        init(code: String? = nil, opens: Bool = true) {
            match = RoomMatch(name: "Ada", joinCode: code, connector: server, now: { [unowned self] in time })
            match.start()
            if opens { server.link.onEvent(.opened) }
        }

        var sent: [RoomClientMessage] { server.link.sent }

        func receive(_ text: String) { server.receive(text) }

        func pass(_ milliseconds: Int) {
            time += .milliseconds(milliseconds)
            match.tick()
        }

        func startPlaying() {
            receive(RoomMatchTests.room)
            receive(#"{"type":"opponent","name":"Efe","connected":true}"#)
            receive(RoomMatchTests.start())
            pass(3000)
        }

        func play(col: Int) throws {
            let session = try #require(match.session)
            let slot = try #require(session.tray.firstIndex { $0 != nil })
            let origin = GridPoint(0, col)
            _ = try #require(session.place(slot: slot, at: origin))
            match.moveMade(slot: slot, at: origin)
        }

        func fail(seconds: Int) {
            for _ in 0..<seconds {
                server.link.onEvent(.closed)
                pass(1000)
            }
        }
    }

    fileprivate static let room = #"{"type":"room","code":"ABC234","token":"gizli","expiresMs":600000}"#
    private static let lost = #"{"type":"result","outcome":"lost","score":5,"opponentScore":10,"reason":"score"}"#
    fileprivate static func start(round: Int = 1) -> String {
        #"{"type":"start","round":\#(round),"countdownMs":3000,"durationMs":120000,"pieces":[["single","single","single"]]}"#
    }

    private static let create = RoomClientMessage(type: .create, proto: 1, rules: 1, name: "Ada")

    private func playing() -> Table {
        let table = Table()
        table.startPlaying()
        #expect(table.match.phase == .playing)
        return table
    }

    private func isFinished(_ match: RoomMatch) -> Bool {
        if case .finished = match.phase { true } else { false }
    }

    // MARK: - Odaya giriş

    @Test func creatingShowsTheCode() {
        let table = Table()
        #expect(table.sent == [Self.create])
        table.receive(Self.room)
        #expect(table.match.phase == .waiting)
        #expect(table.match.code == "ABC234")
    }

    @Test func joiningSendsTheCode() {
        #expect(Table(code: "ABC234").sent == [RoomClientMessage(type: .join, proto: 1, rules: 1, name: "Ada", code: "ABC234")])
    }

    @Test func wrongCodeFailsWithoutRetrying() {
        let table = Table(code: "ABC234")
        table.receive(#"{"type":"error","reason":"room_not_found"}"#)
        #expect(table.match.phase == .failed("room_not_found"))
        #expect(table.server.link.isClosed)
        table.server.link.onEvent(.closed)
        table.pass(60_000)
        #expect(table.match.phase == .failed("room_not_found"))
        #expect(table.server.links.count == 1)
    }

    @Test func sleepingServerIsWaitedFor() {
        let table = Table(opens: false)
        for _ in 0..<6 {
            table.time += .seconds(10)
            table.server.link.onEvent(.closed)
            #expect(table.match.phase == .connecting)
            table.pass(1000)
        }
        table.server.link.onEvent(.opened)
        #expect(table.sent == [Self.create])
        table.receive(Self.room)
        #expect(table.match.phase == .waiting)
    }

    @Test func unreachableServerFails() {
        let table = Table(opens: false)
        table.time += .seconds(90)
        table.server.link.onEvent(.closed)
        #expect(table.match.phase == .failed(RoomMatch.unreachable))
    }

    /// Selam gittiyse oda kurulmuş olabilir; yeniden denemek ikinci bir oda açardı.
    @Test func lostGreetingIsNotRepeated() {
        let table = Table()
        table.server.link.onEvent(.closed)
        #expect(table.match.phase == .failed(RoomMatch.unreachable))
    }

    @Test func leavingStopsWaitingForTheServer() {
        let table = Table(opens: false)
        table.server.link.onEvent(.closed)
        table.match.leave()
        table.pass(5000)
        #expect(table.server.links.count == 1)
    }

    /// Oyuncu WhatsApp'tayken "buradayım" dememeliyiz; maç onsuz başlardı.
    @Test func checkIsAnsweredOnlyOnScreen() {
        let table = Table()
        table.receive(Self.room)
        table.match.setVisible(false)
        table.receive(#"{"type":"check"}"#)
        #expect(table.sent.count == 1)
        table.match.setVisible(true)
        #expect(table.sent.last == RoomClientMessage(type: .ready))
    }

    // MARK: - Oyun

    @Test func clockRunsCountdownThenGameThenDone() throws {
        let table = Table()
        table.receive(Self.room)
        table.receive(Self.start())
        let session = try #require(table.match.session)
        #expect(table.match.phase == .countdown(3))
        #expect(session.isPaused)
        table.pass(2001)
        #expect(table.match.phase == .countdown(1))
        table.pass(999)
        #expect(table.match.phase == .playing)
        #expect(table.match.secondsLeft == 120)
        #expect(!session.isPaused)
        table.pass(120_000)
        #expect(table.match.phase == .finishing)
        #expect(session.isPaused)
        #expect(table.sent.last == RoomClientMessage(type: .done, round: 1, seq: 0))
    }

    @Test func movesCarryMyScoreAndBoard() throws {
        let table = playing()
        try table.play(col: 0)
        #expect(table.sent.last == RoomClientMessage(
            type: .move, round: 1, seq: 1, slot: 0, row: 0, col: 0, score: 5, board: "0000000000000001"
        ))
    }

    @Test func onlyTheServerDeclaresTheWinner() throws {
        let table = playing()
        table.receive(#"{"type":"progress","score":900,"board":"8000000000000001"}"#)
        #expect(table.match.opponentScore == 900)
        #expect(table.match.opponentBoard == UInt64(0x8000_0000_0000_0001))
        table.receive(#"{"type":"result","outcome":"won","score":5,"opponentScore":900,"reason":"opponent_dropped"}"#)
        #expect(table.match.phase == .finished(
            RoomResult(outcome: .won, myScore: 5, opponentScore: 900, reason: "opponent_dropped")
        ))
        #expect(try #require(table.match.session).isPaused)
    }

    @Test func unknownPieceAsksForAnUpdate() {
        let table = Table()
        table.receive(Self.room)
        table.receive(#"{"type":"start","round":1,"countdownMs":1,"durationMs":1,"pieces":[["yeniParca","single","single"]]}"#)
        #expect(table.match.phase == .failed("upgrade_required"))
        #expect(table.sent.last == RoomClientMessage(type: .leave))
    }

    // MARK: - Kopma

    /// Kopukken yapılan hamleler, sunucunun aldıkları atlanarak sırayla gider.
    @Test func missingMovesAreSentAfterReconnecting() throws {
        let table = playing()
        try table.play(col: 0)
        try table.play(col: 1)
        table.receive(#"{"type":"ack","seq":1}"#)
        table.server.link.onEvent(.closed)
        #expect(!table.match.isConnected)
        try table.play(col: 2)

        table.pass(1000)
        table.server.link.onEvent(.opened)
        #expect(table.sent == [RoomClientMessage(type: .resume, proto: 1, rules: 1, code: "ABC234", token: "gizli")])
        try table.play(col: 3)
        #expect(table.sent.count == 1, "sunucu nerede kaldığını söylemeden hamle gitmemeli")

        table.receive(Self.room)
        table.receive(Self.start())
        table.receive(#"{"type":"ack","seq":1}"#)
        #expect(table.sent.dropFirst().map(\.seq) == [2, 3, 4])
        #expect(BoardMask(try #require(table.match.session).board).filledCount == 4, "tur baştan başlamamalı")
    }

    /// Süre kopukken biterse "bitti" haberi dönünce gider; yoksa oyuncu haksız yere kaybederdi.
    @Test func doneIsSentAfterReconnecting() {
        let table = playing()
        table.pass(119_500)
        table.server.link.onEvent(.closed)
        table.pass(1000)
        #expect(table.match.phase == .finishing)
        table.server.link.onEvent(.opened)
        table.receive(Self.room)
        table.receive(Self.start())
        table.receive(#"{"type":"ack"}"#)
        #expect(table.sent.last == RoomClientMessage(type: .done, round: 1, seq: 0))
    }

    /// Sunucu sonucu bir dakika saklar; ağ geç gelse de oyuncu sonucunu görmeli.
    @Test func keepsTryingWhileTheServerRemembersTheResult() {
        let table = playing()
        table.fail(seconds: 60)
        #expect(table.match.phase == .finishing || table.match.phase == .playing)
        table.server.link.onEvent(.opened)
        table.receive(Self.room)
        table.receive(#"{"type":"result","outcome":"lost","score":5,"opponentScore":10,"reason":"opponent_dropped"}"#)
        #expect(isFinished(table.match))
    }

    @Test func givesUpWhenTheServerNeverAnswers() {
        let table = playing()
        for _ in 0..<90 where !table.match.isOver { table.fail(seconds: 1) }
        #expect(table.match.phase == .failed(RoomMatch.unreachable))
    }

    @Test func oldConnectionCannotDisturbTheNewOne() {
        let table = playing()
        let old = table.server.link
        old.onEvent(.closed)
        table.pass(1000)
        table.server.link.onEvent(.opened)
        table.receive(Self.room)
        old.onEvent(.closed)
        old.onEvent(.message(#"{"type":"closed","reason":"expired"}"#))
        #expect(table.match.isConnected)
        #expect(table.match.phase == .playing)
    }

    // MARK: - Sonuç ve tekrar

    /// Kopukken basılan "Tekrar oyna" kaybolursa iki oyuncu da birbirini boşuna bekler.
    @Test func rematchAskedOfflineIsSentAfterReconnecting() {
        let table = playing()
        table.receive(Self.lost)
        table.server.link.onEvent(.closed)
        table.match.rematch()
        table.pass(1000)
        table.server.link.onEvent(.opened)
        table.receive(Self.room)
        table.receive(Self.lost)
        #expect(table.sent.last == RoomClientMessage(type: .rematch))
    }

    @Test func rematchStartsClean() throws {
        let table = playing()
        try table.play(col: 0)
        table.receive(Self.lost)
        table.receive(#"{"type":"rematch"}"#)
        #expect(table.match.opponentWantsRematch)
        table.match.rematch()
        let old = table.match.session
        table.receive(Self.start(round: 2))
        #expect(table.match.phase == .countdown(3))
        #expect(table.match.session !== old)
        #expect(table.match.session?.score == 0)
        #expect(!table.match.opponentWantsRematch)
        #expect(!table.match.wantsRematch)
    }

    /// Sonuç ekrandayken oda kapanırsa sonuç kaybolmamalı.
    @Test func resultStaysWhenTheRoomCloses() {
        let table = playing()
        table.receive(#"{"type":"result","outcome":"draw","reason":"score"}"#)
        table.receive(#"{"type":"closed","reason":"expired"}"#)
        #expect(isFinished(table.match))
        #expect(!table.match.canRematch)
    }

    /// Kopup dönünce sunucu sonucu yeniden yollar; geçmişe iki kez yazılmamalı.
    @Test func eachRoundIsReportedOnce() {
        let table = playing()
        var results: [RoomResult] = []
        table.match.onFinish = { results.append($0) }
        table.receive(Self.lost)
        table.receive(Self.lost)
        #expect(results == [RoomResult(outcome: .lost, myScore: 5, opponentScore: 10, reason: "score")])

        table.receive(Self.start(round: 2))
        table.receive(Self.lost)
        #expect(results.count == 2)
        table.match.leave()
        #expect(results.count == 2)
    }

    @Test func leavingMidGameIsReportedAsALoss() throws {
        let table = playing()
        var results: [RoomResult] = []
        table.match.onFinish = { results.append($0) }
        try table.play(col: 0)
        table.receive(#"{"type":"progress","score":900,"board":"8000000000000001"}"#)
        let score = try #require(table.match.session).score
        table.match.leave()
        #expect(results == [RoomResult(outcome: .lost, myScore: score, opponentScore: 900, reason: RoomResult.youLeft)])
    }

    /// Geri sayımda çıkınca oda kapanır; kimse kazanmaz.
    @Test func leavingBeforeTheGameStartsIsNotReported() {
        let table = Table()
        var results: [RoomResult] = []
        table.match.onFinish = { results.append($0) }
        table.receive(Self.room)
        table.receive(Self.start())
        table.match.leave()
        #expect(results.isEmpty)
    }

    @Test func leavingTellsTheServer() {
        let table = playing()
        table.match.leave()
        #expect(table.sent.last == RoomClientMessage(type: .leave))
        #expect(table.server.link.isClosed)
        table.pass(60_000)
        #expect(table.server.links.count == 1)
    }

    // MARK: - Biçim

    @Test func badMessagesAreIgnored() {
        #expect(RoomServerMessage(text: "bozuk") == nil)
        #expect(RoomServerMessage(text: #"{"type":"room","yeniAlan":1}"#)?.type == "room")
        let table = Table()
        table.receive(#"{"type":"yeniTur"}"#)
        #expect(table.match.phase == .connecting)
    }

    @Test func emptyFieldsAreNotSent() {
        #expect(RoomClientMessage(type: .leave).encoded() == #"{"type":"leave"}"#)
    }

    @Test func codeIsCleaned() {
        #expect(RoomCode.clean(" abc-234 ") == "ABC234")
        #expect(RoomCode.clean("ABC2345") == "ABC234")
        #expect(RoomCode.clean("iIlLoO01ı") == "")
    }

    @Test func boardIsSixteenHexDigits() {
        #expect(BoardMask().hex == "0000000000000000")
        #expect(BoardMask(bits: .max).hex == "ffffffffffffffff")
    }
}
