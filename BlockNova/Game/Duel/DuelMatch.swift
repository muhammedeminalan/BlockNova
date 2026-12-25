// Bir düellonun akışı: el sıkışma → 3-2-1 → oyun → sonuç. Ekranı ve GameKit'i bilmez.
//
// Ev sahibi yoktur; iki telefon da aynı kodu çalıştırır ve aynı sonuca varır.
// Zaman `tick()` ile ilerler; testler saati kendileri kurar.

import Foundation
import Observation

struct DuelResult: Equatable {
    enum Outcome { case won, lost, draw }

    let myScore: Int
    let opponentScore: Int
    var opponentLeft = false
    var youLeft = false

    var outcome: Outcome {
        if youLeft { return .lost }
        if opponentLeft || myScore > opponentScore { return .won }
        return myScore == opponentScore ? .draw : .lost
    }
}

@Observable
final class DuelMatch {
    enum Failure { case timedOut, versionMismatch, connectionLost, opponentLeft }

    enum Phase: Equatable {
        case connecting
        case countdown(Int)
        case playing
        /// Süre bitti, rakibin son skoru bekleniyor.
        case finishing
        case finished(DuelResult)
        case failed(Failure)
    }

    private(set) var phase = Phase.connecting
    private(set) var round = 1
    /// El sıkışma bitince kurulur; her turda yenidir.
    private(set) var session: GameSession?
    private(set) var secondsLeft = Int(DuelRules.duration.components.seconds)
    private(set) var opponentScore = 0
    private(set) var opponentBoard: UInt64 = 0
    private(set) var isOpponentConnected: Bool
    private(set) var opponentWantsRematch = false
    private(set) var canRematch = true

    let opponentName: String
    /// Her turun sonucu bir kez bildirilir. Oyunun ortasında çıkmak da yenilgidir.
    @ObservationIgnored var onFinish: (DuelResult) -> Void = { _ in }

    @ObservationIgnored private let transport: any DuelTransport
    @ObservationIgnored private let now: () -> Duration
    @ObservationIgnored private let makeNonce: () -> UInt64

    @ObservationIgnored private var myNonce: UInt64
    @ObservationIgnored private var opponentNonce: UInt64?
    /// Rakip bizim nonce'umuzu aldı. Onun selamından önce de öğrenilebilir.
    @ObservationIgnored private var isOpponentReady = false
    /// Rakip yeni tura bizden önce geçerse selamı burada bekler.
    @ObservationIgnored private var nextRoundNonce: UInt64?
    @ObservationIgnored private var opponentFinal: Int?
    @ObservationIgnored private var connectDeadline: Duration
    @ObservationIgnored private var lastHello: Duration?
    @ObservationIgnored private var countdownStart: Duration = .zero
    @ObservationIgnored private var finalDeadline: Duration = .zero
    @ObservationIgnored private var disconnectedAt: Duration?

    private static let helloInterval: Duration = .seconds(1)

    init(
        transport: any DuelTransport,
        now: (() -> Duration)? = nil,
        makeNonce: @escaping () -> UInt64 = { .random(in: .min ... .max) }
    ) {
        // ContinuousClock uygulama arka plandayken de işler; süre durdurulamaz.
        let start = ContinuousClock.now
        let now = now ?? { ContinuousClock.now - start }
        self.transport = transport
        self.now = now
        self.makeNonce = makeNonce
        opponentName = transport.opponentName
        isOpponentConnected = transport.isConnected
        myNonce = makeNonce()
        connectDeadline = now() + DuelRules.connectTimeout
        transport.onEvent = { [weak self] in self?.handle($0) }
    }

    var isOver: Bool {
        switch phase {
        case .finished, .failed: true
        default: false
        }
    }

    // MARK: - Oyuncunun yaptıkları

