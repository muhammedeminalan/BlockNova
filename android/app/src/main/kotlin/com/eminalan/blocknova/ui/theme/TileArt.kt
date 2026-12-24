// Tek bir bloğun ve boş tahtanın çizimi. Sahne de menüler de buradan beslenir. iOS: UI/Theme/TileArt.swift

package com.eminalan.blocknova.ui.theme

import android.graphics.Canvas
import android.graphics.Path
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Drawing.roundedRect
import com.eminalan.blocknova.engine.Texture
import com.eminalan.blocknova.engine.clipped
import com.eminalan.blocknova.engine.dot
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.engine.mixedWith
import com.eminalan.blocknova.engine.polygon
import com.eminalan.blocknova.engine.rect
import com.eminalan.blocknova.engine.stroke
import com.eminalan.blocknova.engine.withAlpha
import com.eminalan.blocknova.game.GameBoard
import com.eminalan.blocknova.game.GridPoint
import kotlin.math.abs

object TileArt {
    /** Görsel bloktan büyüktür; Nova'nın ışıması kenardan taşar. */
    const val OVERFLOW = 1.4f

    /** `color`: temanın paletindeki sıra. */
    fun texture(theme: Theme, color: Int, side: Float): Texture =
        Drawing.texture(side * OVERFLOW, side * OVERFLOW) { canvas ->
            val margin = side * (OVERFLOW - 1) / 2
            canvas.translate(margin, margin)
            draw(canvas, theme, color, side)
        }

    fun draw(canvas: Canvas, theme: Theme, index: Int, side: Float) {
        val color = theme.palette[index]
        val second = theme.secondColor(index)
        when (theme.id) {
            Theme.ID.NOVA -> drawNova(canvas, color, side)
            Theme.ID.JOLE -> drawJole(canvas, color, side)
            Theme.ID.KRISTAL -> drawKristal(canvas, color, side)
            Theme.ID.ASLAN -> drawAslan(canvas, color, second, side)
            Theme.ID.KARTAL -> drawKartal(canvas, color, second, side)
            Theme.ID.KANARYA -> drawKanarya(canvas, color, second, side)
            Theme.ID.FIRTINA -> drawFirtina(canvas, color, second ?: color, side)
        }
    }

    /** İçinde yıldız yanan blok. */
    private fun drawNova(canvas: Canvas, color: Int, s: Float) {
        val body = roundedRect(s * 0.045f, s * 0.045f, s * 0.91f, s * 0.91f, s * 0.22f)
        canvas.fill(body, color, glow = s * 0.19f)
        val shades = listOf(color.mixedWith(WHITE, 0.62f), color, color.mixedWith(hex(0x1A0636), 0.62f))
        canvas.fill(body, Drawing.radial(shades, s / 2, s / 2, s * 0.72f))
        canvas.stroke(body, color.mixedWith(WHITE, 0.6f).withAlpha(0.9f), s * 0.035f)
        canvas.fill(Drawing.star(s / 2, s / 2, s * 0.27f), WHITE.withAlpha(0.93f))
    }

    /** Parlak, yumuşak şeker. */
    private fun drawJole(canvas: Canvas, color: Int, s: Float) {
        val inset = s * 0.045f
        val width = s * 0.91f
        canvas.fill(roundedRect(inset, inset * 1.5f, width, width, s * 0.32f), color.mixedWith(hex(0x3B1A6B), 0.32f))
        val shades = listOf(color.mixedWith(WHITE, 0.34f), color, color.mixedWith(WHITE, 0.12f))
        canvas.fill(roundedRect(inset, inset, width, s * 0.82f, s * 0.32f), Drawing.linear(shades, 0f, 0f, 0f, s))
        canvas.fill(roundedRect(s * 0.17f, s * 0.11f, s * 0.66f, s * 0.24f, s * 0.12f), WHITE.withAlpha(0.55f))
        canvas.dot(s * 0.76f, s * 0.7f, s * 0.055f, WHITE.withAlpha(0.6f))
    }

