package com.eminalan.blocknova.ui.home

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.spring
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.boundsInRoot
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.eminalan.blocknova.R
import com.eminalan.blocknova.ui.theme.BackdropView
import com.eminalan.blocknova.ui.theme.GameLogo
import com.eminalan.blocknova.ui.theme.IconButton
import com.eminalan.blocknova.ui.theme.LocalTheme
import com.eminalan.blocknova.ui.theme.PrimaryButton
import com.eminalan.blocknova.ui.theme.RecordPill
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.ThemedText

/** `onDuel` null ise düello düğmesi görünmez. */
@Composable
fun HomeScreen(highScore: Int, onPlay: () -> Unit, onOpenSettings: () -> Unit, onDuel: (() -> Unit)?) {
    val theme = LocalTheme.current
    val density = LocalDensity.current.density
    var heroArea by remember { mutableStateOf<Rect?>(null) }
    val reveal = remember { Animatable(0f) }
    LaunchedEffect(Unit) { reveal.animateTo(1f, spring(dampingRatio = 0.65f, stiffness = 158f)) }

    Box(Modifier.fillMaxSize()) {
        BackdropView(theme, hero = heroArea)
        Column(
            Modifier.fillMaxSize().safeDrawingPadding().padding(horizontal = 24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            GameLogo(Modifier.padding(top = 28.dp).scale(0.6f + 0.4f * reveal.value).alpha(reveal.value.coerceIn(0f, 1f)))
            Box(
                Modifier.weight(1f).fillMaxWidth().onGloballyPositioned {
                    val area = it.boundsInRoot()
                    heroArea = Rect(area.left / density, area.top / density, area.right / density, area.bottom / density)
                },
            )
            RecordPill(highScore, Modifier.padding(bottom = 28.dp), fontSize = 18f)
            PrimaryButton(stringResource(R.string.play), onPlay, Modifier.widthIn(max = 280.dp).padding(bottom = 28.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(36.dp)) {
                if (onDuel != null) LabeledButton(R.drawable.ic_duel, stringResource(R.string.duel), onDuel)
                LabeledButton(R.drawable.ic_settings, stringResource(R.string.settings), onOpenSettings)
            }
        }
    }
}

@Composable
private fun LabeledButton(icon: Int, title: String, onClick: () -> Unit) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        IconButton(icon, title, onClick, diameter = 54.dp)
        ThemedText(title, 13f, LocalTheme.current.ink, Modifier.padding(top = 8.dp, bottom = 20.dp), Theme.TextWeight.BODY)
    }
}
