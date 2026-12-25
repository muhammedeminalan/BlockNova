// Düello ekranı: sahne, iki oyuncunun skoru, geri sayım ve sonuç. iOS: UI/Duel

package com.eminalan.blocknova.ui.duel

import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearOutSlowInEasing
import androidx.compose.animation.core.animateIntAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.displayCutout
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.systemBarsIgnoringVisibility
import androidx.compose.foundation.layout.union
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.eminalan.blocknova.R
import com.eminalan.blocknova.engine.SceneView
import com.eminalan.blocknova.game.GameBoard
import com.eminalan.blocknova.game.duel.DuelMatch
import com.eminalan.blocknova.game.duel.DuelResult
import com.eminalan.blocknova.ui.game.GameScene
import com.eminalan.blocknova.ui.game.SceneMetrics
import com.eminalan.blocknova.ui.game.dragsPieces
import com.eminalan.blocknova.ui.theme.IconButton
import com.eminalan.blocknova.ui.theme.LocalTheme
import com.eminalan.blocknova.ui.theme.PrimaryButton
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.ThemedText
import com.eminalan.blocknova.ui.theme.cardBackground
import com.eminalan.blocknova.ui.theme.formatNumber
import kotlinx.coroutines.delay

private const val TICK_MILLIS = 50L

