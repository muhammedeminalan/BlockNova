import SpriteKit
import SwiftUI
import Testing
@testable import BlockNova

struct DuelTests {
    /// İki telefonu ve saati birlikte ilerletir.
    private final class Table {
        var time: Duration = .zero
        let link: LoopbackDuelTransport
        let link2: LoopbackDuelTransport
        private(set) var ada: DuelMatch! = nil
        private(set) var efe: DuelMatch! = nil

        init() {
            (link, link2) = LoopbackDuelTransport.pair()
            ada = DuelMatch(transport: link, now: { [unowned self] in time }, makeNonce: { 11 })
            efe = DuelMatch(transport: link2, now: { [unowned self] in time }, makeNonce: { 22 })
        }

        func pass(_ seconds: Double) {
            for _ in 0..<Int(seconds * 10) {
                time += .milliseconds(100)
                ada.tick()
                efe.tick()
            }
        }

        func startPlaying() {
            pass(0.2)
            pass(Double(DuelRules.countdown))
        }
    }

    private func playOneMove(_ match: DuelMatch) throws {
        let session = try #require(match.session)
        for (slot, type) in session.tray.enumerated() {
            guard let type, let origin = GameBoard.allPoints.first(where: { session.board.canPlace(type.shape, at: $0) }) else { continue }
            _ = try #require(session.place(slot: slot, at: origin))
            match.moveMade()
            return
        }
    }

    private func result(_ match: DuelMatch) -> DuelResult? {
        if case .finished(let result) = match.phase { result } else { nil }
    }

    @Test func bothPlayersGetTheSamePieces() throws {
        let table = Table()
        table.startPlaying()
        #expect(table.ada.phase == .playing)
        #expect(table.efe.phase == .playing)
        #expect(table.ada.secondsLeft == table.efe.secondsLeft)
        #expect(try #require(table.ada.session).tray == #require(table.efe.session).tray)

        // Biri oynasa da diğerinin sıradaki parçaları değişmez.
        var first = SharedPieceSequence(seed: 5)
        var second = SharedPieceSequence(seed: 5)
        for _ in 0..<50 {
            #expect(first.nextSet(for: GameBoard(), streak: 0) == second.nextSet(for: GameBoard(["XXXXXXX"]), streak: 4))
        }
    }

