// Oyun ekranının durumu: oturumu, sahneyi ve Compose katmanlarını birbirine bağlar.

package com.eminalan.blocknova.ui.game

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.eminalan.blocknova.game.GameSaveStore
import com.eminalan.blocknova.game.GameSession
import com.eminalan.blocknova.game.HighScoreStore
import com.eminalan.blocknova.services.Feedback
import com.eminalan.blocknova.ui.theme.Theme

/** Skor göstergesinin gördüğü anlık durum. */
data class HudState(val score: Int, val highScore: Int, val multiplier: Int, val streakMovesLeft: Int) {
    constructor(session: GameSession) : this(session.score, session.highScore, session.multiplier, session.streakMovesLeft)
}

data class GameOverPresentation(val score: Int, val highScore: Int, val isNewRecord: Boolean)

class GameScreenModel(saves: GameSaveStore, highScores: HighScoreStore, theme: Theme, feedback: Feedback) {
    private val session = GameSession(saves, highScores)
    val scene = GameScene(session, theme, feedback)

    var hud by mutableStateOf(HudState(session))
        private set
    var gameOver by mutableStateOf<GameOverPresentation?>(null)
        private set

    init {
        scene.onMove = { _, _ -> hud = HudState(session) }
        scene.onGameOver = { gameOver = GameOverPresentation(session.score, session.highScore, session.isNewRecord) }
    }

    fun apply(theme: Theme) = scene.apply(theme)

    fun restart() {
        gameOver = null
        scene.restart()
        hud = HudState(session)
    }
}
