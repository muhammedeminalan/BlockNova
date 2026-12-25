// Bir düellonun telefondaki akışı: oda → 3-2-1 → oyun → sonuç. Ekranı ve WebSocket'i bilmez.
//
// Oyuncu hamlesini hemen görür, sunucu sonradan onaylar. Kazananı yalnızca sunucu söyler.
// Zaman `tick()` ile ilerler; testler saati kendileri kurar. Her şey tek iş parçacığında çalışır.

package com.eminalan.blocknova.game.duel

import com.eminalan.blocknova.game.BlockShapeType
import com.eminalan.blocknova.game.GameSession
import com.eminalan.blocknova.game.GridPoint
import com.eminalan.blocknova.game.ListPieces
import com.eminalan.blocknova.game.StuckRule

/** Sunucuya açılmış bir bağlantı. */
interface DuelConnection {
    fun send(text: String)

    /** Gönderilmiş mesajlar gittikten sonra kapatır. */
    fun close()
}

/** Bağlantı açar. Geri çağrılar DuelMatch ile aynı iş parçacığında gelmelidir. */
fun interface DuelConnector {
    fun open(onOpen: () -> Unit, onMessage: (String) -> Unit, onClosed: () -> Unit): DuelConnection
}

data class DuelResult(val outcome: Outcome, val myScore: Int, val opponentScore: Int, val reason: String) {
    enum class Outcome { WON, LOST, DRAW, VOID }

    companion object {
        /** Sunucudan gelmez: oyuncu maçın ortasında kendisi çıktı. */
        const val YOU_LEFT = "you_left"
    }
}

