// Combo yazıları, puanlar ve rekor yazısı: harfler yol olarak çizilir, böylece kontur ve geçiş renk alabilir.
// iOS: UI/Theme/TextArt.swift

package com.eminalan.blocknova.ui.theme

import android.graphics.Path
import android.graphics.RectF
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Texture
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.stroke

object TextArt {
    class Style(
        /** Yukarıdan aşağı geçiş yapar. */
        val fill: List<Int>,
        val outline: Int? = null,
        val outlineWidth: Float = 0f,
        /** Konturun da dışında kalan ikinci çizgi. */
        val rim: Int? = null,
        val rimWidth: Float = 0f,
        val glow: Int? = null,
    ) {
        /** Üst üste konunca yazının bütününü veren, aynı boyda katmanlar; en alttaki öndedir. */
        val layers: List<Style>
            get() = listOf(
                Style(emptyList(), outlineWidth = outlineWidth, rim = rim, rimWidth = rimWidth),
                Style(emptyList(), outline = outline, outlineWidth = outlineWidth, rimWidth = rimWidth),
                Style(fill, outlineWidth = outlineWidth, rimWidth = rimWidth),
            )
    }

    fun width(text: String, theme: Theme, size: Float): Float = theme.textPaint(size).measureText(text)

    /** Yazı en fazla `maxWidth` olacak şekilde küçülür. */
    fun fittedSize(text: String, theme: Theme, size: Float, maxWidth: Float): Float =
        size * minOf(1f, maxWidth / width(text, theme, size).coerceAtLeast(1f))

    fun texture(text: String, theme: Theme, size: Float, style: Style): Texture {
        val paint = theme.textPaint(size)
        val metrics = paint.fontMetrics
        val padding = maxOf(style.outlineWidth, style.rimWidth, if (style.glow == null) 0f else size * 0.5f) + 2
        val width = paint.measureText(text) + padding * 2
        val height = metrics.descent - metrics.ascent + padding * 2
        val letters = Path()
        paint.getTextPath(text, 0, text.length, padding, padding - metrics.ascent, letters)
        return Drawing.texture(width, height) { canvas ->
            style.glow?.let { canvas.fill(letters, it, glow = size * 0.39f) }
            style.rim?.let { canvas.stroke(letters, it, style.rimWidth) }
            style.outline?.let { canvas.stroke(letters, it, style.outlineWidth) }
            if (style.fill.isEmpty()) return@texture
            val box = RectF()
            @Suppress("DEPRECATION")
            letters.computeBounds(box, true)
            val colors = if (style.fill.size == 1) style.fill + style.fill else style.fill
            canvas.fill(letters, Drawing.linear(colors, 0f, box.top, 0f, box.bottom))
        }
    }

    /** Harflerin yolu; ortası (0, 0)'dadır ve y yukarı doğru artar. `texture` ile üst üste oturur. */
    fun outline(text: String, theme: Theme, size: Float): Path {
        val paint = theme.textPaint(size)
        val metrics = paint.fontMetrics
        val letters = Path()
        paint.getTextPath(text, 0, text.length, -paint.measureText(text) / 2, -(metrics.ascent + metrics.descent) / 2, letters)
        letters.transform(android.graphics.Matrix().apply { setScale(1f, -1f) })
        return letters
    }
}
