// Temanın büyük düğmesi. Altındaki kalınlık sayesinde basınca çöker. iOS: UI/Theme/ThemeControls.swift

package com.eminalan.blocknova.ui.theme

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathOperation
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import com.eminalan.blocknova.engine.hex
import kotlin.math.sin

/** `base`: düğmenin altındaki kalınlığın rengi. `radius` null ise uçları yuvarlaktır. */
private class ButtonLook(val face: List<Int>, val isDiagonal: Boolean = false, val radius: Float?, val depth: Float, val base: Int)

private fun look(theme: Theme, height: Float): ButtonLook = when (theme.id) {
    Theme.ID.NOVA -> ButtonLook(hexes(0xFFD66B, 0xFF7A45, 0xFF4F86), isDiagonal = true, radius = null, depth = 0f, base = 0)
    Theme.ID.JOLE -> ButtonLook(hexes(0xFF8198, 0xFF5470), radius = height * 0.42f, depth = 7f, base = hex(0xC92F55))
    Theme.ID.KRISTAL ->
        ButtonLook(hexes(0xFFE9B0, 0xD9A146, 0xFFE09A, 0xB97E2F), isDiagonal = true, radius = 10f, depth = 5f, base = hex(0x6D4213))
    Theme.ID.ASLAN -> ButtonLook(hexes(0xFFDC6A, 0xFDB913), radius = 16f, depth = 6f, base = hex(0x8A5A00))
    Theme.ID.KARTAL -> ButtonLook(hexes(0x36373E, 0x17171A), radius = 6f, depth = 6f, base = hex(0x000000))
    Theme.ID.KANARYA -> ButtonLook(hexes(0x2F5FD6, 0x12389C), radius = null, depth = 7f, base = hex(0x081A4C))
    Theme.ID.FIRTINA -> ButtonLook(hexes(0xC4355E, 0x9C1B3F), radius = 20f, depth = 6f, base = hex(0x4B0A20))
}

@Composable
fun PrimaryButton(title: String, onClick: () -> Unit, modifier: Modifier = Modifier, fontSize: Float = 25f) {
    val theme = LocalTheme.current
    val height = fontSize * 2.7f
    val look = remember(theme, height) { look(theme, height) }
    val interaction = remember { MutableInteractionSource() }
    val isPressed by interaction.collectIsPressedAsState()
    val press by animateFloatAsState(if (isPressed) 1f else 0f, tween(120), label = "press")
    val sink = look.depth * 0.7f * press
    Box(
        modifier
            .fillMaxWidth()
            .scale(1 - 0.03f * press)
            .clickable(interaction, indication = null, role = Role.Button, onClick = onClick)
            .padding(bottom = look.depth.dp)
            .height(height.dp)
            .drawBehind {
                val radius = look.radius?.dp?.toPx() ?: (size.height / 2)
                if (theme.id == Theme.ID.NOVA) drawGlow()
                if (look.depth > 0) {
                    drawRoundRect(Color(look.base), topLeft = Offset(0f, look.depth.dp.toPx()), size = size, cornerRadius = CornerRadius(radius))
                }
                translate(top = sink.dp.toPx()) {
                    val colors = look.face.map { Color(it) }
                    drawRoundRect(
                        if (look.isDiagonal) Brush.linearGradient(colors) else Brush.verticalGradient(colors),
                        cornerRadius = CornerRadius(radius),
                    )
                    drawDetails(theme, radius)
                }
            },
        contentAlignment = Alignment.Center,
    ) {
        ThemedText(title, fontSize, theme.buttonInk, Modifier.padding(horizontal = 14.dp).offset(y = sink.dp))
    }
}

/** Nova düğmesinin çevresine yayılan turuncu ışıma. */
private fun DrawScope.drawGlow() {
    val reach = 26.dp.toPx()
    val steps = 14
    repeat(steps) { step ->
        val outset = reach * (1 - step / steps.toFloat())
        drawRoundRect(
            Color(hex(0xFF7A45, 0.035f)),
            topLeft = Offset(-outset, -outset),
            size = Size(size.width + outset * 2, size.height + outset * 2),
            cornerRadius = CornerRadius(size.height / 2 + outset),
        )
    }
}

private fun DrawScope.drawDetails(theme: Theme, radius: Float) {
    /** Üst kenardaki parlaklık. */
    fun shine(alpha: Float, heightRatio: Float, inset: Float, top: Float) {
        val shineHeight = size.height * heightRatio
        drawRoundRect(
            Color.White.copy(alpha = alpha),
            topLeft = Offset(inset.dp.toPx(), top.dp.toPx()),
            size = Size(size.width - inset.dp.toPx() * 2, shineHeight),
            cornerRadius = CornerRadius(shineHeight / 2),
        )
    }
    val bounds = Rect(Offset.Zero, size)
    when (theme.id) {
        Theme.ID.NOVA -> Unit
        Theme.ID.JOLE -> shine(alpha = 0.33f, heightRatio = 0.26f, inset = 16f, top = 7f)
        Theme.ID.KANARYA -> shine(alpha = 0.22f, heightRatio = 0.24f, inset = 18f, top = 6f)
        Theme.ID.KRISTAL -> {
            val inset = 5.dp.toPx()
            drawRoundRect(
                Color(hex(0x7A4A15, 0.47f)), topLeft = Offset(inset, inset), size = Size(size.width - inset * 2, size.height - inset * 2),
                cornerRadius = CornerRadius(6.dp.toPx()), style = Stroke(1.5.dp.toPx()),
            )
        }
        Theme.ID.ASLAN -> {
            val corner = CornerRadius(radius)
            val top = RoundRect(bounds.copy(bottom = size.height * 0.42f), topLeft = corner, topRight = corner)
            drawPath(Path().apply { addRoundRect(top) }, Color.White.copy(alpha = 0.25f))
        }
        Theme.ID.KARTAL ->
            drawRect(Color(theme.accent), topLeft = Offset(0f, size.height - 7.dp.toPx()), size = Size(size.width, 4.dp.toPx()))
        Theme.ID.FIRTINA -> {
            val top = size.height * 0.81f
            val water = Path().apply {
                moveTo(0f, size.height)
                var x = 0f
                while (x <= size.width + 4) {
                    lineTo(x, top + (4 + sin(x / 16.dp.toPx()) * 4).dp.toPx())
                    x += 4
                }
                lineTo(size.width, size.height)
                close()
            }
            val face = Path().apply { addRoundRect(RoundRect(bounds, CornerRadius(radius))) }
            drawPath(Path.combine(PathOperation.Intersect, water, face), Color(hex(0x3FB4E8)))
        }
    }
}