/** Düellonun bütün ekranları. `onExit` ana ekrana döner. */
@Composable
fun DuelFlow(model: DuelScreenModel, onTap: () -> Unit, onExit: () -> Unit) {
    LaunchedEffect(model) {
        while (true) {
            model.tick()
            delay(TICK_MILLIS)
        }
    }
    val view = LocalView.current
    DisposableEffect(view) {
        view.keepScreenOn = true
        onDispose { view.keepScreenOn = false }
    }

    var showsHistory by remember { mutableStateOf(false) }
    val state = model.state
    val scene = model.scene
    val exit = {
        onTap()
        model.leave()
        onExit()
    }
    when {
        state == null && showsHistory -> DuelHistoryScreen(model.history, onTap, onClose = { onTap(); showsHistory = false })
        state == null -> {
            BackHandler(onBack = onExit)
            DuelLobbyScreen(model, onOpenHistory = { onTap(); showsHistory = true }, onClose = { onTap(); onExit() })
        }
        scene == null -> {
            val cancel = {
                onTap()
                model.leave()
            }
            BackHandler(onBack = cancel)
            DuelWaitingScreen(state, cancel)
        }
        else -> DuelMatchScreen(state, scene, onRematch = { onTap(); model.rematch() }, onExit = exit)
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun DuelMatchScreen(state: DuelState, scene: GameScene, onRematch: () -> Unit, onExit: () -> Unit) {
    val insets = WindowInsets.systemBarsIgnoringVisibility.union(WindowInsets.displayCutout)
    val density = LocalDensity.current
    val top = insets.getTop(density) / density.density
    val bottom = insets.getBottom(density) / density.density
    var asksToLeave by remember { mutableStateOf(false) }
    val isOver = state.phase is DuelMatch.Phase.Finished || state.phase is DuelMatch.Phase.Failed
    BackHandler { if (isOver) onExit() else asksToLeave = true }

    BoxWithConstraints(Modifier.fillMaxSize()) {
        val metrics = SceneMetrics(maxWidth.value, maxHeight.value, top, bottom)
        // Her turun sahnesi yenidir.
        key(scene) {
            SideEffect { scene.updateLayout(metrics) }
            SceneView(scene, Modifier.fillMaxSize().dragsPieces(scene))
        }
        if (!isOver) DuelHud(state, onLeave = { asksToLeave = true }, Modifier.padding(top = top.dp))

        when (val phase = state.phase) {
            is DuelMatch.Phase.Countdown -> CountdownNumber(phase.seconds)
            DuelMatch.Phase.Finishing -> Card { CardTitle(stringResource(R.string.waiting_for_scores)) }
            is DuelMatch.Phase.Finished -> ResultCard(phase.result, state, onRematch, onExit)
            is DuelMatch.Phase.Failed -> Card {
                CardTitle(stringResource(R.string.connection_lost))
                CardNote(stringResource(R.string.connection_lost_detail))
                PrimaryButton(stringResource(R.string.main_menu), onExit, fontSize = 20f)
            }
            else -> Unit
        }
        if (asksToLeave && !isOver) {
            Card {
                CardTitle(stringResource(R.string.leave_title))
                CardNote(stringResource(R.string.leave_detail, state.opponentName))
                PrimaryButton(stringResource(R.string.keep_playing), { asksToLeave = false }, fontSize = 20f)
                TextButton(stringResource(R.string.leave), onExit)
            }
        }
    }
}

// Gösterge. SceneMetrics.HUD_HEIGHT'a sığmalıdır.

@Composable
private fun DuelHud(state: DuelState, onLeave: () -> Unit, modifier: Modifier) {
    val theme = LocalTheme.current
    Row(modifier.fillMaxWidth().padding(top = 4.dp).padding(horizontal = 16.dp).height(108.dp)) {
        val mine = stringResource(R.string.my_score_label, formatNumber(state.score))
        Column(Modifier.weight(1f).clearAndSetSemantics { contentDescription = mine }, verticalArrangement = Arrangement.spacedBy(2.dp)) {
            ThemedText(stringResource(R.string.you), 14f, theme.soft, weight = Theme.TextWeight.BODY)
            RollingNumber(state.score, 32f)
            val status = when {
                !state.isConnected -> stringResource(R.string.reconnecting)
                state.multiplier > 1 -> stringResource(R.string.combo, state.multiplier)
                else -> ""
            }
            ThemedText(status, 13f, theme.accent, weight = Theme.TextWeight.BODY)
        }
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp)) {
            val label = stringResource(R.string.time_label, state.secondsLeft)
            Box(
                Modifier
                    .background(Color(theme.panel), theme.panelShape)
                    .padding(horizontal = 14.dp, vertical = 6.dp)
                    .clearAndSetSemantics { contentDescription = label },
            ) {
                val isHurried = state.secondsLeft <= 10
                ThemedText(
                    "%d:%02d".format(state.secondsLeft / 60, state.secondsLeft % 60), 22f, if (isHurried) theme.accent else theme.ink,
                )
            }
            IconButton(R.drawable.ic_close, stringResource(R.string.leave_match), onLeave, diameter = 34.dp)
        }
        val opponent = stringResource(R.string.opponent_label, state.opponentName, formatNumber(state.opponentScore))
        Column(
            Modifier.weight(1f).clearAndSetSemantics { contentDescription = opponent },
            horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(2.dp),
        ) {
            ThemedText(
                if (state.isOpponentConnected) state.opponentName else stringResource(R.string.reconnecting), 14f,
                if (state.isOpponentConnected) theme.soft else theme.accent, weight = Theme.TextWeight.BODY,
            )
            RollingNumber(state.opponentScore, 20f)
            MiniBoard(state.opponentBoard, Modifier.size(54.dp).alpha(if (state.isOpponentConnected) 1f else 0.4f))
        }
    }
}

@Composable
private fun RollingNumber(value: Int, size: Float) {
    val shown by animateIntAsState(value, tween(400, easing = LinearOutSlowInEasing), label = "score")
    ThemedText(formatNumber(shown), size, LocalTheme.current.ink)
}

/** Rakibin tahtası: yalnızca dolu ve boş hücreler. */
@Composable
private fun MiniBoard(bits: Long, modifier: Modifier) {
    val theme = LocalTheme.current
    Canvas(modifier.background(Color(theme.panel), RoundedCornerShape(7.dp)).padding(3.dp)) {
        val cell = size.width / GameBoard.SIZE
        val gap = 0.6f.dp.toPx()
        for (index in 0 until GameBoard.SIZE * GameBoard.SIZE) {
            if (bits ushr index and 1L == 0L) continue
            drawRoundRect(
                Color(theme.accent),
                topLeft = Offset(index % GameBoard.SIZE * cell + gap, index / GameBoard.SIZE * cell + gap),
                size = Size(cell - gap * 2, cell - gap * 2),
                cornerRadius = CornerRadius(1.5f.dp.toPx()),
            )
        }
    }
}

// Oyunun üstündeki katmanlar

