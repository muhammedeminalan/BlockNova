// Düello ekranlarının durumu: maçı, sahneyi ve Compose'u birbirine bağlar.

package com.eminalan.blocknova.ui.duel

import android.os.SystemClock
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.eminalan.blocknova.game.GameSession
import com.eminalan.blocknova.game.duel.DuelConnector
import com.eminalan.blocknova.game.duel.DuelHistoryStore
import com.eminalan.blocknova.game.duel.DuelMatch
import com.eminalan.blocknova.game.duel.DuelResult
import com.eminalan.blocknova.services.Feedback
import com.eminalan.blocknova.services.Haptic
import com.eminalan.blocknova.services.SettingsManager
import com.eminalan.blocknova.services.SoundEffect
import com.eminalan.blocknova.ui.game.GameScene
import com.eminalan.blocknova.ui.theme.Theme

/** Ekranın gördüğü anlık durum. DuelMatch Compose'u bilmediği için her değişiklikte kopyalanır. */
data class DuelState(
    val phase: DuelMatch.Phase,
    val isJoining: Boolean,
    val code: String,
    val score: Int,
    val multiplier: Int,
    val secondsLeft: Int,
    val opponentName: String,
    val opponentScore: Int,
    val opponentBoard: Long,
    val isOpponentConnected: Boolean,
    val isConnected: Boolean,
    val opponentWantsRematch: Boolean,
    val canRematch: Boolean,
)

class DuelScreenModel(
    private val settings: SettingsManager,
    private val connector: DuelConnector,
    private val theme: Theme,
    private val feedback: Feedback,
    val history: DuelHistoryStore,
) {
    private var match: DuelMatch? = null
    private var isJoining = false
    private var shownSession: GameSession? = null

    /** null ise oda kurma ve koda katılma ekranı açıktır. */
    var state by mutableStateOf<DuelState?>(null)
        private set

    /** Her turda yenidir. */
    var scene by mutableStateOf<GameScene?>(null)
        private set

    /** Odaya girilemediyse sunucunun nedeni. */
    var lobbyError by mutableStateOf<String?>(null)

    /** Koda katıl kutusundaki yazı. Hatadan sonra silinmez; oyuncu yanlış harfi düzeltir. */
    var typedCode by mutableStateOf("")

    var playerName: String
        get() = settings.playerName
        set(value) {
            settings.playerName = value
        }

    fun createRoom() = begin(code = null)

    fun joinRoom(code: String) = begin(code)

    private fun begin(code: String?) {
        lobbyError = null
        isJoining = code != null
        // elapsedRealtime telefon uyurken de işler; süre durdurulamaz.
        val match = DuelMatch(playerName.trim(), code, connector, SystemClock::elapsedRealtime)
        this.match = match
        match.onFinish = { history.add(it, match.opponentName, System.currentTimeMillis()) }
        match.onChange = { if (this.match === match) update(match) }
        update(match)
        match.start()
    }

    private fun update(match: DuelMatch) {
        val phase = match.phase
        if (phase is DuelMatch.Phase.Failed && match.round == 0) {
            // Oyun hiç başlamadı: oyuncu aynı ekranda kodu düzeltip yeniden deneyebilsin.
            lobbyError = phase.reason
            feedback.play(SoundEffect.INVALID)
            close()
            return
        }
        val session = match.session
        if (session !== shownSession) {
            shownSession = session
            scene = session?.let { GameScene(it, theme, feedback).apply { onMove = match::moveMade } }
        }
        val before = state?.phase
        state = DuelState(
            phase = phase,
            isJoining = isJoining,
            code = match.code,
            score = session?.score ?: 0,
            multiplier = session?.multiplier ?: 1,
            secondsLeft = match.secondsLeft,
            opponentName = match.opponentName,
            opponentScore = match.opponentScore,
            opponentBoard = match.opponentBoard,
            isOpponentConnected = match.isOpponentConnected,
            isConnected = match.isConnected,
            opponentWantsRematch = match.opponentWantsRematch,
            canRematch = match.canRematch,
        )
        if (phase != before) react(phase)
    }

    private fun react(phase: DuelMatch.Phase) {
        when (phase) {
            is DuelMatch.Phase.Countdown -> feedback.tap()
            DuelMatch.Phase.Playing -> feedback.play(Haptic.HEAVY)
            is DuelMatch.Phase.Finished ->
                feedback.play(if (phase.result.outcome == DuelResult.Outcome.LOST) SoundEffect.GAME_OVER else SoundEffect.RECORD)
            is DuelMatch.Phase.Failed -> feedback.play(SoundEffect.INVALID)
            else -> Unit
        }
    }

    fun tick() {
        match?.tick()
    }

    fun setVisible(visible: Boolean) {
        match?.setVisible(visible)
    }

    fun rematch() {
        match?.rematch()
    }

    /** Odadan çıkar; oyun sürüyorsa rakip kazanır. */
    fun leave() {
        match?.leave()
        close()
    }

    private fun close() {
        match = null
        shownSession = null
        scene = null
        state = null
    }
}
