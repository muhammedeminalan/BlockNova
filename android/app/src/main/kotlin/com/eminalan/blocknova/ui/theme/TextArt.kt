// Combo yazıları, puanlar ve rekor yazısı: harfler yol olarak çizilir, böylece geçiş renk ve ışıma alabilir.

package com.eminalan.blocknova.ui.theme

import android.graphics.Path
import android.graphics.RectF
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Texture
import com.eminalan.blocknova.engine.fill

object TextArt {
    /** Yazı en fazla `maxWidth` olacak şekilde küçülür. */
    fun fittedSize(text: String, theme: Theme, size: Float, maxWidth: Float): Float =
        size * minOf(1f, maxWidth / theme.textPaint(size).measureText(text).coerceAtLeast(1f))

    /** `fill` yukarıdan aşağı geçiş yapar. */
    fun texture(text: String, theme: Theme, size: Float, fill: List<Int>, glow: Int): Texture {
        val paint = theme.textPaint(size)
        val metrics = paint.fontMetrics
        val padding = size * 0.5f + 2
        val width = paint.measureText(text) + padding * 2
        val height = metrics.descent - metrics.ascent + padding * 2
        val letters = Path()
        paint.getTextPath(text, 0, text.length, padding, padding - metrics.ascent, letters)
        return Drawing.texture(width, height) { canvas ->
            canvas.fill(letters, glow, glow = size * 0.39f)
            val box = RectF()
            @Suppress("DEPRECATION")
            letters.computeBounds(box, true)
            val colors = if (fill.size == 1) listOf(fill[0], fill[0]) else fill
            canvas.fill(letters, Drawing.linear(colors, 0f, box.top, 0f, box.bottom))
        }
    }
}
