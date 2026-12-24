// Kodla çizim kısayolları. Dokuların içinde y aşağı doğru artar, boylar dp'dir.

package com.eminalan.blocknova.engine

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import kotlin.math.PI
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin

/** Bir kez çizilip saklanan görsel; `width` ve `height` dp'dir. */
class Texture(val bitmap: Bitmap, val width: Float, val height: Float)

object Drawing {
    /** Ekranın yoğunluğu; uygulama açılırken bir kez verilir. */
    var screenScale = 1f

    fun texture(width: Float, height: Float, scale: Float = screenScale, body: (Canvas) -> Unit): Texture {
        val bitmap = Bitmap.createBitmap(
            ceil(width * scale).toInt().coerceAtLeast(1), ceil(height * scale).toInt().coerceAtLeast(1), Bitmap.Config.ARGB_8888,
        )
        val canvas = Canvas(bitmap)
        canvas.scale(bitmap.width / width, bitmap.height / height)
        body(canvas)
        return Texture(bitmap, width, height)
    }

    fun star(x: Float, y: Float, radius: Float): Path = polygon(
        List(8) { index ->
            val angle = index * PI.toFloat() / 4
            val reach = if (index % 2 == 0) radius else radius * 0.2f
            x + cos(angle) * reach to y + sin(angle) * reach
        },
    )

    fun polygon(points: List<Pair<Float, Float>>): Path = Path().apply {
        points.forEachIndexed { index, (x, y) -> if (index == 0) moveTo(x, y) else lineTo(x, y) }
        close()
    }

    fun roundedRect(x: Float, y: Float, width: Float, height: Float, radius: Float): Path = Path().apply {
        addRoundRect(RectF(x, y, x + width, y + height), radius, radius, Path.Direction.CW)
    }

    fun oval(x: Float, y: Float, width: Float, height: Float): Path = Path().apply {
        addOval(RectF(x, y, x + width, y + height), Path.Direction.CW)
    }

    fun linear(colors: List<Int>, fromX: Float, fromY: Float, toX: Float, toY: Float): Shader =
        LinearGradient(fromX, fromY, toX, toY, colors.toIntArray(), null, Shader.TileMode.CLAMP)

    fun radial(colors: List<Int>, x: Float, y: Float, radius: Float): Shader =
        RadialGradient(x, y, radius, colors.toIntArray(), null, Shader.TileMode.CLAMP)
}

// Tuval kısayolları

fun Canvas.fill(path: Path, color: Int, glow: Float = 0f) {
    val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    paint.color = color
    if (glow > 0) paint.setShadowLayer(glow, 0f, 0f, color)
    drawPath(path, paint)
}

fun Canvas.fill(path: Path, shader: Shader) {
    drawPath(path, Paint(Paint.ANTI_ALIAS_FLAG or Paint.DITHER_FLAG).also { it.shader = shader })
}

/** Tuvalin tamamını boyar. */
fun Canvas.fill(shader: Shader) = drawPaint(Paint(Paint.DITHER_FLAG).also { it.shader = shader })

fun Canvas.stroke(path: Path, color: Int, width: Float) {
    val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    paint.color = color
    paint.style = Paint.Style.STROKE
    paint.strokeWidth = width
    paint.strokeJoin = Paint.Join.ROUND
    paint.strokeCap = Paint.Cap.ROUND
    drawPath(path, paint)
}

// Renkler

/** 0xRRGGBB. */
fun hex(rgb: Int, alpha: Float = 1f): Int = (rgb and 0xFFFFFF) or ((alpha * 255).roundToInt() shl 24)

fun Int.withAlpha(alpha: Float): Int = hex(this, alpha)

fun Int.mixedWith(other: Int, amount: Float): Int {
    fun channel(a: Int, b: Int) = (a + (b - a) * amount).roundToInt()
    return Color.argb(
        channel(Color.alpha(this), Color.alpha(other)),
        channel(Color.red(this), Color.red(other)),
        channel(Color.green(this), Color.green(other)),
        channel(Color.blue(this), Color.blue(other)),
    )
}