    /// Bu sıra değişirse eski ve yeni sürüm farklı parça görür: `DuelRules.version` artırılmalı.
    @Test func sequenceIsPinnedToTheProtocolVersion() {
        var sequence = SharedPieceSequence(seed: 2026)
        let names = (0..<3).flatMap { _ in sequence.nextSet(for: GameBoard(), streak: 0) }.map(\.rawValue)
        #expect(DuelRules.version == 1)
        #expect(names == [
            "horizontal3", "miniL", "horizontal2",
            "horizontal3", "square2x2", "lShape",
            "lShape", "sShape", "horizontal3",
        ])
    }

    @Test func movesAreBlockedBeforeStartAndAfterTheEnd() throws {
        let table = Table()
        table.pass(0.2)
        #expect(table.ada.phase == .countdown(3))
        let session = try #require(table.ada.session)
        #expect(session.place(slot: 0, at: GridPoint(0, 0)) == nil)

        table.pass(3)
        try playOneMove(table.ada)
        table.pass(121)
        #expect(session.place(slot: 1, at: GridPoint(5, 5)) == nil)
    }

    @Test func higherScoreWinsAndBothAgree() throws {
        let table = Table()
        table.startPlaying()
        try playOneMove(table.ada)
        let score = try #require(table.ada.session).score
        #expect(table.efe.opponentScore == score)
        #expect(table.efe.opponentBoard == BoardMask(try #require(table.ada.session).board).bits)

        table.pass(121)
        #expect(result(table.ada) == DuelResult(myScore: score, opponentScore: 0))
        #expect(result(table.ada)?.outcome == .won)
        #expect(result(table.efe)?.outcome == .lost)
    }

    @Test func equalScoresAreADraw() {
        let table = Table()
        table.startPlaying()
        table.pass(121)
        #expect(result(table.ada)?.outcome == .draw)
        #expect(result(table.efe)?.outcome == .draw)
    }

    @Test func leavingGivesTheWinToTheOther() throws {
        let table = Table()
        table.startPlaying()
        try playOneMove(table.efe)
        table.efe.leave()
        #expect(result(table.ada)?.outcome == .won)
        #expect(result(table.ada)?.opponentLeft == true)
        #expect(!table.ada.canRematch)
    }

    @Test func bothPhonesReportTheSameMatchOnce() throws {
        let table = Table()
        var ada: [DuelResult] = [], efe: [DuelResult] = []
        table.ada.onFinish = { ada.append($0) }
        table.efe.onFinish = { efe.append($0) }
        table.startPlaying()
        try playOneMove(table.ada)
        let score = try #require(table.ada.session).score
        table.pass(121)
        #expect(ada == [DuelResult(myScore: score, opponentScore: 0)])
        #expect(efe == [DuelResult(myScore: 0, opponentScore: score)])
        table.ada.leave()
        #expect(ada.count == 1)
    }

    @Test func leavingMidGameIsALossForMeAndAWinForThem() {
        let table = Table()
        var ada: [DuelResult] = [], efe: [DuelResult] = []
        table.ada.onFinish = { ada.append($0) }
        table.efe.onFinish = { efe.append($0) }
        table.startPlaying()
        table.efe.leave()
        #expect(efe.map(\.outcome) == [.lost])
        #expect(efe.first?.youLeft == true)
        #expect(ada.map(\.outcome) == [.won])
    }

    /// Kopukken çıkarsam rakip bunu öğrenemez ve maç onda sayılmaz.
    @Test func leavingWhileDisconnectedIsNotReported() {
        let table = Table()
        var efe: [DuelResult] = []
        table.efe.onFinish = { efe.append($0) }
        table.startPlaying()
        table.link2.setConnected(false)
        table.efe.leave()
        #expect(efe.isEmpty)
    }

    @Test func shortDisconnectIsForgiven() throws {
        let table = Table()
        table.startPlaying()
        table.link.setConnected(false)
        try playOneMove(table.ada)
        table.pass(5)
        #expect(!table.ada.isOpponentConnected)
        table.link.setConnected(true)
        #expect(table.efe.opponentScore == table.ada.session?.score)
        table.pass(121)
        #expect(result(table.ada)?.outcome == .won)
        #expect(result(table.efe)?.outcome == .lost)
    }

    /// Kimin bağlantısının koptuğu bilinemez; iki taraf da kazandığını sanmamalı.
    @Test func longDisconnectCountsForNobody() {
        let table = Table()
        table.startPlaying()
        table.link.setConnected(false)
        table.pass(11)
        #expect(table.ada.phase == .failed(.connectionLost))
        #expect(table.efe.phase == .failed(.connectionLost))
    }

    @Test func finalScoreLostInADropIsResent() {
        let table = Table()
        table.startPlaying()
        table.pass(115)
        table.link.setConnected(false)
        table.pass(6)
        #expect(table.ada.phase == .finishing)
        table.link.setConnected(true)
        #expect(result(table.ada) != nil)
        #expect(result(table.efe) != nil)
    }

    @Test func silentOpponentTimesOut() {
        let (link, other) = LoopbackDuelTransport.pair()
        var time: Duration = .zero
        let match = DuelMatch(transport: link, now: { time })
        time = .seconds(29)
        match.tick()
        #expect(match.phase == .connecting)
        time = .seconds(30)
        match.tick()
        #expect(match.phase == .failed(.timedOut))
        #expect(!other.isConnected)
    }

    @Test func differentVersionsDoNotPlay() {
        let (link, other) = LoopbackDuelTransport.pair()
        let match = DuelMatch(transport: link, now: { .zero })
        other.send(.hello(version: DuelRules.version + 1, round: 1, nonce: 1))
        #expect(match.phase == .failed(.versionMismatch))
    }

    @Test func rematchNeedsBothAndStartsClean() throws {
        let table = Table()
        table.startPlaying()
        try playOneMove(table.ada)
        table.pass(121)

        table.ada.rematch()
        table.pass(1)
        #expect(table.ada.phase == .connecting)
        #expect(table.efe.opponentWantsRematch)

        table.efe.rematch()
        table.startPlaying()
        #expect(table.ada.phase == .playing)
        #expect(table.efe.phase == .playing)
        #expect(table.ada.session?.score == 0)
        #expect(table.efe.opponentScore == 0)
        #expect(table.ada.session?.tray == table.efe.session?.tray)
        table.pass(121)
        #expect(result(table.ada)?.outcome == .draw)
    }

    @Test func badMessagesAreDropped() throws {
        #expect(DuelMessage(data: Data("bozuk".utf8)) == nil)
        #expect(DuelMessage(data: Data(repeating: 32, count: 2000)) == nil)
        #expect(DuelMessage(data: try DuelMessage.final(round: 1, score: -5).encoded()) == nil)
        let hello = DuelMessage.hello(version: 1, round: 1, nonce: .max)
        #expect(DuelMessage(data: try hello.encoded()) == hello)
    }

    @Test func messagesFromAnotherRoundAreIgnored() {
        let table = Table()
        table.startPlaying()
        table.link2.send(.progress(round: 7, score: 900, board: 1))
        table.link2.send(.final(round: 0, score: 900))
        #expect(table.ada.opponentScore == 0)
        table.pass(121)
        #expect(result(table.ada)?.opponentScore == 0)
    }
}

