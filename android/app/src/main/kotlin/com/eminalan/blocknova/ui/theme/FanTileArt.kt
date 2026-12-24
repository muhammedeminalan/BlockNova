// Aslan, Kartal, Kanarya ve Fırtına'nın blokları, tahtaları ve tepsisi. iOS: UI/Theme/TileArt+Fan.swift

package com.eminalan.blocknova.ui.theme

import android.graphics.Canvas
import android.graphics.Path
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Drawing.roundedRect
import com.eminalan.blocknova.engine.Texture
import com.eminalan.blocknova.engine.clipped
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.engine.mixedWith
import com.eminalan.blocknova.engine.polygon
import com.eminalan.blocknova.engine.rect
import com.eminalan.blocknova.engine.stroke
import com.eminalan.blocknova.engine.withAlpha

/** Bloğun üst yüzü; altından koyu kalınlığı görünür. */
private fun face(canvas: Canvas, s: Float, radius: Float, base: Int): Path {
    canvas.fill(roundedRect(s * 0.015f, s * 0.03f, s * 0.97f, s * 0.96f, s * radius), base)
    return roundedRect(s * 0.015f, s * 0.015f, s * 0.97f, s * 0.9f, s * radius)
}

/** Dikine ikiye bölünmüş, altın kenarlı mine. */
internal fun drawAslan(canvas: Canvas, color: Int, second: Int?, s: Float) {
    val top = face(canvas, s, 0.17f, base = (second ?: color).mixedWith(hex(0x2B0006), 0.55f))
    canvas.clipped(top) {
        canvas.rect(0f, 0f, s, s, color)
        if (second != null) canvas.rect(s / 2, 0f, s / 2, s, second)
        canvas.fill(Drawing.linear(listOf(WHITE.withAlpha(0.4f), WHITE.withAlpha(0f), hex(0x000000, 0.19f)), 0f, 0f, 0f, s))
    }
    val rim = if (second == null) color.mixedWith(WHITE, 0.55f) else hex(0xFFF3D6)
    canvas.stroke(roundedRect(s * 0.13f, s * 0.12f, s * 0.74f, s * 0.7f, s * 0.12f), rim.withAlpha(0.82f), s * 0.035f)
    canvas.stroke(top, hex(0xFFE9AD), s * 0.022f)
}

/** Keskin köşeli; ya çizgili ya da kanat işaretli. */
internal fun drawKartal(canvas: Canvas, color: Int, second: Int?, s: Float) {
    val isWhite = color == WHITE
    val dark = MascotArt.ink
    val top = face(canvas, s, 0.09f, base = if (isWhite) hex(0x8B8D98) else hex(0x000000))
    canvas.clipped(top) {
        canvas.rect(0f, 0f, s, s, color)
        if (second != null) for (x in listOf(0.2f, 0.6f)) canvas.rect(s * x, 0f, s * 0.2f, s, second)
        canvas.polygon(if (isWhite && second == null) dark.withAlpha(0.05f) else WHITE.withAlpha(0.15f), 0 to 0, s to 0, 0 to s)
    }
    canvas.stroke(top, if (isWhite) dark else WHITE.withAlpha(0.4f), s * if (isWhite) 0.035f else 0.02f)
    if (second != null) return
    val isPale = isWhite || color == hex(0xF2B01E)
    val wings = Drawing.path {
        for (y in listOf(0.4f, 0.56f)) {
            moveTo(s * 0.27f, s * (y - 0.1f))
            lineTo(s * 0.5f, s * (y + 0.08f))
            lineTo(s * 0.73f, s * (y - 0.1f))
        }
    }
    canvas.stroke(wings, (if (isPale) dark else WHITE).withAlpha(0.9f), s * 0.075f)
}

/** Yuvarlak, parlak; bazıları çubuklu. */
internal fun drawKanarya(canvas: Canvas, color: Int, second: Int?, s: Float) {
    val navy = hex(0x0B2263)
    val top = face(canvas, s, 0.3f, base = color.mixedWith(navy, 0.5f))
    canvas.clipped(top) {
        canvas.rect(0f, 0f, s, s, color)
        if (second != null) for (x in listOf(0.17f, 0.61f)) canvas.rect(s * x, 0f, s * 0.22f, s, second)
        canvas.fill(Drawing.linear(listOf(WHITE.withAlpha(0.33f), WHITE.withAlpha(0f), navy.withAlpha(0.13f)), 0f, 0f, 0f, s))
    }
    canvas.fill(roundedRect(s * 0.17f, s * 0.1f, s * 0.66f, s * 0.2f, s * 0.1f), WHITE.withAlpha(0.6f))
    val rim = if (second == null) color.mixedWith(WHITE, 0.6f).withAlpha(0.9f) else hex(0xFFF6A0)
    canvas.stroke(roundedRect(s * 0.023f, s * 0.023f, s * 0.954f, s * 0.885f, s * 0.29f), rim, s * 0.03f)
}

