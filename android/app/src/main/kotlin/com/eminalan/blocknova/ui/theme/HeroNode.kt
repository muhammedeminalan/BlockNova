// Ana ekranın ortasındaki canlandırma: Nova'da yıldız ve yörüngesi, Jöle'de zıplayan bloklar,
// Kristal'de taşlar, diğerlerinde maskot. iOS: UI/Theme/HeroNode.swift

package com.eminalan.blocknova.ui.theme

import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Node
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.engine.stroke
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.sin

class HeroNode(private val theme: Theme) : Node() {
    private var time = 0f

    /** Geçen süreye göre parçaların yerini hesaplar. */
    private val move: (Float) -> Unit = when (theme.id) {
        Theme.ID.NOVA -> buildNova()
        Theme.ID.JOLE -> buildJole()
        Theme.ID.KRISTAL -> buildKristal()
        Theme.ID.ASLAN, Theme.ID.KARTAL, Theme.ID.KANARYA, Theme.ID.FIRTINA -> buildMascot()
    }

    init {
        advance(0f)
    }

    fun advance(dt: Float) {
        time += dt
        move(time)
    }

    private fun block(color: Int, side: Float, z: Float = 0f): SpriteNode {
        val block = SpriteNode(TileArt.texture(theme, color, side))
        block.z = z
        addChild(block)
        return block
    }

    private fun buildNova(): (Float) -> Unit {
        val glow = SpriteNode(Drawing.texture(340f, 340f, scale = 1f) {
            it.fill(Drawing.radial(listOf(hex(0xFFF3D6), hex(0xFF8A4A, 0.5f), hex(0xFF4F86, 0f)), 170f, 170f, 170f))
        })
        val star = SpriteNode(Drawing.texture(140f, 140f) { it.fill(Drawing.star(70f, 70f, 69f), hex(0xFFFAF0)) })
        addChild(glow)
        addChild(star)
        val blocks = List(9) { block(it % theme.palette.size, 40f + it % 3 * 8) }
        return { time ->
            glow.setScale(1 + 0.05f * sin(time * 2))
            star.setScale(0.94f + 0.07f * sin(time * 3))
            blocks.forEachIndexed { index, block ->
                val angle = time * 0.35f + index * 2 * PI.toFloat() / blocks.size
                val radius = 126f + index % 3 * 12
                block.moveTo(cos(angle) * radius, sin(angle) * radius * 0.85f)
                block.rotation = angle
            }
        }
    }

    private fun buildJole(): (Float) -> Unit {
        val dark = hex(0x2A1A4D)
        val smile = Drawing.texture(40f, 40f) { canvas ->
            canvas.stroke(Drawing.path { addArc(12f, 16f, 28f, 32f, 11.5f, 157f) }, dark, 3f)
        }
        val eye = Drawing.texture(10f, 13f) { it.fill(Drawing.oval(0f, 0f, 10f, 13f), dark) }
        class Jelly(val col: Float, val row: Int, val block: SpriteNode, val eyes: List<SpriteNode>)

        val stack = listOf(Triple(0f, 0, 0), Triple(1f, 0, 4), Triple(2f, 0, 2), Triple(0.5f, 1, 6), Triple(1.5f, 1, 3), Triple(1f, 2, 1))
        val jellies = stack.map { (col, row, color) ->
            val block = block(color, 78f)
            block.addChild(SpriteNode(smile).also { it.y = -4f })
            val eyes = listOf(-13f, 13f).map { x -> SpriteNode(eye).also { it.moveTo(x, 2f) } }
            eyes.forEach(block::addChild)
            Jelly(col, row, block, eyes)
        }
        return { time ->
            jellies.forEachIndexed { index, jelly ->
                val bounce = abs(sin(time * 2.6f + index * 0.5f))
                jelly.block.moveTo((jelly.col - 1) * 82, -90f + jelly.row * 76 + bounce * 12)
                jelly.block.scaleX = 1 + 0.06f * (1 - bounce)
                jelly.block.scaleY = 1 - 0.07f * (1 - bounce)
                val blinks = sin(time * 1.3f + index * 2) > 0.97f
                for (node in jelly.eyes) node.scaleY = if (blinks) 0.15f else 1f
            }
        }
    }

    private fun buildKristal(): (Float) -> Unit {
        val rays = SpriteNode(Drawing.texture(660f, 660f, scale = 1f) { drawRays(it, 330f, count = 14, color = hex(0xFFDF9D)) })
        rays.alpha = 0.11f
        rays.z = -1f
        addChild(rays)
        val star = Drawing.texture(64f, 64f) { it.fill(Drawing.star(32f, 32f, 31f), WHITE) }
        class Gem(val x: Float, val y: Float, val side: Float, val block: SpriteNode, val glint: SpriteNode)

        val gems = listOf(
            listOf(0, 0, 120, 0), listOf(-98, -34, 74, 4), listOf(98, -34, 74, 3),
            listOf(-62, 84, 62, 2), listOf(64, 84, 62, 5), listOf(0, -108, 66, 6),
        ).mapIndexed { index, (x, y, side, color) ->
            val glint = SpriteNode(star, side * 0.48f, side * 0.48f)
            glint.z = 10f
            addChild(glint)
            Gem(x.toFloat(), y.toFloat(), side.toFloat(), block(color, side.toFloat(), z = index.toFloat()), glint)
        }
        return { time ->
            rays.rotation = -time * 0.12f
            gems.forEachIndexed { index, gem ->
                val y = gem.y + sin(time * 1.4f + index) * 5
                gem.block.moveTo(gem.x, y)
                gem.block.rotation = if (index == 0) 0f else if (index % 2 == 0) 0.27f else -0.27f
                val phase = (time * 0.6f + index * 0.37f) % 1
                gem.glint.moveTo(gem.x - gem.side * 0.22f, y + gem.side * 0.22f)
                gem.glint.setScale(if (phase < 0.25f) max(0.01f, sin(phase * 4 * PI.toFloat())) else 0.01f)
            }
        }
    }

    private fun buildMascot(): (Float) -> Unit {
        val companions = listOf(Triple(-138f, 92f, 0), Triple(140f, 84f, 3), Triple(-146f, -66f, 1), Triple(146f, -74f, 5))
            .map { (x, y, color) -> Triple(x, y, block(color, 44f)) }
        val mascot = MascotNode(theme)
        mascot.z = 1f
        addChild(mascot)
        return { time ->
            companions.forEachIndexed { index, (x, y, block) ->
                block.moveTo(x, y - sin(time * 1.7f + index * 1.6f) * 8)
                block.rotation = -sin(time + index) * 0.22f
            }
            mascot.advance(time)
        }
    }

    companion object {
        /** Çizimin tasarlandığı alan; ekrana göre ölçeklenir. */
        const val DESIGN_WIDTH = 370f
        const val DESIGN_HEIGHT = 320f
    }
}