    /** Sekiz yüzlü kesme taş. */
    private fun drawKristal(canvas: Canvas, color: Int, s: Float) {
        val outer = octagon(s * 0.05f, s * 0.95f, cut = s * 0.2f)
        val inner = octagon(s * 0.29f, s * 0.71f, cut = s * 0.12f)
        listOf(0.62f, 0.2f, -0.12f, -0.5f, -0.62f, -0.34f, 0.08f, 0.44f).forEachIndexed { index, shade ->
            val next = (index + 1) % 8
            val facet = Drawing.polygon(listOf(outer[index], outer[next], inner[next], inner[index]))
            val tone = color.mixedWith(if (shade > 0) WHITE else hex(0x160010), abs(shade))
            canvas.fill(facet, tone)
            canvas.stroke(facet, tone, 0.6f)
        }
        val shades = listOf(color.mixedWith(WHITE, 0.55f), color, color.mixedWith(WHITE, 0.22f))
        canvas.fill(Drawing.polygon(inner), Drawing.linear(shades, s * 0.29f, s * 0.29f, s * 0.71f, s * 0.71f))
        canvas.polygon(
            WHITE.withAlpha(0.8f), s * 0.41f to s * 0.31f, s * 0.52f to s * 0.31f, s * 0.31f to s * 0.52f, s * 0.31f to s * 0.41f,
        )
    }

    private fun octagon(a: Float, b: Float, cut: Float): List<Pair<Float, Float>> = listOf(
        a + cut to a, b - cut to a, b to a + cut, b to b - cut, b - cut to b, a + cut to b, a to b - cut, a to a + cut,
    )

    // Tahta

    /** Hücrelerin çevresinde çerçeve için pay vardır; doku tahtadan bu yüzden büyüktür. */
    fun board(theme: Theme, cell: Float): Texture {
        val side = cell * GameBoard.SIZE
        val margin = cell * 0.6f
        return Drawing.texture(side + margin * 2, side + margin * 2) { canvas ->
            canvas.translate(margin, margin)
            val board = BoardShape(cell)
            when (theme.id) {
                Theme.ID.NOVA -> {
                    canvas.fill(board.frame(9f, 20f), hex(0x0B0420, 0.8f))
                    canvas.stroke(board.frame(9f, 20f), hex(0x8D7BFF, 0.47f), 1.5f)
                    board.cells(inset = 2f, radius = 9f) { path, _ -> canvas.fill(path, WHITE.withAlpha(0.05f)) }
                }
                Theme.ID.JOLE -> {
                    canvas.fill(board.frame(10f, 28f, dy = 6f), hex(0x5B49A8, 0.2f))
                    canvas.fill(board.frame(10f, 28f), WHITE.withAlpha(0.93f))
                    board.cells(inset = 2.5f, radius = 13f) { path, _ -> canvas.fill(path, hex(0xE6E4FA)) }
                }
                Theme.ID.KRISTAL -> drawKristalBoard(canvas, board)
                Theme.ID.ASLAN -> boardAslan(canvas, board, theme)
                Theme.ID.KARTAL -> boardKartal(canvas, board, theme)
                Theme.ID.KANARYA -> boardKanarya(canvas, board, theme)
                Theme.ID.FIRTINA -> boardFirtina(canvas, board, theme)
            }
        }
    }

    private fun drawKristalBoard(canvas: Canvas, board: BoardShape) {
        val brass = hexes(0xFFE6A6, 0xB57A2C, 0xF7D583, 0x8D5A1D)
        canvas.fill(board.frame(13f, 12f), Drawing.linear(brass, 0f, 0f, board.side, board.side))
        canvas.fill(board.frame(6f, 7f), hex(0x22040F))
        board.cells(inset = 1.5f, radius = 4f) { path, point ->
            canvas.fill(path, hex(0x3D0D22))
            val inset = 1.5f * board.unit + 2
            canvas.rect(
                point.col * board.cell + inset, point.row * board.cell + inset, board.cell - inset * 2, 3 * board.unit, hex(0x000000, 0.25f),
            )
        }
    }
}

/** Tahtanın çerçevesi ve hücreleri. Ölçüler 44 dp'lik hücreye göre yazılır. */
class BoardShape(val cell: Float) {
    val side = cell * GameBoard.SIZE
    val unit = cell / 44

    fun frame(outset: Float, radius: Float, dy: Float = 0f): Path = roundedRect(
        -outset * unit, (dy - outset) * unit, side + 2 * outset * unit, side + 2 * outset * unit, radius * unit,
    )

    fun cells(inset: Float, radius: Float, draw: (Path, GridPoint) -> Unit) {
        val size = cell - inset * unit * 2
        for (point in GameBoard.allPoints) {
            draw(roundedRect(point.col * cell + inset * unit, point.row * cell + inset * unit, size, size, radius * unit), point)
        }
    }
}
