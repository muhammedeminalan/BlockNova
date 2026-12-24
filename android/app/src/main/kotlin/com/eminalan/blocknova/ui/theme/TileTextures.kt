// Sahnenin kullandığı dokular bir kez çizilip saklanır. iOS: UI/Theme/TileTextures.swift

package com.eminalan.blocknova.ui.theme

import android.graphics.RectF
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Texture
import com.eminalan.blocknova.engine.clipped
import com.eminalan.blocknova.engine.dot
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.engine.stroke
import com.eminalan.blocknova.engine.withAlpha
import com.eminalan.blocknova.game.BlockShapeType

class TileTextures(val theme: Theme, val tileSize: Float) {
    /** Kırılan taşın bir parçası; `dx` ve `dy` bloğun merkezine göredir (y yukarı). */
    class Shard(val texture: Texture, val dx: Float, val dy: Float)

    // Hepsi baştan çizilir ki ilk kırılmada kare düşmesin.
    private val tiles = theme.palette.indices.map { TileArt.texture(theme, it, tileSize) }
    private val shards = if (theme.id == Theme.ID.KRISTAL) theme.palette.indices.map(::makeShards) else emptyList()
    private val halves = if (theme.id == Theme.ID.ASLAN) theme.palette.indices.map(::makeHalves) else emptyList()

    fun tile(type: BlockShapeType): Texture = tiles[Theme.colorIndex(type)]

    fun shards(type: BlockShapeType): List<Shard> = shards[Theme.colorIndex(type)]

    /** Çapraz yırtılmış bloğun sol ve sağ yarısı; ikisi de tam blok boyundadır. */
    fun halves(type: BlockShapeType): List<Texture> = halves[Theme.colorIndex(type)]

    /** Bloğun üstüne binen beyaz parıltı; istenirse renklendirilir. */
    val highlight = Drawing.texture(tileSize, tileSize) { canvas ->
        val inset = tileSize * 0.045f
        val radius = when (theme.id) {
            Theme.ID.NOVA, Theme.ID.FIRTINA -> 0.22f
            Theme.ID.JOLE -> 0.32f
            Theme.ID.KRISTAL -> 0.14f
            Theme.ID.ASLAN -> 0.17f
            Theme.ID.KARTAL -> 0.09f
            Theme.ID.KANARYA -> 0.3f
        }
        val side = tileSize - inset * 2
        canvas.fill(Drawing.roundedRect(inset, inset, side, side, tileSize * radius), WHITE)
    }

    /** Jöle bloklar kırılırken şaşırır. */
    val surprisedFace by lazy {
        Drawing.texture(tileSize, tileSize) { canvas ->
            val s = tileSize
            val dark = hex(0x2A1A4D)
            fun circle(x: Float, y: Float, radius: Float, color: Int) = canvas.dot(s * (0.5f + x), s * (0.5f + y), s * radius, color)
            for (eye in listOf(-0.17f, 0.17f)) {
                circle(eye, -0.02f, 0.12f, WHITE)
                circle(eye, -0.03f, 0.06f, dark)
            }
            circle(0f, 0.22f, 0.075f, dark)
        }
    }

    // Aslan'ın pençesi

    private fun makeHalves(index: Int): List<Texture> {
        val s = tileSize
        return listOf(0f, s).map { edge ->
            Drawing.texture(s, s) { canvas ->
                val half = Drawing.polygon(listOf(edge to 0f, s * 0.6f to 0f, s * 0.4f to s, edge to s))
                canvas.clipped(half) { TileArt.draw(canvas, theme, index, s) }
            }
        }
    }

    val clawMarks by lazy {
        Drawing.texture(tileSize, tileSize) { canvas ->
            val s = tileSize
            for (x in listOf(0.32f, 0.57f, 0.82f)) {
                val mark = Drawing.polygon(
                    listOf(
                        s * (x + 0.08f) to s * 0.08f, s * (x - 0.07f) to s * 0.5f,
                        s * (x - 0.24f) to s * 0.94f, s * (x - 0.15f) to s * 0.48f,
                    ),
                )
                canvas.fill(mark, hex(0xFFE7A8), glow = s * 0.06f)
            }
        }
    }

    // Kristal kırığı

    val crack by lazy {
        Drawing.texture(tileSize, tileSize) { canvas ->
            val s = tileSize
            val (centerX, centerY) = CRACK_CENTER
            val path = Drawing.path {
                CRACK_EDGE.forEachIndexed { index, (x, y) ->
                    val bend = if (index % 2 == 0) 0.05f else -0.05f
                    moveTo(centerX * s, centerY * s)
                    lineTo((centerX + (x - centerX) * 0.55f + bend) * s, (centerY + (y - centerY) * 0.55f - bend) * s)
                    lineTo(x * s, y * s)
                }
            }
            canvas.stroke(path, hex(0xFFFDF5), maxOf(1.2f, s * 0.038f))
        }
    }

    private fun makeShards(index: Int): List<Shard> = CRACK_EDGE.indices.map { edge ->
        val side = tileSize
        val corners = listOf(CRACK_CENTER, CRACK_EDGE[edge], CRACK_EDGE[(edge + 1) % CRACK_EDGE.size])
            .map { (x, y) -> x * side to y * side }
        val wedge = Drawing.polygon(corners)
        val bounds = RectF(corners.minOf { it.first }, corners.minOf { it.second }, corners.maxOf { it.first }, corners.maxOf { it.second })
        bounds.inset(-1f, -1f)
        val texture = Drawing.texture(bounds.width(), bounds.height()) { canvas ->
            canvas.translate(-bounds.left, -bounds.top)
            canvas.clipped(wedge) { TileArt.draw(canvas, theme, index, side) }
            canvas.stroke(wedge, WHITE.withAlpha(0.69f), 1f)
        }
        Shard(texture, bounds.centerX() - side / 2, side / 2 - bounds.centerY())
    }

    private companion object {
        val CRACK_CENTER = 0.46f to 0.55f
        val CRACK_EDGE = listOf(
            0.95f to 0.42f, 0.88f to 0.9f, 0.5f to 0.95f, 0.12f to 0.86f, 0.05f to 0.48f, 0.16f to 0.1f, 0.46f to 0.05f, 0.84f to 0.13f,
        )
    }
}
