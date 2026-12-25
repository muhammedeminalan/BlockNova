// Oda kodlu düellonun telefondaki akışı: oda → 3-2-1 → oyun → sonuç. Ekranı ve WebSocket'i bilmez.
// Android karşılığı: DuelMatch.kt. İki telefon da aynı sunucuya bağlanır, birbirine karşı oynayabilir.
//
// Oyuncu hamlesini hemen görür, sunucu sonradan onaylar. Kazananı yalnızca sunucu söyler.
// Zaman `tick()` ile ilerler; testler saati kendileri kurar.

import Foundation
import Observation

struct RoomResult: Equatable {
    enum Outcome: String { case won, lost, draw, void }

    /// Sunucudan gelmez: oyuncu maçın ortasında kendisi çıktı.
    static let youLeft = "you_left"

    let outcome: Outcome
    let myScore: Int
    let opponentScore: Int
    /// Sunucunun nedeni: `score`, `opponent_left`, `opponent_dropped`…
    let reason: String
}

@Observable
final class RoomMatch {
    enum Phase: Equatable {
        case connecting
        /// Oda kuruldu, arkadaş bekleniyor.
        case waiting
        case countdown(Int)
        case playing
        /// Süre bitti, sunucunun kararı bekleniyor.
        case finishing
        case finished(RoomResult)
        /// Sunucunun nedeni ya da `unreachable`.
        case failed(String)
    }

    /// Mesaj biçiminin sürümü; sunucudaki `protocol.Version` ile aynıdır.
    static let protocolVersion = 1
    static let unreachable = "unreachable"
    private static let upgradeRequired = "upgrade_required"
    private static let retryDelay: Duration = .seconds(1)
    /// Boşta kalan ücretsiz sunucu uyur ve yaklaşık bir dakikada uyanır.
    private static let wakeLimit: Duration = .seconds(90)
    /// Saniyede bir deneme. Sunucu kopanı 10 saniye bekler, sonucu da 60 saniye saklar;
    /// ondan sonra dönecek oda kalmaz.
    private static let maxAttempts = 75

    private(set) var phase = Phase.connecting
    private(set) var code: String
    private(set) var round = 0
    /// Her turda yenidir.
    private(set) var session: GameSession?
    private(set) var secondsLeft = 0
    private(set) var opponentName = ""
    private(set) var opponentScore = 0
    private(set) var opponentBoard: UInt64 = 0
    private(set) var isOpponentConnected = false
    private(set) var opponentWantsRematch = false
    private(set) var wantsRematch = false
    private(set) var canRematch = true
    private(set) var isConnected = false

    let isJoining: Bool
    /// Her turun sonucu bir kez bildirilir. Oyunun ortasında çıkmak da yenilgidir.
    @ObservationIgnored var onFinish: (RoomResult) -> Void = { _ in }

    @ObservationIgnored private let myName: String
    @ObservationIgnored private let connector: any RoomConnector
    @ObservationIgnored private let now: () -> Duration

    @ObservationIgnored private var connection: (any RoomConnection)?
    /// Kapanmış bir bağlantının geç gelen olayları yenisini etkilemesin.
    @ObservationIgnored private var connectionNumber = 0
    @ObservationIgnored private var token: String?
    @ObservationIgnored private var failedAttempts = 0
    @ObservationIgnored private var retryAt: Duration?
    @ObservationIgnored private var hasGreeted = false
    @ObservationIgnored private var giveUpAt: Duration = .zero

    /// Ekranda değilken gelen "orada mısın?" sorusu; oyuncu dönünce cevaplanır.
    @ObservationIgnored private var hasUnansweredCheck = false
    @ObservationIgnored private var isVisible = true

    @ObservationIgnored private var playAt: Duration = .zero
    @ObservationIgnored private var endAt: Duration = .zero
    @ObservationIgnored private var lastSeq = 0
    /// Sunucunun henüz "aldım" demediği hamleler; kopunca yeniden gönderilir.
    @ObservationIgnored private var unacked: [RoomClientMessage] = []
    /// Yeniden bağlandık, sunucunun hangi hamlede kaldığını bekliyoruz.
    @ObservationIgnored private var isResuming = false