class DuelMatch(
    private val myName: String,
    /** null ise oda kurulur, doluysa o odaya girilir. */
    joinCode: String?,
    private val connector: DuelConnector,
    /** Milisaniye. Telefon uyurken de ilerlemeli, saat ayarından etkilenmemelidir. */
    private val now: () -> Long,
) {
    sealed interface Phase {
        data object Connecting : Phase

        /** Oda kuruldu, arkadaş bekleniyor. */
        data object Waiting : Phase
        data class Countdown(val seconds: Int) : Phase
        data object Playing : Phase

        /** Süre bitti, sunucunun kararı bekleniyor. */
        data object Finishing : Phase
        data class Finished(val result: DuelResult) : Phase

        /** `reason`: sunucunun nedeni ya da UNREACHABLE. */
        data class Failed(val reason: String) : Phase
    }

    var phase: Phase = Phase.Connecting
        private set
    var code = joinCode.orEmpty()
        private set
    var round = 0
        private set

    /** Her turda yenidir. */
    var session: GameSession? = null
        private set
    var secondsLeft = 0
        private set
    var opponentName = ""
        private set
    var opponentScore = 0
        private set
    var opponentBoard = 0L
        private set
    var isOpponentConnected = false
        private set
    var opponentWantsRematch = false
        private set
    var canRematch = true
        private set
    var isConnected = false
        private set

    /** Ekranda görünen bir şey değişince çağrılır. */
    var onChange: () -> Unit = {}

    /** Her turun sonucu bir kez bildirilir. Oyunun ortasında çıkmak da yenilgidir. */
    var onFinish: (DuelResult) -> Unit = {}

    private val hello = if (joinCode == null) "create" else "join"
    private var connection: DuelConnection? = null
    private var token: String? = null
    private var failedAttempts = 0
    private var retryAt: Long? = null
    private var hasGreeted = false
    private var giveUpAt = 0L

    /** Ekranda değilken gelen "orada mısın?" sorusu; oyuncu dönünce cevaplanır. */
    private var hasUnansweredCheck = false
    private var isVisible = true
    private var wantsRematch = false

    private var playAt = 0L
    private var endAt = 0L
    private var lastSeq = 0

    /** Sunucunun henüz "aldım" demediği hamleler; kopunca yeniden gönderilir. */
    private val unacked = ArrayDeque<ClientMessage>()

    /** Yeniden bağlandık, sunucunun hangi hamlede kaldığını bekliyoruz. */
    private var isResuming = false

    fun start() {
        giveUpAt = now() + WAKE_LIMIT
        connect()
    }

    // Bağlantı

    private fun connect() {
        retryAt = null
        // Kapanmış bir bağlantının geç gelen olayları yenisini etkilemesin.
        var mine: DuelConnection? = null
        var isStale = false
        val isCurrent = { !isStale && (mine == null || connection === mine) }
        val opened = connector.open(
            onOpen = { if (isCurrent()) greet() },
            onMessage = { text -> if (isCurrent()) ServerMessage.decode(text)?.let(::receive) },
            onClosed = {
                if (isCurrent()) {
                    isStale = true
                    disconnected()
                }
            },
        )
        mine = opened
        if (!isStale) connection = opened
    }

    private fun greet() {
        isConnected = true
        hasGreeted = true
        isResuming = token != null && round > 0
        val token = token
        send(
            if (token != null) {
                ClientMessage("resume", PROTOCOL, RULES, code = code, token = token)
            } else {
                ClientMessage(hello, PROTOCOL, RULES, name = myName, code = code.ifEmpty { null })
            },
        )
        onChange()
    }

    private fun disconnected() {
        connection = null
        isConnected = false
        hasUnansweredCheck = false
        failedAttempts += 1
        when {
            phase is Phase.Failed -> Unit
            // Selam gittiyse oda kurulmuş olabilir; yeniden denemek ikinci bir oda açar.
            !hasGreeted && now() < giveUpAt -> retryAt = now() + RETRY_DELAY
            token == null || failedAttempts > MAX_ATTEMPTS -> giveUp(UNREACHABLE)
            else -> retryAt = now() + RETRY_DELAY
        }
        onChange()
    }

    /** Odaya artık dönülemez. Sonuç ekrandaysa kalır, yalnızca tekrar oynanamaz. */
    private fun giveUp(reason: String) {
        token = null
        retryAt = null
        session?.isPaused = true
        if (phase is Phase.Finished) canRematch = false else phase = Phase.Failed(reason)
    }

    private fun send(message: ClientMessage) {
        connection?.send(message.encode())
    }

    // Sunucudan gelenler

    private fun receive(message: ServerMessage) {
        when (message.type) {
            "room" -> {
                code = message.code
                token = message.token
                failedAttempts = 0
                if (phase == Phase.Connecting) phase = Phase.Waiting
            }
            "opponent" -> {
                opponentName = message.name
                isOpponentConnected = message.connected
                if (message.left) {
                    opponentWantsRematch = false
                    canRematch = false
                }
            }
            "check" -> if (isVisible) send(ClientMessage("ready")) else hasUnansweredCheck = true
            "start" -> startRound(message)
            "ack" -> acknowledged(message.seq)
            "progress" -> {
                opponentScore = message.score
                opponentBoard = message.board.toULongOrNull(16)?.toLong() ?: 0
            }
            "result" -> finish(message)
            "rematch" -> opponentWantsRematch = true
            "error", "closed" -> {
                giveUp(message.reason)
                connection?.close()
            }
        }
        onChange()
    }

    private fun startRound(message: ServerMessage) {
        // Geri dönünce aynı tur yeniden anlatılır; biz zaten oynuyoruz.
        if (message.round == round) return
        val sets = try {
            message.pieces.map { set -> set.map(BlockShapeType::valueOf) }
        } catch (_: IllegalArgumentException) {
            leave()
            phase = Phase.Failed(UPGRADE_REQUIRED)
            return
        }
        round = message.round
        session = GameSession(pieces = ListPieces(sets), stuckRule = StuckRule.ClearBoard(STUCK_PENALTY)).apply { isPaused = true }
        lastSeq = 0
        unacked.clear()
        opponentScore = 0
        opponentBoard = 0
        opponentWantsRematch = false
        wantsRematch = false
        isOpponentConnected = true
        playAt = now() + message.countdownMs
        endAt = playAt + message.durationMs
        phase = Phase.Countdown(0)
        advanceClock()
    }

    private fun acknowledged(seq: Int) {
        while (unacked.isNotEmpty() && (unacked.first().seq ?: 0) <= seq) unacked.removeFirst()
        if (!isResuming) return
        isResuming = false
        unacked.forEach(::send)
        if (phase == Phase.Finishing) sendDone()
    }

    private fun finish(message: ServerMessage) {
        session?.isPaused = true
        unacked.clear()
        isResuming = false
        val outcome = when (message.outcome) {
            "won" -> DuelResult.Outcome.WON
            "lost" -> DuelResult.Outcome.LOST
            "draw" -> DuelResult.Outcome.DRAW
            else -> DuelResult.Outcome.VOID
        }
        val result = DuelResult(outcome, message.score, message.opponentScore, message.reason)
        val isRepeated = phase is Phase.Finished
        phase = Phase.Finished(result)
        if (!isRepeated) onFinish(result)
        // Sonuç yeniden geldiyse kopup dönmüşüzdür; kopukken basılan "Tekrar oyna" yolda kalmış olabilir.
        if (wantsRematch) send(ClientMessage("rematch"))
    }

    // Oyuncunun yaptıkları

    /** Oturumda yapılmış hamleyi sunucuya bildirir. */
    fun moveMade(slot: Int, origin: GridPoint) {
        val session = session ?: return
        lastSeq += 1
        val move = ClientMessage(
            "move", round = round, seq = lastSeq, slot = slot, row = origin.row, col = origin.col,
            score = session.score, board = session.board.toHex(),
        )
        unacked.addLast(move)
        // Yeniden bağlanırken sıra bozulmasın: hepsi sunucunun cevabından sonra gider.
        if (isConnected && !isResuming) send(move)
        onChange()
    }

    fun rematch() {
        wantsRematch = true
        send(ClientMessage("rematch"))
    }

    fun leave() {
        if (phase == Phase.Playing) {
            onFinish(DuelResult(DuelResult.Outcome.LOST, session?.score ?: 0, opponentScore, DuelResult.YOU_LEFT))
        }
        send(ClientMessage("leave"))
        token = null
        retryAt = null
        connection?.close()
        connection = null
        isConnected = false
        session?.isPaused = true
    }

    /** Uygulama ekrandan gidince ya da ekrana dönünce çağrılır. */
    fun setVisible(visible: Boolean) {
        isVisible = visible
        if (!visible) return
        // Arka planda telefon ağı kesmiş olabilir; eski denemeler sayılmaz.
        failedAttempts = 0
        if (hasUnansweredCheck) {
            hasUnansweredCheck = false
            send(ClientMessage("ready"))
        }
        tick()
    }

    // Zaman

    /** Saniyede birkaç kez çağrılır. */
    fun tick() {
        retryAt?.let { if (now() >= it) connect() }
        val before = phase to secondsLeft
        advanceClock()
        if (before != phase to secondsLeft) onChange()
    }

    private fun advanceClock() {
        if (phase !is Phase.Countdown && phase != Phase.Playing) return
        val time = now()
        secondsLeft = secondsUntil(endAt, maxOf(time, playAt))
        when {
            time < playAt -> phase = Phase.Countdown(secondsUntil(playAt, time))
            time < endAt -> {
                phase = Phase.Playing
                session?.isPaused = false
            }
            else -> {
                phase = Phase.Finishing
                session?.isPaused = true
                if (isConnected && !isResuming) sendDone()
            }
        }
    }

    private fun sendDone() = send(ClientMessage("done", round = round, seq = lastSeq))

    private fun secondsUntil(target: Long, from: Long): Int = ((target - from + 999) / 1000).toInt()

    companion object {
        const val PROTOCOL = 1

        /** Kurallar değişirse iOS ve sunucuyla birlikte artar. */
        const val RULES = 1

        /** Hiçbir parça sığmayınca tahta boşalır ve bu kadar puan düşer. */
        const val STUCK_PENALTY = 250

        const val UNREACHABLE = "unreachable"
        private const val UPGRADE_REQUIRED = "upgrade_required"

        private const val RETRY_DELAY = 1000L

        /** Boşta kalan ücretsiz sunucu uyur ve yaklaşık bir dakikada uyanır. */
        private const val WAKE_LIMIT = 90_000L

        /** Saniyede bir deneme. Sunucu kopanı 10 saniye bekler, sonucu da 60 saniye saklar; ondan sonra dönecek oda kalmaz. */
        private const val MAX_ATTEMPTS = 75
    }
}

/** Oda kodunun biçimi. Karışan I, L, O, 0 ve 1 kullanılmaz. */
object RoomCode {
    const val LENGTH = 6
    private const val ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"

    /** Yazılan ya da yapıştırılan metinden geçerli karakterleri alır. */
    fun clean(text: String): String = text.uppercase().filter { it in ALPHABET }.take(LENGTH)
}