    /// Ekran açık olduğu sürece çalışır.
    func run() async {
        while !Task.isCancelled {
            tick()
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    func moveMade() {
        guard phase == .playing else { return }
        sendProgress()
    }

    func rematch() {
        guard case .finished = phase, canRematch else { return }
        round += 1
        myNonce = makeNonce()
        opponentNonce = nil
        isOpponentReady = false
        opponentFinal = nil
        opponentWantsRematch = false
        lastHello = nil
        connectDeadline = now() + DuelRules.connectTimeout
        phase = .connecting
        sendHello()
        if let nonce = nextRoundNonce {
            nextRoundNonce = nil
            accept(nonce)
        }
    }

    func leave() {
        // Rakip kopuksa çıktığımızı öğrenemez ve maç onda sayılmaz.
        if phase == .playing, isOpponentConnected {
            onFinish(DuelResult(myScore: session?.score ?? 0, opponentScore: opponentScore, youLeft: true))
        }
        transport.send(.leave)
        transport.onEvent = nil
        transport.close()
        session?.isPaused = true
    }

    // MARK: - Zaman

    func tick() {
        let time = now()
        if let disconnectedAt, !isOver, time - disconnectedAt >= DuelRules.reconnectGrace {
            return fail(.connectionLost)
        }

        switch phase {
        case .connecting:
            if time >= connectDeadline { return fail(.timedOut) }
            if lastHello.map({ time - $0 >= Self.helloInterval }) ?? true { sendHello() }
        case .countdown, .playing:
            advanceGame(elapsed: time - countdownStart)
        case .finishing:
            if time >= finalDeadline { fail(.connectionLost) }
        case .finished, .failed:
            break
        }
    }

    private func advanceGame(elapsed: Duration) {
        let playTime = elapsed - .seconds(DuelRules.countdown)
        if playTime < .zero {
            set(.countdown(Self.wholeSeconds(.zero - playTime)))
            return
        }
        if phase != .playing {
            session?.isPaused = false
            phase = .playing
        }
        let left = max(0, Self.wholeSeconds(DuelRules.duration - playTime))
        if left != secondsLeft { secondsLeft = left }
        if playTime >= DuelRules.duration { endGame() }
    }

    private static func wholeSeconds(_ duration: Duration) -> Int {
        Int((duration / .seconds(1)).rounded(.up))
    }

    private func endGame() {
        session?.isPaused = true
        phase = .finishing
        finalDeadline = now() + DuelRules.reconnectGrace
        sendFinal()
        finishIfPossible()
    }

    // MARK: - Rakipten gelenler

    private func handle(_ event: DuelTransportEvent) {
        switch event {
        case .connected:
            isOpponentConnected = true
            disconnectedAt = nil
            resendState()
        case .disconnected:
            isOpponentConnected = false
            if isOver { canRematch = false } else { disconnectedAt = now() }
        case .message(let message):
            handle(message)
        }
    }

    private func handle(_ message: DuelMessage) {
        switch message {
        case .hello(let version, let helloRound, let nonce):
            guard version == DuelRules.version else { return fail(.versionMismatch) }
            if helloRound == round {
                accept(nonce)
            } else if helloRound == round + 1, case .finished = phase {
                nextRoundNonce = nonce
                opponentWantsRematch = true
            }
        case .ready(let readyRound):
            guard readyRound == round else { return }
            isOpponentReady = true
            startIfPossible()
        case .progress(let progressRound, let score, let board):
            guard progressRound == round else { return }
            opponentScore = score
            opponentBoard = board
        case .final(let finalRound, let score):
            guard finalRound == round, !isOver else { return }
            opponentFinal = score
            opponentScore = score
            finishIfPossible()
        case .leave:
            opponentDidLeave()
        }
    }

    private func accept(_ nonce: UInt64) {
        // Tur başladıktan sonra gelen selam: rakip `ready`mizi almamış. Tohum değişmez.
        if opponentNonce == nil, phase == .connecting { opponentNonce = nonce }
        transport.send(.ready(round: round))
        startIfPossible()
    }

    private func startIfPossible() {
        guard phase == .connecting, isOpponentReady, let opponentNonce else { return }
        let session = GameSession(
            saves: nil,
            highScores: nil,
            pieces: SharedPieceSequence(seed: myNonce ^ opponentNonce),
            stuckRule: .clearBoard(penalty: DuelRules.stuckPenalty)
        )
        session.isPaused = true
        self.session = session
        opponentScore = 0
        opponentBoard = 0
        secondsLeft = Int(DuelRules.duration.components.seconds)
        countdownStart = now()
        phase = .countdown(DuelRules.countdown)
    }

    private func finishIfPossible() {
        guard phase == .finishing, let opponentFinal else { return }
        finish(DuelResult(myScore: session?.score ?? 0, opponentScore: opponentFinal))
        if !isOpponentConnected { canRematch = false }
    }

    private func finish(_ result: DuelResult) {
        phase = .finished(result)
        onFinish(result)
    }

    private func opponentDidLeave() {
        canRematch = false
        opponentWantsRematch = false
        switch phase {
        case .connecting, .countdown:
            fail(.opponentLeft)
        case .playing, .finishing:
            session?.isPaused = true
            finish(DuelResult(myScore: session?.score ?? 0, opponentScore: opponentScore, opponentLeft: true))
        case .finished, .failed:
            break
        }
    }

    // MARK: - Gönderme

    private func sendHello() {
        lastHello = now()
        transport.send(.hello(version: DuelRules.version, round: round, nonce: myNonce))
    }

    private func sendProgress() {
        guard let session else { return }
        transport.send(.progress(round: round, score: session.score, board: BoardMask(session.board).bits))
    }

    private func sendFinal() {
        transport.send(.final(round: round, score: session?.score ?? 0))
    }

    /// Kopukken gönderilenler kaybolmuş olabilir.
    private func resendState() {
        switch phase {
        case .connecting:
            sendHello()
            if opponentNonce != nil { transport.send(.ready(round: round)) }
        case .playing: sendProgress()
        case .finishing, .finished: sendFinal()
        case .countdown, .failed: break
        }
    }

    private func fail(_ failure: Failure) {
        guard !isOver else { return }
        // Sürüm uyuşmazlığını rakip de öğrensin.
        if failure == .versionMismatch { sendHello() }
        session?.isPaused = true
        canRematch = false
        phase = .failed(failure)
        transport.onEvent = nil
        transport.close()
    }

    private func set(_ newPhase: Phase) {
        if newPhase != phase { phase = newPhase }
    }
}
