package com.eminalan.blocknova.ui.settings

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.eminalan.blocknova.R
import com.eminalan.blocknova.services.SettingsManager
import com.eminalan.blocknova.ui.theme.BackdropView
import com.eminalan.blocknova.ui.theme.IconButton
import com.eminalan.blocknova.ui.theme.LocalTheme
import com.eminalan.blocknova.ui.theme.PrimaryButton
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.ThemedText

/** `onReturnToHome` yalnızca oyun içinden açıldığında verilir. */
@Composable
fun SettingsScreen(settings: SettingsManager, onChange: () -> Unit, onClose: () -> Unit, onReturnToHome: (() -> Unit)?) {
    val theme = LocalTheme.current
    Box(Modifier.fillMaxSize()) {
        BackdropView(theme)
        Column(
            Modifier.fillMaxSize().safeDrawingPadding().verticalScroll(rememberScrollState()).padding(20.dp),
            verticalArrangement = Arrangement.spacedBy(18.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                ThemedText(stringResource(R.string.settings), 32f, theme.ink, Modifier.semantics { heading() })
                Spacer(Modifier.weight(1f))
                IconButton(R.drawable.ic_close, stringResource(R.string.close), onClose, diameter = 44.dp)
            }
            ThemedText(stringResource(R.string.sound_and_haptics), 18f, theme.ink, Modifier.padding(top = 6.dp).semantics { heading() })
            Column(Modifier.background(Color(theme.panel), RoundedCornerShape(20.dp)).padding(horizontal = 16.dp, vertical = 8.dp)) {
                SwitchRow(stringResource(R.string.music), settings.isMusicEnabled) { settings.isMusicEnabled = it; onChange() }
                SwitchRow(stringResource(R.string.sound_effects), settings.isSoundEnabled) { settings.isSoundEnabled = it; onChange() }
                SwitchRow(stringResource(R.string.haptics), settings.isHapticEnabled) { settings.isHapticEnabled = it; onChange() }
            }
            if (onReturnToHome != null) {
                PrimaryButton(stringResource(R.string.return_to_menu), onReturnToHome, Modifier.padding(top = 8.dp), fontSize = 18f)
            }
        }
    }
}

@Composable
private fun SwitchRow(title: String, isOn: Boolean, onChange: (Boolean) -> Unit) {
    val theme = LocalTheme.current
    val progress by animateFloatAsState(if (isOn) 1f else 0f, label = "switch")
    Row(
        Modifier.fillMaxWidth().heightIn(min = 52.dp).toggleable(isOn, role = Role.Switch, onValueChange = onChange),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        ThemedText(title, 16f, theme.ink, weight = Theme.TextWeight.BODY)
        Spacer(Modifier.weight(1f))
        Box(
            Modifier
                .size(width = 52.dp, height = 32.dp)
                .background(if (isOn) Color(theme.accent) else Color(theme.ink).copy(alpha = 0.2f), CircleShape),
            contentAlignment = Alignment.CenterStart,
        ) {
            Box(Modifier.offset(x = (3 + 20 * progress).dp).size(26.dp).background(Color.White, CircleShape))
        }
    }
}
