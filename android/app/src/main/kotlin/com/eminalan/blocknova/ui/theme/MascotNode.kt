// Ana ekrandaki aslan, kartal, kanarya ve taka. Parçalar MascotArt'tan gelir, burada canlanır. iOS: UI/Theme/MascotNode.swift

package com.eminalan.blocknova.ui.theme

import android.graphics.Canvas
import com.eminalan.blocknova.engine.Action
import com.eminalan.blocknova.engine.CropNode
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Node
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.at
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.engine.withAlpha
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.sin

class MascotNode(theme: Theme) : Node() {
    private val movers = mutableListOf<(Float) -> Unit>()

    init {
        when (theme.id) {
            Theme.ID.NOVA, Theme.ID.JOLE, Theme.ID.KRISTAL -> Unit
            Theme.ID.ASLAN -> buildLion()
            Theme.ID.KARTAL -> buildEagle()
            Theme.ID.KANARYA -> buildCanary()
            Theme.ID.FIRTINA -> buildBoat()
        }
    }

    fun advance(time: Float) = movers.forEach { it(time) }

    /** Çizimin başlangıç noktası düğümün konumuna gelir; `x` ve `y` çizimdeki gibi y aşağıdır. */
    private fun part(side: Float, x: Float = 0f, y: Float = 0f, z: Float, parent: Node = this, draw: (Canvas) -> Unit): SpriteNode {
        val node = SpriteNode(Drawing.texture(side, side) { canvas -> canvas.at(side / 2, side / 2) { draw(canvas) } })
        node.moveTo(x, -y)
        node.z = z
        parent.addChild(node)
        return node
    }

    private fun addEyes(id: Theme.ID, x: Float, y: Float, radius: Float, z: Float, parent: Node = this) {
        for (side in listOf(-x, x)) {
            val eye = part(radius * 3, side, y, z, parent) { MascotArt.eye(it, radius, MascotArt.eyeColor(id)) }
            movers += { time -> eye.scaleY = if (sin(time * 1.2f) > 0.985f) 0.15f else 1f }
        }
    }

    private fun buildLion() {
        repeat(MascotArt.MANE_LAYERS) { layer ->
            val mane = part(260f, z = layer.toFloat()) { MascotArt.mane(it, layer) }
            movers += { time ->
                mane.setScale(1 + sin(time * 2) * 0.02f)
                mane.rotation = sin(time * 1.6f + layer * 1.3f) * 0.035f
            }
        }
        part(160f, z = 3f) { MascotArt.lionFace(it) }
        addEyes(Theme.ID.ASLAN, x = 28f, y = -14f, radius = 9f, z = 4f)
    }

    private fun buildEagle() {
        for (side in SIDES) {
            val wing = part(270f, side * 28, 22f, z = 0f) { MascotArt.eagleWing(it, side) }
            movers += { time -> wing.rotation = -side * (sin(time * 2.2f) * 0.16f - 0.06f) }
        }
        part(200f, z = 1f) { MascotArt.eagleBody(it) }
        addEyes(Theme.ID.KARTAL, x = 18.5f, y = -39f, radius = 8f, z = 2f)
    }

    private fun buildCanary() {
        // Sarı kuş sarı zeminde kaybolmasın.
        part(300f, z = 0f) { canvas ->
            val light = listOf(WHITE.withAlpha(0.93f), WHITE.withAlpha(0.6f), WHITE.withAlpha(0f))
            canvas.fill(Drawing.oval(-150f, -150f, 300f, 300f), Drawing.radial(light, 0f, 0f, 150f))
        }
        part(270f, z = 1f) { MascotArt.perch(it) }

        val bird = Node()
        bird.z = 2f
        addChild(bird)
        movers += { time -> bird.y = abs(sin(time * 2.6f)) * 7 }
        part(260f, z = 0f, parent = bird) { MascotArt.canaryTail(it) }
        for (side in SIDES) {
            val wing = part(170f, side * 62, 6f, z = 1f, parent = bird) { MascotArt.canaryWing(it, side) }
            movers += { time -> wing.rotation = -side * (0.25f - sin(time * 5.2f) * 0.28f) }
        }
        part(230f, z = 2f, parent = bird) { MascotArt.canaryBody(it) }
        val jaw = part(50f, z = 3f, parent = bird) { MascotArt.lowerBeak(it) }
        movers += { time -> jaw.y = -max(0f, sin(time * 4)) * 6 }
        part(50f, z = 4f, parent = bird) { MascotArt.upperBeak(it) }
        addEyes(Theme.ID.KANARYA, x = 31f, y = -20f, radius = 11f, z = 5f, parent = bird)

        for ((x, phase) in listOf(-122f to 0f, 118f to 0.5f)) {
            val note = part(50f, z = 8f) { MascotArt.musicNote(it) }
            movers += { time ->
                val progress = (time * 0.35f + phase) % 1
                note.alpha = sin(progress * PI.toFloat())
                note.moveTo(x + sin(progress * 9) * 7, 20 + progress * 70)
            }
        }
    }

    private fun buildBoat() {
        val boat = part(280f, z = 0f) { MascotArt.boat(it) }
        movers += { time ->
            boat.y = -8 - sin(time * 1.5f + 1) * 5
            boat.rotation = -sin(time * 1.5f) * 0.07f
        }

        // Su yalnızca bu elipsin içinde görünür.
        val sea = CropNode(Drawing.oval(-146f, -108f, 292f, 124f))
        sea.z = 1f
        addChild(sea)
        val length = 120f
        listOf(44f to 0x74D3F2, 56f to 0x3FB4E8, 74f to 0x1F6FB5).forEachIndexed { index, (y, color) ->
            val water = SpriteNode(Drawing.texture(300 + length, 100f) { canvas ->
                canvas.at(0f, 12f) {
                    MascotArt.water(canvas, 300 + length, depth = 88f, length, height = 7f, hex(color), phase = index * 2f)
                }
            })
            water.anchorX = 0f
            water.anchorY = 1f
            water.z = index.toFloat()
            sea.addChild(water)
            movers += { time ->
                val shift = time * 46 % length
                water.moveTo(-150 + if (index == 1) -shift else shift - length, 12 - y)
            }
        }
    }

    private companion object {
        val SIDES = listOf(-1f, 1f)
    }
}

/** Uçan küçük kanarya: gövde ve çırpan kanat ayrı dokudur. */
class BirdArt(color: Int) {
    private val body = Drawing.texture(REACH * 4, REACH * 4) { canvas ->
        canvas.at(REACH * 2, REACH * 2) { MascotArt.smallBird(canvas, REACH, color) }
    }
    private val wing = Drawing.texture(REACH * 4, REACH * 4) { canvas ->
        canvas.at(REACH * 2, REACH * 2) { MascotArt.smallWing(canvas, REACH) }
    }

    /** Sağa bakar; sola uçacaksa scaleX -1 yapılır. */
    fun makeBird(size: Float): SpriteNode {
        val bird = SpriteNode(body, size * 4, size * 4)
        val feathers = SpriteNode(wing, size * 4, size * 4)
        feathers.moveTo(-size * 0.1f, size * 0.2f)
        feathers.run(Action.repeatForever(Action.sequence(Action.rotateTo(0.9f, 0.11f), Action.rotateTo(-0.9f, 0.11f))))
        bird.addChild(feathers)
        return bird
    }

    private companion object {
        const val REACH = 12f
    }
}
