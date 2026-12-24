// Tek bir bloğun ve boş tahtanın çizimi. Sahne de menüler de buradan beslenir. iOS: UI/Theme/TileArt.swift

package com.eminalan.blocknova.ui.theme

import android.graphics.Canvas
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Texture
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.engine.mixedWith
import com.eminalan.blocknova.engine.stroke
import com.eminalan.blocknova.engine.withAlpha
import com.eminalan.blocknova.game.BlockShapeType
import com.eminalan.blocknova.game.GameBoard

object TileArt {
    /** Görsel bloktan büyüktür; Nova'nın ışıması kenardan taşar. */
    const val OVERFLOW = 1.4f

    /** `color`: temanın paletindeki sıra. */
    fun texture(theme: Theme, color: Int, side: Float): Texture =
        Drawing.texture(side * OVERFLOW, side * OVERFLOW) { canvas ->
            val margin = side * (OVERFLOW - 1) / 2
            canvas.translate(margin, margin)
            when (theme.id) {
                Theme.ID.NOVA -> drawNova(canvas, theme.palette[color], side)
            }
        }

    /** İçinde yıldız yanan blok. */
    private fun drawNova(canvas: Canvas, color: Int, s: Float) {
        val body = Drawing.roundedRect(s * 0.045f, s * 0.045f, s * 0.91f, s * 0.91f, s * 0.22f)
        canvas.fill(body, color, glow = s * 0.19f)
        val shades = listOf(color.mixedWith(WHITE, 0.62f), color, color.mixedWith(hex(0x1A0636), 0.62f))
        canvas.fill(body, Drawing.radial(shades, s / 2, s / 2, s * 0.72f))
        canvas.stroke(body, color.mixedWith(WHITE, 0.6f).withAlpha(0.9f), s * 0.035f)
        canvas.fill(Drawing.star(s / 2, s / 2, s * 0.27f), WHITE.withAlpha(0.93f))
    }

    /** Hücrelerin çevresinde çerçeve için pay vardır; doku tahtadan bu yüzden büyüktür. */
    fun board(theme: Theme, cell: Float): Texture {
        val side = cell * GameBoard.SIZE
        val margin = cell * 0.6f
        val unit = cell / 44
        return Drawing.texture(side + margin * 2, side + margin * 2) { canvas ->
            canvas.translate(margin, margin)

            fun frame(outset: Float, radius: Float) = Drawing.roundedRect(
                -outset * unit, -outset * unit, side + 2 * outset * unit, side + 2 * outset * unit, radius * unit,
            )

            fun cells(inset: Float, radius: Float, color: Int) {
                val size = cell - inset * unit * 2
                for (point in GameBoard.allPoints) {
                    val x = point.col * cell + inset * unit
                    val y = point.row * cell + inset * unit
                    canvas.fill(Drawing.roundedRect(x, y, size, size, radius * unit), color)
                }
            }

            when (theme.id) {
                Theme.ID.NOVA -> {
                    canvas.fill(frame(9f, 20f), hex(0x0B0420, 0.8f))
                    canvas.stroke(frame(9f, 20f), hex(0x8D7BFF, 0.47f), 1.5f)
                    cells(inset = 2f, radius = 9f, color = WHITE.withAlpha(0.05f))
                }
            }
        }
    }
}

/** Sahnenin kullandığı dokular bir kez çizilip saklanır. */
class TileTextures(val theme: Theme, val tileSize: Float) {
    private val tiles = theme.palette.indices.map { TileArt.texture(theme, it, tileSize) }

    fun tile(type: BlockShapeType): Texture = tiles[Theme.colorIndex(type)]

    /** Bloğun üstüne binen beyaz parıltı; istenirse renklendirilir. */
    val highlight = Drawing.texture(tileSize, tileSize) { canvas ->
        val inset = tileSize * 0.045f
        val radius = when (theme.id) {
            Theme.ID.NOVA -> 0.22f
        }
        val side = tileSize - inset * 2
        canvas.fill(Drawing.roundedRect(inset, inset, side, side, tileSize * radius), WHITE)
    }
}
