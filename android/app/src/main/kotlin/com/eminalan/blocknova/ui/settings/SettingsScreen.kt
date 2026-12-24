package com.eminalan.blocknova.ui.settings

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.eminalan.blocknova.R
import com.eminalan.blocknova.services.SettingsManager
import com.eminalan.blocknova.ui.theme.BackdropView
import com.eminalan.blocknova.ui.theme.BlockImage
import com.eminalan.blocknova.ui.theme.IconButton
import com.eminalan.blocknova.ui.theme.LocalTheme
import com.eminalan.blocknova.ui.theme.PrimaryButton
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.ThemedText

/** `onReturnToHome` yalnızca oyun içinden açıldığında verilir. */
@Composable
fun SettingsScreen(
    settings: SettingsManager,
    onSelectTheme: (Theme) -> Unit,
    onChange: () -> Unit,
    onClose: () -> Unit,
    onReturnToHome: (() -> Unit)?,
) {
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
            ThemedText(stringResource(R.string.theme), 18f, theme.ink, Modifier.semantics { heading() })
            for (option in Theme.all) ThemeCard(option, isSelected = option == theme, current = theme) { onSelectTheme(option) }
            ThemedText(stringResource(R.string.sound_and_haptics), 18f, theme.ink, Modifier.padding(top = 6.dp).semantics { heading() })
            Column(Modifier.background(Color(theme.panel), RoundedCornerShape(minOf(theme.cardRadius, 20f).dp)).padding(horizontal = 16.dp, vertical = 8.dp)) {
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

/** Seçeneği kendi renkleri, yazı tipi ve bloklarıyla gösterir. Seçili çerçeve ekranın o anki zemininde görünür kalmalı. */
@Composable
private fun ThemeCard(option: Theme, isSelected: Boolean, current: Theme, onClick: () -> Unit) {
    val shape = RoundedCornerShape(20.dp)
    val label = stringResource(R.string.theme_label, option.name)
    CompositionLocalProvider(LocalTheme provides option) {
        Row(
            Modifier
                .fillMaxWidth()
                .height(84.dp)
                .background(Brush.verticalGradient(option.background.map { Color(it) }), shape)
                .border(if (isSelected) 3.dp else 1.dp, Color(current.ink).copy(alpha = if (isSelected) 1f else 0.2f), shape)
                .selectable(isSelected, remember { MutableInteractionSource() }, indication = null, role = Role.RadioButton, onClick = onClick)
                .clearAndSetSemantics {
                    contentDescription = label
                    selected = isSelected
                    role = Role.RadioButton
                    onClick { onClick(); true }
                }
                .padding(horizontal = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                ThemedText(option.name, 20f, option.ink)
                ThemedText(option.tagline, 12f, option.soft, weight = Theme.TextWeight.BODY)
            }
            Row(horizontalArrangement = Arrangement.spacedBy(3.dp)) {
                for (color in listOf(0, 2, 4)) BlockImage(color, side = 30f)
            }
            Image(
                painterResource(if (isSelected) R.drawable.ic_check_circle else R.drawable.ic_circle), contentDescription = null,
                modifier = Modifier.size(24.dp), colorFilter = ColorFilter.tint(Color(option.accent)),
            )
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