@Composable
private fun CountdownNumber(seconds: Int) {
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        key(seconds) {
            val scale = remember { Animatable(1.6f) }
            LaunchedEffect(Unit) { scale.animateTo(1f, tween(250)) }
            ThemedText("$seconds", 120f, LocalTheme.current.accent, Modifier.scale(scale.value))
        }
    }
}

@Composable
private fun ResultCard(result: DuelResult, state: DuelState, onRematch: () -> Unit, onExit: () -> Unit) {
    val theme = LocalTheme.current
    var isAsked by remember { mutableStateOf(false) }
    Card {
        val title = when (result.outcome) {
            DuelResult.Outcome.WON -> R.string.duel_won
            DuelResult.Outcome.LOST -> R.string.duel_lost
            DuelResult.Outcome.DRAW -> R.string.duel_draw
            DuelResult.Outcome.VOID -> R.string.duel_void
        }
        ThemedText(stringResource(title), 30f, theme.accent, Modifier.semantics { heading() })
        Row(Modifier.fillMaxWidth()) {
            ScoreColumn(stringResource(R.string.you), result.myScore, Modifier.weight(1f))
            ScoreColumn(state.opponentName, result.opponentScore, Modifier.weight(1f))
        }
        val isLoser = result.outcome == DuelResult.Outcome.LOST
        val note = when {
            state.opponentWantsRematch && !isAsked -> stringResource(R.string.opponent_wants_rematch, state.opponentName)
            result.reason == "opponent_left" -> stringResource(R.string.opponent_left, state.opponentName)
            result.reason == "opponent_dropped" && isLoser -> stringResource(R.string.you_dropped)
            result.reason == "opponent_dropped" -> stringResource(R.string.opponent_dropped, state.opponentName)
            result.outcome == DuelResult.Outcome.VOID -> stringResource(R.string.void_detail)
            else -> null
        }
        if (note != null) CardNote(note)
        when {
            !state.canRematch -> PrimaryButton(stringResource(R.string.main_menu), onExit, fontSize = 20f)
            isAsked -> {
                CardNote(stringResource(R.string.waiting_for_rematch, state.opponentName))
                TextButton(stringResource(R.string.main_menu), onExit)
            }
            else -> {
                PrimaryButton(stringResource(R.string.play_again), { isAsked = true; onRematch() }, fontSize = 20f)
                TextButton(stringResource(R.string.main_menu), onExit)
            }
        }
    }
}

@Composable
private fun ScoreColumn(name: String, score: Int, modifier: Modifier) {
    val theme = LocalTheme.current
    Column(modifier.semantics(mergeDescendants = true) {}, horizontalAlignment = Alignment.CenterHorizontally) {
        ThemedText(name, 15f, theme.soft, weight = Theme.TextWeight.BODY)
        ThemedText(formatNumber(score), 28f, theme.ink)
    }
}

@Composable
internal fun Card(content: @Composable ColumnScope.() -> Unit) {
    val theme = LocalTheme.current
    Box(
        Modifier
            .fillMaxSize()
            .background(Color(theme.veil))
            // Arkadaki tahtaya dokunulmasın.
            .pointerInput(Unit) { awaitEachGesture { awaitFirstDown().consume() } },
        contentAlignment = Alignment.Center,
    ) {
        Column(
            Modifier.padding(horizontal = 24.dp).widthIn(max = 330.dp).cardBackground(theme).padding(horizontal = 28.dp, vertical = 26.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(16.dp),
            content = content,
        )
    }
}

@Composable
internal fun CardTitle(text: String) {
    ThemedText(text, 21f, LocalTheme.current.ink, Modifier.semantics { heading() }, maxLines = 2)
}

@Composable
internal fun CardNote(text: String) {
    ThemedText(text, 15f, LocalTheme.current.soft, weight = Theme.TextWeight.BODY, maxLines = 4)
}

/** Zemini olmayan ikinci düğme. */
@Composable
internal fun TextButton(title: String, onClick: () -> Unit) {
    Box(
        Modifier
            .fillMaxWidth()
            .height(48.dp)
            .clickable(remember { MutableInteractionSource() }, indication = null, role = Role.Button, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        ThemedText(title, 15f, LocalTheme.current.ink, weight = Theme.TextWeight.BODY)
    }
}
