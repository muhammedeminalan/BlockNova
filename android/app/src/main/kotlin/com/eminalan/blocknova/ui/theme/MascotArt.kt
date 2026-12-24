// Aslan, kartal, kanarya ve takanın çizimleri; ana ekran bunları parça parça canlandırır.
// Başlangıç noktası ortadadır, y aşağı artar. iOS: UI/Theme/MascotArt.swift

package com.eminalan.blocknova.ui.theme

import android.graphics.Canvas
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Drawing.roundedRect
import com.eminalan.blocknova.engine.at
import com.eminalan.blocknova.engine.clipped
import com.eminalan.blocknova.engine.dot
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.engine.oval
import com.eminalan.blocknova.engine.polygon
import com.eminalan.blocknova.engine.rect
import com.eminalan.blocknova.engine.stroke
import com.eminalan.blocknova.engine.withAlpha
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.sin

object MascotArt {
    val ink = hex(0x17171A)
    val navy = hex(0x12389C)
    private const val PI_F = PI.toFloat()

    fun eye(c: Canvas, radius: Float, color: Int) {
        c.dot(0f, 0f, radius, color)
        c.dot(radius * 0.3f, -radius * 0.35f, radius * 0.34f, WHITE)
    }

    fun eyeColor(id: Theme.ID): Int = when (id) {
        Theme.ID.ASLAN -> hex(0x1A0508)
        Theme.ID.KANARYA -> hex(0x0A1F4D)
        else -> ink
    }

    /** Her dörtlü bir eğridir: kontrol noktası, sonra varış noktası. */
    private fun curve(c: Canvas, color: Int, width: Float, x: Float, y: Float, vararg steps: Float) = c.stroke(
        Drawing.path {
            moveTo(x, y)
            for (i in steps.indices step 4) quadTo(steps[i], steps[i + 1], steps[i + 2], steps[i + 3])
        },
        color, width,
    )

    private fun gradientBox(c: Canvas, x: Float, y: Float, w: Float, h: Float, r: Float, vararg colors: Int) =
        c.fill(roundedRect(x, y, w, h, r), Drawing.linear(hexes(*colors), 0f, y, 0f, y + h))

    // Aslan

    const val MANE_LAYERS = 3
    private class ManeLayer(val count: Int, val reach: Float, val color: Int, val turn: Float)
    private val maneLayers = listOf(
        ManeLayer(16, 126f, hex(0x8F0A22), 0f), ManeLayer(16, 110f, hex(0xE4002B), 0.2f), ManeLayer(14, 94f, hex(0xFF8A1C), 0.1f),
    )

    fun mane(c: Canvas, layer: Int) {
        val look = maneLayers[layer]
        val reach = look.reach
        repeat(look.count) { index ->
            val angle = index * 2 * PI_F / look.count + look.turn
            fun x(offset: Float, radius: Float) = cos(angle + offset) * radius
            fun y(offset: Float, radius: Float) = sin(angle + offset) * radius
            c.fill(
                Drawing.path {
                    moveTo(x(-0.3f, 52f), y(-0.3f, 52f))
                    quadTo(x(-0.2f, reach * 0.95f), y(-0.2f, reach * 0.95f), x(0f, reach), y(0f, reach))
                    quadTo(x(0.2f, reach * 0.8f), y(0.2f, reach * 0.8f), x(0.3f, 52f), y(0.3f, 52f))
                    close()
                },
                look.color,
            )
        }
    }

    fun lionFace(c: Canvas) {
        val shade = hex(0xC57E00)
        val dark = hex(0x7A0A1E)
        for (x in listOf(-52f, 52f)) {
            c.dot(x, -52f, 19f, hex(0xFDB913))
            c.dot(x, -52f, 10f, hex(0xC8102E))
        }
        c.fill(roundedRect(-62f, -54f, 124f, 118f, 34f), shade)
        gradientBox(c, -62f, -60f, 124f, 116f, 34f, 0xFFDF73, 0xFDB913)
        for (x in listOf(-17f, 17f)) c.oval(x, 26f, 23f, 19f, hex(0xFFF3D6))
        c.polygon(dark, -15 to 4, 15 to 4, 0 to 19)
        curve(c, dark, 4f, 0f, 18f, 0f, 23f, 0f, 28f)
        curve(c, dark, 4f, -15f, 30f, -7f, 38f, 0f, 28f, 7f, 38f, 15f, 30f)
        for (side in listOf(-1f, 1f)) {
            curve(c, dark, 7f, side * 42, -36f, side * 30, -32f, side * 17, -28f)
            for (y in listOf(20f, 28f)) c.dot(side * 22, y, 2f, shade)
        }
    }

    // Kartal

    fun feather(c: Canvas, length: Float, color: Int, edge: Int) {
        val s = length
        val line = max(0.8f, s * 0.05f)
        val vane = Drawing.path {
            moveTo(0f, -s)
            quadTo(s * 0.52f, -s * 0.3f, s * 0.13f, s * 0.7f)
            lineTo(0f, s * 0.8f)
            lineTo(-s * 0.13f, s * 0.7f)
            quadTo(-s * 0.46f, -s * 0.2f, 0f, -s)
        }
        c.fill(vane, color)
        c.stroke(vane, edge, line)
        curve(c, edge, line, 0f, -s * 0.7f, 0f, 0f, 0f, s * 1.12f)
    }