/** Altında köpüklü bir dalga taşır. */
internal fun drawFirtina(canvas: Canvas, color: Int, second: Int, s: Float) {
    val deep = hex(0x061526)
    val top = face(canvas, s, 0.22f, base = second.mixedWith(deep, 0.5f))
    fun wave(y: Float, tone: Int) = canvas.fill(
        Drawing.path {
            moveTo(0f, s)
            lineTo(0f, s * y)
            cubicTo(s * 0.2f, s * (y - 0.2f), s * 0.34f, s * (y - 0.18f), s / 2, s * y)
            cubicTo(s * 0.66f, s * (y + 0.18f), s * 0.8f, s * (y + 0.16f), s, s * (y - 0.02f))
            lineTo(s, s)
            close()
        },
        tone,
    )
    canvas.clipped(top) {
        canvas.fill(Drawing.linear(listOf(color.mixedWith(WHITE, 0.28f), color), 0f, 0f, 0f, s))
        wave(0.52f, WHITE.withAlpha(0.88f))
        wave(0.585f, second)
        wave(0.8f, second.mixedWith(deep, 0.22f))
    }
    canvas.fill(roundedRect(s * 0.17f, s * 0.11f, s * 0.4f, s * 0.12f, s * 0.06f), WHITE.withAlpha(0.5f))
    canvas.stroke(roundedRect(s * 0.019f, s * 0.019f, s * 0.962f, s * 0.89f, s * 0.21f), WHITE.withAlpha(0.45f), s * 0.028f)
}

/** Bekleyen parçaların altındaki plaka; hareketli arka plan parçalara karışmasın diye tahtayla aynı renktedir. */
fun TileArt.tray(theme: Theme, width: Float, height: Float, cell: Float): Texture? {
    val ground = theme.ground.firstOrNull() ?: return null
    val (radius, rim, line) = when (theme.id) {
        Theme.ID.KARTAL -> Triple(8f, MascotArt.ink, 4f)
        Theme.ID.KANARYA -> Triple(26f, WHITE, 4f)
        Theme.ID.FIRTINA -> Triple(20f, theme.accent.withAlpha(0.7f), 2.5f)
        else -> Triple(16f, theme.accent.withAlpha(0.8f), 2.5f)
    }
    val unit = cell / 44
    return Drawing.texture(width, height) { canvas ->
        val inset = line * unit / 2
        val plate = roundedRect(inset, inset, width - inset * 2, height - inset * 2, radius * unit)
        canvas.fill(plate, ground)
        canvas.stroke(plate, rim, line * unit)
    }
}

internal fun boardAslan(canvas: Canvas, board: BoardShape, theme: Theme) {
    canvas.fill(board.frame(10f, 16f), Drawing.linear(hexes(0xFDB913, 0xC8102E, 0xFDB913), 0f, 0f, board.side, board.side))
    canvas.fill(board.frame(6f, 12f), hex(0x0B0406))
    board.cells(inset = 1.5f, radius = 7f) { path, point -> canvas.fill(path, theme.ground[point.col % 2]) }
}

internal fun boardKartal(canvas: Canvas, board: BoardShape, theme: Theme) {
    canvas.fill(board.frame(10f, 8f, dy = 6f), hex(0x17171A, 0.2f))
    canvas.fill(board.frame(10f, 8f), hex(0x17171A))
    canvas.fill(board.frame(5f, 4f), hex(0x7C818F))
    board.cells(inset = 1f, radius = 1f) { path, point -> canvas.fill(path, theme.ground[(point.row + point.col) % 2]) }
}

internal fun boardKanarya(canvas: Canvas, board: BoardShape, theme: Theme) {
    canvas.fill(board.frame(10f, 26f, dy = 6f), hex(0xB57A00, 0.33f))
    canvas.fill(board.frame(10f, 26f), WHITE)
    canvas.fill(board.frame(5f, 21f), hex(0x071740))
    board.cells(inset = 2f, radius = 13f) { path, point -> canvas.fill(path, theme.ground[point.col % 2]) }
}

internal fun boardFirtina(canvas: Canvas, board: BoardShape, theme: Theme) {
    canvas.fill(board.frame(10f, 20f), Drawing.linear(hexes(0xB0264D, 0x3FB4E8), 0f, 0f, 0f, board.side))
    canvas.fill(board.frame(6f, 16f), hex(0x070F1C))
    board.cells(inset = 2f, radius = 9f) { path, point ->
        canvas.fill(path, theme.ground[0].mixedWith(theme.ground[1], point.row / 7f))
    }
}
