// Oyun ekranı: sahne, skor göstergesi ve oyun sonu kartı.

package com.eminalan.blocknova.ui.game

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearOutSlowInEasing
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.displayCutout
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.systemBarsIgnoringVisibility
import androidx.compose.foundation.layout.union
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.input.pointer.positionChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.eminalan.blocknova.R
import com.eminalan.blocknova.engine.SceneView
import com.eminalan.blocknova.game.GameSession
import com.eminalan.blocknova.ui.theme.BlockImage
import com.eminalan.blocknova.ui.theme.CrownIcon
import com.eminalan.blocknova.ui.theme.IconButton
import com.eminalan.blocknova.ui.theme.LocalTheme
import com.eminalan.blocknova.ui.theme.PrimaryButton
import com.eminalan.blocknova.ui.theme.RecordPill
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.ThemedText
import com.eminalan.blocknova.ui.theme.cardBackground
import com.eminalan.blocknova.ui.theme.formatNumber
import kotlin.math.roundToInt
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun GameScreen(model: GameScreenModel, onReplay: () -> Unit, onHome: () -> Unit, onOpenSettings: () -> Unit) {
    // Oyunda çubuklar gizlidir; yerleri yine de boş bırakılır ki belirip kaybolunca tahta oynamasın.
    val insets = WindowInsets.systemBarsIgnoringVisibility.union(WindowInsets.displayCutout)
    val density = LocalDensity.current
    val top = insets.getTop(density) / density.density
    val bottom = insets.getBottom(density) / density.density

    BoxWithConstraints(Modifier.fillMaxSize()) {
        val metrics = SceneMetrics(maxWidth.value, maxHeight.value, top, bottom)
        SideEffect { model.scene.updateLayout(metrics) }
        SceneView(model.scene, Modifier.fillMaxSize().dragsPieces(model.scene))

        AnimatedVisibility(model.gameOver == null, enter = fadeIn(), exit = fadeOut()) {
            GameHud(model.hud, onOpenSettings, Modifier.padding(top = top.dp))
        }
        val gameOver = model.gameOver
        AnimatedVisibility(gameOver != null, enter = fadeIn(), exit = fadeOut()) {
            // Kart kapanırken de son sonucu göstermeyi sürdürür.
            val shown = remember { gameOver }
            if (shown != null) GameOverCard(shown, onReplay, onHome)
        }
    }
}

private fun Modifier.dragsPieces(scene: GameScene) = pointerInput(scene) {
    awaitEachGesture {
        val down = awaitFirstDown()
        if (!scene.touchDown(down.position.x / density, down.position.y / density)) return@awaitEachGesture
        down.consume()
        var isReleased = false
        try {
            while (!isReleased) {
                val change = awaitPointerEvent().changes.firstOrNull { it.id == down.id } ?: break
                if (change.positionChanged()) scene.touchMove(change.position.x / density, change.position.y / density)
                change.consume()
                isReleased = !change.pressed
            }
        } finally {
            // Hareket sistem tarafından kesilirse parça tepsiye döner.
            if (isReleased) scene.touchUp() else scene.touchCancel()
        }
    }
}