    /** Omuz başlangıç noktasındadır; tüyler buradan yelpaze gibi açılır. */
    fun wing(c: Canvas, side: Float, length: Float, colors: List<Int>, edge: Int) {
        for (index in 6 downTo 0) {
            c.at(0f, 0f, angle = side * (0.62f + index * 0.235f)) {
                c.at(0f, -length * (1.02f - index * 0.06f)) {
                    feather(c, length * (0.62f - index * 0.035f), colors[index % colors.size], edge)
                }
            }
        }
    }

    fun eagleWing(c: Canvas, side: Float) = wing(c, side, 76f, listOf(ink, hex(0x2A2B31), WHITE), edge = hex(0x8B8D98))

    fun eagleBody(c: Canvas) {
        for (angle in listOf(-0.4f, -0.13f, 0.13f, 0.4f)) {
            c.at(0f, 38f, PI_F + angle) { c.at(0f, -44f) { feather(c, 25f, WHITE, ink) } }
        }
        c.fill(roundedRect(-43f, -28f, 86f, 98f, 25f), ink)
        for (row in 0..2) for (column in -1..1) {
            val x = column * 19f + if (row == 1) 9 else 0
            if (abs(x) >= 26) continue
            val y = 32f + row * 12
            val scale = Drawing.path { addArc(x - 7.5f, y - 7.5f, x + 7.5f, y + 7.5f, 11.5f, 157f) }
            c.stroke(scale, hex(0x5D5F69), 2.8f)
        }
        for (index in -2..2) {
            c.at(index * 16f, 13f, PI_F - index * 0.12f) { feather(c, 14f, WHITE, hex(0xC6C8D0)) }
        }
        c.fill(roundedRect(-41f, -71f, 82f, 82f, 26f), hex(0xC6C8D0))
        c.fill(roundedRect(-41f, -75f, 82f, 80f, 26f), WHITE)
        c.stroke(roundedRect(-41f, -75f, 82f, 80f, 26f), ink, 3f)
        for (side in listOf(-1f, 1f)) c.polygon(ink, side * 35 to -60, side * 6.5f to -48, side * 6.5f to -41, side * 35 to -50)
        val beak = Drawing.path {
            moveTo(-13f, -32f)
            quadTo(0f, -41f, 13f, -32f)
            quadTo(14f, -13f, 0f, 2f)
            quadTo(-14f, -13f, -13f, -32f)
        }
        c.fill(beak, hex(0xF2B01E))
        curve(c, hex(0xA86F00), 2.3f, -12f, -22f, 0f, -14f, 12f, -22f)
    }

    /** Kombo olunca ekrandan geçen kartalın üstten görünen gövdesi. */
    fun flyingEagle(c: Canvas) {
        for (angle in listOf(-0.35f, 0f, 0.35f)) {
            c.at(0f, 0f, PI_F + angle) { c.at(0f, -77f) { feather(c, 42f, WHITE, ink) } }
        }
        c.oval(0f, 0f, 30f, 60f, ink)
        c.oval(0f, -56f, 23f, 28f, WHITE)
        c.polygon(hex(0xF2B01E), -10 to -77, 10 to -77, 0 to -101)
    }

    // Kanarya

    fun perch(c: Canvas) {
        val bar = roundedRect(-130f, 82f, 260f, 16f, 8f)
        c.fill(bar, hex(0x0B2263))
        c.clipped(bar) { repeat(9) { c.rect(-118f + it * 28, 82f, 12f, 16f, WHITE) } }
    }

    fun canaryTail(c: Canvas) {
        for (side in listOf(-24f, 24f)) for (toe in listOf(-8f, 0f, 8f)) {
            c.fill(roundedRect(side + toe - 3, 70f, 7f, 22f, 3f), hex(0xFF8A1F))
        }
        c.polygon(navy, -20 to 60, 20 to 60, 30 to 122, 0 to 112, -30 to 122)
    }

    /** Omuz başlangıç noktasındadır. */
    fun canaryWing(c: Canvas, side: Float) {
        for ((step, color) in listOf(2 to 0x0B2263, 1 to 0x12389C, 0 to 0x2F6BFF)) {
            c.oval(side * (12 + step * 7), 20f + step * 7, 17f, 40f - step * 3, hex(color), angle = -side * 0.35f)
        }
    }

    fun canaryBody(c: Canvas) {
        for (lean in listOf(-0.55f, 0f, 0.55f)) {
            curve(c, navy, 9f, lean * 14, -70f, lean * 20, -92f, lean * 52, -100 + abs(lean) * 18)
        }
        c.fill(roundedRect(-70f, -68f, 140f, 146f, 56f), hex(0xD99A00))
        gradientBox(c, -70f, -74f, 140f, 144f, 56f, 0xFFF36B, 0xFFE100, 0xFFC91A)
        c.stroke(roundedRect(-70f, -74f, 140f, 144f, 56f), WHITE.withAlpha(0.6f), 4f)
        c.oval(0f, 42f, 40f, 24f, hex(0xFFFBE0))
        for (x in listOf(-48f, 48f)) c.oval(x, 4f, 11f, 7f, hex(0xFF8A1F, 0.4f))
    }

