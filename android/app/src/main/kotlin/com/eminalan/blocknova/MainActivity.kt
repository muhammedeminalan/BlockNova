package com.eminalan.blocknova

import android.graphics.Color
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.game.GameSaveStore
import com.eminalan.blocknova.game.HighScoreStore
import com.eminalan.blocknova.game.duel.DuelHistoryStore
import com.eminalan.blocknova.services.DuelSocket
import com.eminalan.blocknova.services.Feedback
import com.eminalan.blocknova.services.Haptic
import com.eminalan.blocknova.services.PreferencesStore
import com.eminalan.blocknova.services.SettingsManager
import com.eminalan.blocknova.services.SoundPlayer
import com.eminalan.blocknova.ui.duel.DuelFlow
import com.eminalan.blocknova.ui.duel.DuelScreenModel
import com.eminalan.blocknova.ui.game.GameScreen
import com.eminalan.blocknova.ui.game.GameScreenModel
import com.eminalan.blocknova.ui.home.HomeScreen
import com.eminalan.blocknova.ui.settings.SettingsScreen
import com.eminalan.blocknova.ui.theme.LocalTheme
import com.eminalan.blocknova.ui.theme.Theme

class MainActivity : ComponentActivity() {
    private lateinit var settings: SettingsManager
    private lateinit var saves: GameSaveStore
    private lateinit var highScores: HighScoreStore
    private lateinit var duelHistory: DuelHistoryStore
    private lateinit var sounds: SoundPlayer
    private lateinit var feedback: Feedback

    /** null ise ana ekran açıktır. */
    private var game by mutableStateOf<GameScreenModel?>(null)
    private var duel by mutableStateOf<DuelScreenModel?>(null)
    private var isSettingsOpen by mutableStateOf(false)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Drawing.screenScale = resources.displayMetrics.density
        val store = PreferencesStore(this)
        settings = SettingsManager(store)
        saves = GameSaveStore(store)
        highScores = HighScoreStore(store)
        duelHistory = DuelHistoryStore(store)
        sounds = SoundPlayer(this, settings)
        feedback = Feedback(this, sounds, settings)

        sounds.use(settings.theme)
        enableEdgeToEdge(SystemBarStyle.dark(Color.TRANSPARENT), SystemBarStyle.dark(Color.TRANSPARENT))
        setContent { CompositionLocalProvider(LocalTheme provides settings.theme) { Root() } }
    }

    override fun onStart() {
        super.onStart()
        sounds.setActive(true)
        duel?.setVisible(true)
    }

    override fun onStop() {
        sounds.setActive(false)
        duel?.setVisible(false)
        super.onStop()
    }

    @Composable
    private fun Root() {
        val theme = LocalTheme.current
        val game = game
        val duel = duel
        // Düelloda daha oda ekranında gizlenir: Android'in ilk tam ekran uyarısı maçın üstünü örtmesin.
        val showsBars = isSettingsOpen || (game == null && duel == null)
        LaunchedEffect(theme, showsBars) { showSystemBars(showsBars, theme) }

        when {
            isSettingsOpen -> SettingsScreen(
                settings,
                onSelectTheme = ::select,
                onChange = {
                    sounds.updateMusic()
                    feedback.tap()
                },
                onClose = {
                    feedback.tap()
                    isSettingsOpen = false
                },
                onReturnToHome = if (game == null) null else ({ feedback.tap(Haptic.MEDIUM); showHome() }),
            )
            game != null -> GameScreen(
                game,
                onReplay = {
                    feedback.tap(Haptic.MEDIUM)
                    game.restart()
                },
                onHome = {
                    feedback.tap()
                    showHome()
                },
                onOpenSettings = ::openSettings,
            )
            duel != null -> DuelFlow(duel, onTap = { feedback.tap() }, onExit = { this.duel = null })
            else -> HomeScreen(
                highScores.best,
                onPlay = {
                    feedback.tap(Haptic.MEDIUM)
                    this.game = GameScreenModel(saves, highScores, theme, feedback)
                },
                onOpenSettings = ::openSettings,
                onDuel = { openDuel(theme) },
            )
        }
        // Oyun her hamlede kaydedilir; geri tuşu hiçbir şey kaybettirmez.
        BackHandler(enabled = game != null) { showHome() }
        BackHandler(enabled = isSettingsOpen) { isSettingsOpen = false }
    }

    private fun select(theme: Theme) {
        if (theme == settings.theme) return
        settings.theme = theme
        // Tıklama yeni temanın sesiyle duyulsun.
        sounds.use(theme)
        feedback.tap(Haptic.MEDIUM)
        game?.apply(theme)
    }

    private fun showHome() {
        isSettingsOpen = false
        game = null
    }

    private fun openDuel(theme: Theme) {
        feedback.tap()
        duel = DuelScreenModel(settings, DuelSocket(BuildConfig.DUEL_URL), theme, feedback, duelHistory)
    }

    private fun openSettings() {
        feedback.tap()
        isSettingsOpen = true
    }

    /** Oyunda gizlenir ki alttan sürüklemeye başlayınca uygulama kapanmasın. */
    private fun showSystemBars(visible: Boolean, theme: Theme) {
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        // Açık renkli temada saat ve pil simgeleri koyu olmalı.
        controller.isAppearanceLightStatusBars = theme.isLight
        controller.isAppearanceLightNavigationBars = theme.isLight
        controller.systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        if (visible) controller.show(WindowInsetsCompat.Type.systemBars()) else controller.hide(WindowInsetsCompat.Type.systemBars())
    }
}
