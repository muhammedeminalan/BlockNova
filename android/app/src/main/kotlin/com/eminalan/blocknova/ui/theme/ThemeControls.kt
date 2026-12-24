// Temaya göre çizilen ortak Compose parçaları. iOS: UI/Theme/ThemeControls.swift

package com.eminalan.blocknova.ui.theme

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextGeometricTransform
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.eminalan.blocknova.R
import com.eminalan.blocknova.engine.hex
import java.text.NumberFormat

/** Boylar dp gibi davranır: oyun ekranı sabit ölçülüdür, büyük yazı ayarı skoru tahtanın üstüne taşırırdı. */
@Composable
fun ThemedText(
    text: String,
    size: Float,
    color: Int,
    modifier: Modifier = Modifier,
    weight: Theme.TextWeight = Theme.TextWeight.DISPLAY,
    align: TextAlign = TextAlign.Center,
) {
    val theme = LocalTheme.current
    val family = remember(theme, weight) { FontFamily(theme.typeface(weight)) }
    val fontScale = androidx.compose.ui.platform.LocalDensity.current.fontScale
    BasicText(
        text = text,
        modifier = modifier,
        style = TextStyle(
            color = Color(color),
            fontFamily = family,
            fontSize = (size / fontScale).sp,
            textAlign = align,
            fontFeatureSettings = "tnum",
            textGeometricTransform = TextGeometricTransform(scaleX = theme.textStretch),
        ),
        maxLines = 1,
        softWrap = false,
    )
}

fun formatNumber(value: Int): String = NumberFormat.getIntegerInstance().format(value)

@Composable
fun GameLogo(modifier: Modifier = Modifier, size: Float = 46f) {
    val theme = LocalTheme.current
    val name = stringResource(R.string.app_name)
    Column(
        modifier.clearAndSetSemantics {
            contentDescription = name
            heading()
        },
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy((-size * 0.2f).dp),
    ) {
        ThemedText("BLOCK", size, theme.ink)
        ThemedText("NOVA", size * 1.22f, theme.accent)
    }
}

@Composable
fun PrimaryButton(title: String, onClick: () -> Unit, modifier: Modifier = Modifier, fontSize: Float = 25f) {
    val theme = LocalTheme.current
    val interaction = remember { MutableInteractionSource() }
    val isPressed by interaction.collectIsPressedAsState()
    val scale by animateFloatAsState(if (isPressed) 0.97f else 1f, label = "press")
    val shape = RoundedCornerShape(percent = 50)
    Box(
        modifier
            .fillMaxWidth()
            .scale(scale)
            .height((fontSize * 2.7f).dp)
            .drawBehind {
                // Düğmenin çevresine yayılan turuncu ışıma.
                val reach = 26.dp.toPx()
                val glow = Color(hex(0xFF7A45))
                val steps = 14
                repeat(steps) { step ->
                    val outset = reach * (1 - step / steps.toFloat())
                    drawRoundRect(
                        glow.copy(alpha = 0.035f),
                        topLeft = Offset(-outset, -outset),
                        size = androidx.compose.ui.geometry.Size(size.width + outset * 2, size.height + outset * 2),
                        cornerRadius = androidx.compose.ui.geometry.CornerRadius(size.height / 2 + outset),
                    )
                }
            }
            .clip(shape)
            .background(Brush.linearGradient(listOf(0xFFD66B, 0xFF7A45, 0xFF4F86).map { Color(hex(it)) }))
            .clickable(interaction, indication = null, role = Role.Button, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        ThemedText(title, fontSize, theme.buttonInk, Modifier.padding(horizontal = 14.dp))
    }
}

/** Yalnızca simgeden oluşan yuvarlak düğme. Dokunma alanı en az 48 dp'dir. */
@Composable
fun IconButton(icon: Int, label: String, onClick: () -> Unit, modifier: Modifier = Modifier, diameter: Dp = 38.dp) {
    val theme = LocalTheme.current
    Box(
        modifier
            .size(maxOf(48.dp, diameter))
            .clickable(remember { MutableInteractionSource() }, indication = null, role = Role.Button, onClick = onClick)
            .semantics { contentDescription = label },
        contentAlignment = Alignment.Center,
    ) {
        Box(
            Modifier.size(diameter).background(Color(theme.panel), RoundedCornerShape(percent = 50)),
            contentAlignment = Alignment.Center,
        ) {
            Image(
                painterResource(icon), contentDescription = null,
                modifier = Modifier.size(diameter * 0.54f), colorFilter = ColorFilter.tint(Color(theme.ink)),
            )
        }
    }
}

@Composable
fun CrownIcon(size: Float, color: Int) {
    Image(
        painterResource(R.drawable.ic_crown), contentDescription = null,
        modifier = Modifier.size(size.dp), colorFilter = ColorFilter.tint(Color(color)),
    )
}

@Composable
fun RecordPill(score: Int, modifier: Modifier = Modifier, fontSize: Float = 14f) {
    val theme = LocalTheme.current
    val label = stringResource(R.string.high_score_label, formatNumber(score))
    Row(
        modifier
            .height((fontSize * 1.2f + 20).dp)
            .background(Color(theme.panel), RoundedCornerShape(percent = 50))
            .padding(horizontal = fontSize.dp)
            .clearAndSetSemantics { contentDescription = label },
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        CrownIcon(fontSize * 1.35f, theme.accent)
        ThemedText(formatNumber(score), fontSize, theme.ink)
    }
}

/** Kartların zemini: temanın rengi ve çerçevesi. */
fun Modifier.cardBackground(theme: Theme): Modifier {
    val shape = RoundedCornerShape(theme.cardRadius.dp)
    return background(Brush.verticalGradient(theme.card.map { Color(it) }), shape).border(2.dp, Color(theme.cardBorder), shape)
}

/** Tema bloklarını Compose içinde gösterir. */
@Composable
fun BlockImage(color: Int, side: Float, modifier: Modifier = Modifier) {
    val theme = LocalTheme.current
    val bitmap = remember(theme, color, side) { TileArt.texture(theme, color, side).bitmap.asImageBitmap() }
    Box(modifier.size(side.dp), contentAlignment = Alignment.Center) {
        // Işıma, düzeni etkilemeden kenardan taşar.
        Image(bitmap, contentDescription = null, modifier = Modifier.requiredSize((side * TileArt.OVERFLOW).dp))
    }
}
