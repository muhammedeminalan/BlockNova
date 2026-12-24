// Efekt parçacıklarının dokuları. Beyaz olanlar kullanıldığı yerde renklendirilir. iOS: UI/Effects/EffectTextures.swift

package com.eminalan.blocknova.ui.effects

import android.graphics.Path
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Drawing.roundedRect
import com.eminalan.blocknova.engine.Texture
import com.eminalan.blocknova.engine.at
import com.eminalan.blocknova.engine.dot
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.engine.oval
import com.eminalan.blocknova.engine.stroke
import com.eminalan.blocknova.engine.withAlpha
import com.eminalan.blocknova.ui.theme.BirdArt
import com.eminalan.blocknova.ui.theme.MascotArt
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.WHITE
import com.eminalan.blocknova.ui.theme.between
import kotlin.math.sin
import kotlin.random.Random

class EffectTextures {
    val spark by lazy {
        Drawing.texture(32f, 32f) {
            it.fill(Drawing.radial(listOf(WHITE, WHITE.withAlpha(0.7f), WHITE.withAlpha(0f)), 16f, 16f, 16f))
        }
    }

    val ring by lazy { Drawing.texture(128f, 128f) { it.stroke(Drawing.oval(6f, 6f, 116f, 116f), WHITE, 8f) } }

    /** Tüm tahtayı aşan şok dalgası; çok büyütüldüğü için çizgisi incedir. */
    val wave by lazy {
        Drawing.texture(256f, 256f) {
            it.stroke(Drawing.oval(6f, 6f, 244f, 244f), WHITE.withAlpha(0.35f), 9f)
            it.stroke(Drawing.oval(6f, 6f, 244f, 244f), WHITE, 3f)
        }
    }

    val droplet by lazy {
        Drawing.texture(24f, 24f) {
            it.dot(12f, 12f, 11f, hex(0xE0E0E0))
            it.dot(8.5f, 7.5f, 3.5f, WHITE)
        }
    }

    val confetti by lazy { Drawing.texture(28f, 14f) { it.fill(roundedRect(1f, 1f, 26f, 12f, 6f), WHITE) } }

    val glint by lazy { Drawing.texture(32f, 32f) { it.fill(Drawing.star(16f, 16f, 15f), hex(0xFFF6DC)) } }

    val coin by lazy {
        Drawing.texture(24f, 24f) {
            val edge = Drawing.oval(2f, 2f, 20f, 20f)
            it.fill(edge, hex(0xF3C969))
            it.stroke(edge, hex(0x8D5A1D), 2f)
            it.fill(Drawing.star(12f, 12f, 6f), hex(0xFFF1C4))
        }
    }

    // Aslan

    /** Soldan sağa uzanan tek pençe izi. */
    val claw by lazy {
        Drawing.texture(400f, 36f, scale = 2f) {
            val mark = Drawing.path {
                moveTo(12f, 13f)
                quadTo(200f, 26f, 388f, 22f)
                quadTo(200f, 11f, 12f, 13f)
            }
            it.fill(mark, hex(0xFFE7A8), glow = 8f)
        }
    }

    // Kartal

    private val feathers = mutableMapOf<Int, Texture>()

    fun feather(color: Int): Texture = feathers.getOrPut(color) {
        val edge = if (color == WHITE) MascotArt.ink.withAlpha(0.6f) else WHITE.withAlpha(0.47f)
        Drawing.texture(32f, 64f) { canvas -> canvas.at(16f, 30f) { MascotArt.feather(canvas, 28f, color, edge) } }
    }

    val wind by lazy {
        Drawing.texture(120f, 16f) {
            val gust = Drawing.path {
                moveTo(3f, 12f)
                quadTo(72f, 0f, 117f, 12f)
            }
            it.stroke(gust, WHITE, 3f)
        }
    }

    val eagleBody by lazy { Drawing.texture(250f, 260f) { canvas -> canvas.at(125f, 125f) { MascotArt.flyingEagle(canvas) } } }

    /** Dönme noktası dokunun ortasıdır. */
    val eagleWings by lazy {
        listOf(-1f, 1f).map { side ->
            Drawing.texture(390f, 390f, scale = 2f) { canvas ->
                canvas.at(195f, 195f) {
                    MascotArt.wing(canvas, side, 108f, listOf(MascotArt.ink, hex(0x26272C)), edge = WHITE.withAlpha(0.27f))
                }
            }
        }
    }

    // Kanarya

    val birds by lazy { listOf(hex(0xFFE100), hex(0xFFFBE0)).map(::BirdArt) }

    val wing by lazy { Drawing.texture(16f, 32f) { it.oval(8f, 16f, 7f, 15f, hex(0xFFFBE0)) } }

    val streamer by lazy {
        Drawing.texture(40f, 140f) {
            val ribbon = Drawing.path {
                moveTo(20f, 6f)
                for (step in 1..42) lineTo(20 + sin(step * 0.38f) * 11, 6f + step * 3)
            }
            it.stroke(ribbon, WHITE, 7f)
        }
    }

    // Fırtına

    /** Dalganın ucu sağdadır. */
    val crest by lazy {
        Drawing.texture(150f, 72f) {
            val water = Drawing.path {
                moveTo(4f, 66f)
                quadTo(74f, 54f, 102f, 20f)
                quadTo(128f, 2f, 146f, 28f)
                quadTo(128f, 20f, 124f, 42f)
                quadTo(126f, 58f, 142f, 66f)
                close()
            }
            it.fill(water, hex(0x3FB4E8, 0.82f))
            val foam = Drawing.path {
                moveTo(90f, 34f)
                quadTo(124f, 0f, 146f, 28f)
            }
            it.stroke(foam, WHITE, 5f)
        }
    }

    val anchovy by lazy { Drawing.texture(48f, 20f) { canvas -> canvas.at(27f, 10f) { MascotArt.anchovy(canvas, 14f) } } }

    /** Yukarıdan inen, çatallı şimşekler. */
    val bolts by lazy {
        List(3) {
            Drawing.texture(220f, 460f, scale = 2f) { canvas ->
                val bolt = makeBolt()
                canvas.stroke(bolt, hex(0x6FD0F7, 0.4f), 14f)
                canvas.stroke(bolt, WHITE, 5f)
            }
        }
    }

    private fun makeBolt(): Path {
        val points = mutableListOf(110f to 0f)
        while (points.last().second < 430) {
            val (x, y) = points.last()
            points += (x + Random.between(-26f, 26f)).coerceIn(30f, 190f) to y + 34
        }
        return Drawing.path {
            points.forEachIndexed { index, (x, y) -> if (index == 0) moveTo(x, y) else lineTo(x, y) }
            val (x, y) = points[5]
            moveTo(x, y)
            lineTo(x + 30, y + 36)
            lineTo(x + 24, y + 66)
        }
    }

    /** Dokuları baştan çizer ki ilk kırılmada kare düşmesin. */
    fun warmUp(theme: Theme) {
        when (theme.id) {
            Theme.ID.NOVA -> listOf(spark, ring, wave)
            Theme.ID.JOLE -> listOf(ring, droplet, confetti)
            Theme.ID.KRISTAL -> listOf(glint, coin)
            Theme.ID.ASLAN -> listOf(claw, spark)
            Theme.ID.KARTAL -> listOf(wind, eagleBody, eagleWings) + (theme.palette + theme.accent).map(::feather)
            Theme.ID.KANARYA -> listOf(confetti, birds, wing, streamer, droplet)
            Theme.ID.FIRTINA -> listOf(crest, droplet, ring, bolts, anchovy)
        }
    }
}