@Composable
private fun GameHud(hud: HudState, onOpenSettings: () -> Unit, modifier: Modifier) {
    val theme = LocalTheme.current
    val shown = remember { Animatable(hud.score.toFloat()) }
    val pop = remember { Animatable(1f) }
    LaunchedEffect(hud.score) {
        val gain = hud.score - shown.targetValue
        if (gain <= 0) {
            shown.snapTo(hud.score.toFloat())
            return@LaunchedEffect
        }
        launch { shown.animateTo(hud.score.toFloat(), tween(500, easing = LinearOutSlowInEasing)) }
        // Büyük kazançta skor daha çok büyür.
        pop.animateTo(if (gain >= 100) 1.16f else 1.05f, tween(120))
        pop.animateTo(1f, spring(dampingRatio = 0.6f, stiffness = 200f))
    }

    Column(modifier.fillMaxWidth().padding(top = 4.dp).padding(horizontal = 16.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Row(Modifier.fillMaxWidth().height(44.dp), verticalAlignment = Alignment.CenterVertically) {
            RecordPill(hud.highScore)
            Spacer(Modifier.weight(1f))
            IconButton(R.drawable.ic_settings, stringResource(R.string.settings), onOpenSettings, Modifier.offset(x = 5.dp))
        }
        val scoreLabel = stringResource(R.string.score_label, formatNumber(hud.score))
        Box(Modifier.height(50.dp).clearAndSetSemantics { contentDescription = scoreLabel }, contentAlignment = Alignment.Center) {
            ThemedText(formatNumber(shown.value.roundToInt()), 44f, theme.ink, Modifier.scale(pop.value))
        }
        Box(Modifier.height(20.dp), contentAlignment = Alignment.Center) {
            if (hud.multiplier > 1) StreakRow(hud)
        }
    }
}

/** Kombo çarpanı ve bozulmasına kaç hamle kaldığı. */
@Composable
private fun StreakRow(hud: HudState) {
    val theme = LocalTheme.current
    val label = stringResource(R.string.combo_label, hud.multiplier, hud.streakMovesLeft)
    Row(
        Modifier.clearAndSetSemantics { contentDescription = label },
        horizontalArrangement = Arrangement.spacedBy(5.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        ThemedText(stringResource(R.string.combo, hud.multiplier), 14f, theme.accent, Modifier.padding(end = 5.dp), Theme.TextWeight.BODY)
        repeat(GameSession.STREAK_GRACE_MOVES) { index ->
            Box(Modifier.size(8.dp).alpha(if (index < hud.streakMovesLeft) 1f else 0.25f).background(Color(theme.accent), CircleShape))
        }
    }
}

@Composable
private fun GameOverCard(result: GameOverPresentation, onReplay: () -> Unit, onHome: () -> Unit) {
    val theme = LocalTheme.current
    val reveal = remember { Animatable(0f) }
    val score = remember { Animatable(0f) }
    LaunchedEffect(Unit) {
        launch { reveal.animateTo(1f, spring(dampingRatio = 0.68f, stiffness = 158f)) }
        delay(350)
        score.animateTo(result.score.toFloat(), tween(1000, easing = LinearOutSlowInEasing))
    }

    Box(
        Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.62f))
            // Arkadaki tahtaya dokunulmasın.
            .pointerInput(Unit) { awaitEachGesture { awaitFirstDown().consume() } },
        contentAlignment = Alignment.Center,
    ) {
        Column(
            Modifier
                .padding(horizontal = 24.dp)
                .scale(0.7f + 0.3f * reveal.value)
                .alpha(reveal.value.coerceIn(0f, 1f))
                .widthIn(max = 330.dp)
                .cardBackground(theme)
                .padding(start = 32.dp, end = 32.dp, top = 30.dp, bottom = 16.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            ThemedText(stringResource(R.string.game_over), 27f, theme.ink, Modifier.semantics { heading() })
            FallingBlocks()
            val label = stringResource(R.string.score_label, formatNumber(result.score))
            ThemedText(
                formatNumber(score.value.roundToInt()), 50f, theme.accent, Modifier.clearAndSetSemantics { contentDescription = label },
            )
            if (result.isNewRecord) {
                Row(
                    Modifier
                        .background(Color(theme.accent).copy(alpha = 0.16f), RoundedCornerShape(percent = 50))
                        .padding(horizontal = 16.dp, vertical = 8.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    CrownIcon(20f, theme.accent)
                    ThemedText(stringResource(R.string.new_record), 16f, theme.accent)
                }
            } else {
                ThemedText(stringResource(R.string.best, formatNumber(result.highScore)), 15f, theme.soft, weight = Theme.TextWeight.BODY)
            }
            PrimaryButton(stringResource(R.string.play_again), onReplay, Modifier.padding(top = 6.dp), fontSize = 20f)
            Box(
                Modifier
                    .fillMaxWidth()
                    .height(48.dp)
                    .clickable(remember { MutableInteractionSource() }, indication = null, role = Role.Button, onClick = onHome),
                contentAlignment = Alignment.Center,
            ) {
                ThemedText(stringResource(R.string.main_menu), 15f, theme.ink, weight = Theme.TextWeight.BODY)
            }
        }
    }
}

/** Üç blok sırayla zıplayarak belirir. */
@Composable
private fun FallingBlocks() {
    Row(Modifier.padding(top = 8.dp), horizontalArrangement = Arrangement.spacedBy(18.dp)) {
        listOf(0, 2, 4).forEachIndexed { index, color ->
            val scale = remember { Animatable(0.01f) }
            LaunchedEffect(Unit) {
                delay(350L + index * 150)
                scale.animateTo(1f, spring(dampingRatio = 0.5f, stiffness = 247f))
            }
            BlockImage(
                color, side = 54f,
                modifier = Modifier.offset(y = if (index == 1) (-8).dp else 0.dp).rotate((index - 1) * 10f).scale(scale.value),
            )
        }
    }
}