    /// `joinCode` nil ise oda kurulur, doluysa o odaya girilir.
    init(name: String, joinCode: String?, connector: any RoomConnector, now: (() -> Duration)? = nil) {
        // ContinuousClock uygulama arka plandayken de işler; süre durdurulamaz.
        let start = ContinuousClock.now
        self.now = now ?? { ContinuousClock.now - start }
        myName = name
        isJoining = joinCode != nil
        code = joinCode ?? ""
        self.connector = connector
    }

    var isOver: Bool {
        switch phase {
        case .finished, .failed: true
        default: false
        }
    }

    func start() {
        giveUpAt = now() + Self.wakeLimit
        connect()
    }

    /// Ekran açık olduğu sürece çalışır.
    func run() async {
        while !Task.isCancelled {
            tick()
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    // MARK: - Bağlantı

    private func connect() {
        retryAt = nil
        connectionNumber += 1
        let number = connectionNumber
        connection = connector.open { [weak self] event in
            guard let self, number == connectionNumber else { return }
            switch event {
            case .opened: greet()
            case .message(let text): if let message = RoomServerMessage(text: text) { receive(message) }
            case .closed: disconnected()
            }
        }
    }

    private func greet() {
        isConnected = true
        hasGreeted = true
        isResuming = token != nil && round > 0
        var hello = RoomClientMessage(
            type: token != nil ? .resume : isJoining ? .join : .create,
            proto: Self.protocolVersion, rules: DuelRules.version, code: code.isEmpty ? nil : code, token: token
        )
        if token == nil { hello.name = myName }
        send(hello)
    }

    private func disconnected() {
        dropConnection()
        hasUnansweredCheck = false
        failedAttempts += 1
        if case .failed = phase { return }
        if !hasGreeted, now() < giveUpAt {
            retryAt = now() + Self.retryDelay
        } else if token == nil || failedAttempts > Self.maxAttempts {
            // Selam gittiyse oda kurulmuş olabilir; yeniden denemek ikinci bir oda açar.
            giveUp(Self.unreachable)
        } else {
            retryAt = now() + Self.retryDelay
        }
    }

    private func dropConnection() {
        connectionNumber += 1
        connection = nil
        isConnected = false
    }

    /// Odaya artık dönülemez. Sonuç ekrandaysa kalır, yalnızca tekrar oynanamaz.
    private func giveUp(_ reason: String) {
        token = nil
        retryAt = nil
        session?.isPaused = true
        if case .finished = phase { canRematch = false } else { phase = .failed(reason) }
    }

    private func send(_ message: RoomClientMessage) {
        connection?.send(message.encoded())
    }

    // MARK: - Sunucudan gelenler

    private func receive(_ message: RoomServerMessage) {
        switch message.type {
        case "room":
            code = message.code ?? code
            token = message.token
            failedAttempts = 0
            if phase == .connecting { phase = .waiting }
        case "opponent":
            opponentName = message.name ?? ""
            isOpponentConnected = message.connected ?? false
            if message.left == true {
                opponentWantsRematch = false
                canRematch = false
            }
        case "check":
            if isVisible { send(RoomClientMessage(type: .ready)) } else { hasUnansweredCheck = true }
        case "start":
            startRound(message)
        case "ack":
            acknowledged(message.seq ?? 0)
        case "progress":
            opponentScore = message.score ?? 0
            opponentBoard = message.board.flatMap { UInt64($0, radix: 16) } ?? 0
        case "result":
            finish(message)
        case "rematch":
            opponentWantsRematch = true
        case "error", "closed":
            giveUp(message.reason ?? Self.unreachable)
            connection?.close()
            dropConnection()
        default:
            break
        }
    }

    private func startRound(_ message: RoomServerMessage) {
        // Geri dönünce aynı tur yeniden anlatılır; biz zaten oynuyoruz.
        guard let newRound = message.round, newRound != round else { return }
        guard let pieces = ServerPieces(names: message.pieces ?? []) else {
            leave()
            phase = .failed(Self.upgradeRequired)
            return
        }
        round = newRound
        let session = GameSession(
            saves: nil, highScores: nil, pieces: pieces, stuckRule: .clearBoard(penalty: DuelRules.stuckPenalty)
        )
        session.isPaused = true
        self.session = session
        lastSeq = 0
        unacked = []
        opponentScore = 0
        opponentBoard = 0
        opponentWantsRematch = false
        wantsRematch = false
        isOpponentConnected = true
        playAt = now() + .milliseconds(message.countdownMs ?? 0)
        endAt = playAt + .milliseconds(message.durationMs ?? 0)
        phase = .countdown(0)
        advanceClock()
    }

    private func acknowledged(_ seq: Int) {
        unacked.removeAll { ($0.seq ?? 0) <= seq }
        guard isResuming else { return }
        isResuming = false
        unacked.forEach(send)
        if phase == .finishing { sendDone() }
    }

    private func finish(_ message: RoomServerMessage) {
        session?.isPaused = true
        unacked = []
        isResuming = false
        let result = RoomResult(
            outcome: message.outcome.flatMap(RoomResult.Outcome.init) ?? .void,
            myScore: message.score ?? 0, opponentScore: message.opponentScore ?? 0, reason: message.reason ?? ""
        )
        let isRepeated = if case .finished = phase { true } else { false }
        phase = .finished(result)
        if !isRepeated { onFinish(result) }
        // Sonuç yeniden geldiyse kopup dönmüşüzdür; kopukken basılan "Tekrar oyna" yolda kalmış olabilir.
        if wantsRematch { send(RoomClientMessage(type: .rematch)) }
    }

    // MARK: - Oyuncunun yaptıkları

    /// Oturumda yapılmış hamleyi sunucuya bildirir.
    func moveMade(slot: Int, at origin: GridPoint) {
        guard let session else { return }
        lastSeq += 1
        let move = RoomClientMessage(
            type: .move, round: round, seq: lastSeq, slot: slot, row: origin.row, col: origin.col,
            score: session.score, board: BoardMask(session.board).hex
        )
        unacked.append(move)
        // Yeniden bağlanırken sıra bozulmasın: hepsi sunucunun cevabından sonra gider.
        if isConnected, !isResuming { send(move) }
    }

    func rematch() {
        guard case .finished = phase, canRematch, !wantsRematch else { return }
        wantsRematch = true
        send(RoomClientMessage(type: .rematch))
    }

    /// Odadan çıkar; oyun sürüyorsa rakip kazanır.
    func leave() {
        if phase == .playing {
            onFinish(RoomResult(
                outcome: .lost, myScore: session?.score ?? 0, opponentScore: opponentScore, reason: RoomResult.youLeft
            ))
        }
        send(RoomClientMessage(type: .leave))
        token = nil
        retryAt = nil
        connection?.close()
        dropConnection()
        session?.isPaused = true
    }

    /// Uygulama arka plana gidince ve geri dönünce çağrılır.
    func setVisible(_ visible: Bool) {
        isVisible = visible
        guard visible else { return }
        // Arka planda telefon ağı kesmiş olabilir; eski denemeler sayılmaz.
        failedAttempts = 0
        if hasUnansweredCheck {
            hasUnansweredCheck = false
            send(RoomClientMessage(type: .ready))
        }
        tick()
    }

    // MARK: - Zaman

    /// Saniyede birkaç kez çağrılır.
    func tick() {
        if let retryAt, now() >= retryAt { connect() }
        advanceClock()
    }

    private func advanceClock() {
        switch phase {
        case .countdown, .playing: break
        default: return
        }
        let time = now()
        let left = Self.seconds(until: endAt, from: max(time, playAt))
        // Değişmeyen değeri yazmak ekranı boşuna yeniden çizdirir.
        if left != secondsLeft { secondsLeft = left }
        if time < playAt {
            let next = Phase.countdown(Self.seconds(until: playAt, from: time))
            if next != phase { phase = next }
        } else if time < endAt {
            guard phase != .playing else { return }
            phase = .playing
            session?.isPaused = false
        } else {
            phase = .finishing
            session?.isPaused = true
            if isConnected, !isResuming { sendDone() }
        }
    }

    private func sendDone() {
        send(RoomClientMessage(type: .done, round: round, seq: lastSeq))
    }

    private static func seconds(until target: Duration, from time: Duration) -> Int {
        max(0, Int(((target - time) / .seconds(1)).rounded(.up)))
    }
}