struct DuelViewTests {
    /// Tahta her turda çizilmeli; bir kez rövanşta boş kalıyordu.
    @Test func boardIsDrawnInEveryRound() async throws {
        var time: Duration = .zero
        let (link, other) = LoopbackDuelTransport.pair()
        let match = DuelMatch(transport: link, now: { time })
        let opponent = DuelMatch(transport: other, now: { time })
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: DuelView(match: match, onReturnToHome: {}))
        window.isHidden = false
        defer { window.isHidden = true }

        for round in 1...2 {
            #expect(await eventually { opponent.tick(); return match.round == round && self.drawnSession(in: window) != nil })
            time += DuelRules.duration + .seconds(DuelRules.countdown + 1)
            #expect(await eventually { opponent.tick(); return match.isOver && opponent.isOver })
            match.rematch()
            opponent.rematch()
            #expect(await eventually { opponent.tick(); return match.phase == .countdown(DuelRules.countdown) })
            #expect(await eventually { self.drawnSession(in: window) == match.session.map(ObjectIdentifier.init) })
        }
    }

    /// Ekrandaki dolu sahnenin oturumu.
    private func drawnSession(in view: UIView) -> ObjectIdentifier? {
        if let scene = (view as? SKView)?.scene as? GameScene, !scene.children.isEmpty { return ObjectIdentifier(scene.session) }
        return view.subviews.lazy.compactMap { self.drawnSession(in: $0) }.first
    }

    private func eventually(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<60 {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return condition()
    }
}

struct DuelRoutingTests {
    private let router: AppRouter

    init() {
        let defaults = UserDefaults.isolated()
        router = AppRouter(services: AppServices(
            saves: GameSaveStore(defaults: defaults), highScores: HighScoreStore(defaults: defaults, cloud: nil),
            duelHistory: DuelHistoryStore(defaults: defaults)
        ))
    }

    private var match: DuelMatch? {
        if case .duel(let match) = router.screen { match } else { nil }
    }

    /// Davet uygulama kapalıyken kabul edilirse eşleşme yükleme ekranında gelebilir.
    @Test func loadingDoesNotReplaceTheDuel() {
        router.services.matchmaking.onMatch?(LoopbackDuelTransport.pair().0)
        router.finishLoading()
        #expect(match != nil)
    }

    @Test func finishedDuelGoesToTheHistory() throws {
        router.showDuel(LoopbackDuelTransport.pair("Ada", "Efe").0)
        let match = try #require(match)
        match.onFinish(DuelResult(myScore: 9, opponentScore: 5))
        #expect(router.services.duelHistory.records.first?.opponentName == match.opponentName)
        #expect(router.services.duelHistory.count(.won) == 1)
    }

    @Test func runningDuelIsNotInterrupted() {
        router.finishLoading()
        #expect(router.services.matchmaking.canAcceptInvite())
        let (link, other) = LoopbackDuelTransport.pair()
        router.showDuel(link)
        #expect(!router.services.matchmaking.canAcceptInvite())
        router.openChallenge()
        #expect(match != nil)

        router.showHome()
        #expect(!other.isConnected)
        #expect(router.services.matchmaking.canAcceptInvite())
    }
}

struct StuckRuleTests {
    /// Hep aynı üç parçayı verir.
    private struct FixedPieces: PieceSource {
        let set: [BlockShapeType]
        mutating func reset() {}
        mutating func nextSet(for board: GameBoard, streak: Int) -> [BlockShapeType] { set }
    }

    @Test func duelClearsTheBoardAndTakesThePenalty() throws {
        let session = GameSession(
            saves: nil, highScores: nil,
            pieces: FixedPieces(set: [.square4x4, .square4x4, .square3x3]),
            stuckRule: .clearBoard(penalty: 100)
        )
        // 4x4'ler ortaya konunca 3x3 sığmaz.
        _ = try #require(session.place(slot: 0, at: GridPoint(2, 2)))
        #expect(session.score == 0)
        #expect(session.board == GameBoard())
        #expect(!session.isGameOver)
        #expect(session.tray == [nil, .square4x4, .square3x3])
    }
}