    fun lowerBeak(c: Canvas) = c.polygon(hex(0xD96A00), -13 to 2, 13 to 2, 0 to 17)
    fun upperBeak(c: Canvas) = c.polygon(hex(0xFF8A1F), -17 to -3, 0 to -15, 17 to -3, 0 to 9)

    fun musicNote(c: Canvas) {
        c.oval(-5f, 12f, 9f, 7f, navy, angle = -0.3f)
        curve(c, navy, 4f, 2f, 10f, 2f, -3f, 2f, -16f, 7f, -8f, 15f, -6f)
    }

    /** Kırılan bloktan havalanan kuş; sağa bakar, kanadı ayrı çizilir. */
    fun smallBird(c: Canvas, size: Float, color: Int) {
        val s = size
        c.polygon(hex(0x2F6BFF), -s * 0.8f to -s * 0.1f, -s * 1.6f to -s * 0.35f, -s * 1.45f to s * 0.25f)
        c.oval(0f, 0f, s, s * 0.82f, color)
        c.dot(s * 0.7f, -s * 0.5f, s * 0.58f, color)
        c.polygon(hex(0xFF8A1F), s * 1.15f to -s * 0.68f, s * 1.75f to -s * 0.42f, s * 1.15f to -s * 0.28f)
        c.dot(s * 0.86f, -s * 0.6f, s * 0.12f, hex(0x0A1F4D))
    }

    fun smallWing(c: Canvas, size: Float) =
        c.oval(-size * 0.35f, -size * 0.45f, size * 0.42f, size * 0.8f, hex(0x2F6BFF), angle = -0.5f)

    // Fırtına

    fun boat(c: Canvas) {
        val bordo = hex(0x9C1B3F)
        val blue = hex(0x3FB4E8)
        c.rect(-4f, -112f, 8f, 112f, hex(0xE9D3B0))
        c.clipped(Drawing.polygon(listOf(8f to -104f, 8f to -24f, 78f to -24f))) {
            repeat(4) { c.rect(0f, -104f + it * 20, 90f, 20f, if (it % 2 == 0) bordo else blue) }
        }
        val pennant = Drawing.path {
            moveTo(0f, -112f)
            quadTo(-18f, -121f, -36f, -110f)
            lineTo(-36f, -94f)
            quadTo(-18f, -105f, 0f, -96f)
        }
        c.fill(pennant, bordo)
        c.fill(roundedRect(-62f, -42f, 46f, 46f, 7f), hex(0xEAF6FC))
        c.fill(roundedRect(-66f, -50f, 54f, 12f, 5f), blue)
        c.fill(roundedRect(-53f, -30f, 28f, 18f, 5f), hex(0x12304F))
        val hull = Drawing.path {
            moveTo(-104f, -14f)
            quadTo(-60f, 6f, 0f, 2f)
            quadTo(66f, 4f, 116f, -26f)
            quadTo(100f, 46f, 56f, 58f)
            lineTo(-62f, 58f)
            quadTo(-96f, 36f, -104f, -14f)
        }
        c.clipped(hull) {
            c.fill(Drawing.linear(hexes(0xC4355E, 0x7A1230), 0f, -20f, 0f, 58f))
            curve(c, blue, 14f, -120f, 15f, 0f, 41f, 130f, 1f)
        }
        c.at(72f, 14f) { eye(c, 7f, hex(0x0D1F33)) }
    }

    /** Yatayda `length` aralıkla kendini tekrarlayan su şeridi; üst kenarı ortalama y = 0'dadır. */
    fun water(c: Canvas, width: Float, depth: Float, length: Float, height: Float, color: Int, phase: Float = 0f) = c.fill(
        Drawing.path {
            moveTo(0f, depth)
            var x = 0f
            while (x <= width + 4) {
                val angle = x / length * 2 * PI_F + phase
                lineTo(x, (sin(angle) + sin(angle * 2 + 1) * 0.3f) * height)
                x += 4
            }
            lineTo(width + 4, depth)
            close()
        },
        color,
    )

    /** Sağa bakan hamsi. */
    fun anchovy(c: Canvas, size: Float) {
        val s = size
        c.polygon(hex(0x7FA9C4), -s * 1.1f to 0, -s * 1.8f to -s * 0.45f, -s * 1.8f to s * 0.45f)
        c.oval(0f, 0f, s * 1.3f, s * 0.42f, hex(0xDCEAF3))
        c.oval(0f, -s * 0.14f, s * 1.2f, s * 0.24f, hex(0x4F86AD))
        c.dot(s * 0.85f, -s * 0.04f, s * 0.12f, hex(0x0D1F33))
    }
}
