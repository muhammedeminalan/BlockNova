// Aslan, Kartal, Kanarya ve Fırtına'nın arka planı: tribün, dağlar, güneş ve deniz. iOS: UI/Theme/FanScenery.swift
//
// Ölçüler 390 dp genişliğe göre yazıldı ve ekran genişliğiyle orantılı büyür.
// Alttaki parçalar ekranın altına, üsttekiler üstüne bağlıdır; boy uzayınca araları açılır.

package com.eminalan.blocknova.ui.theme

import android.graphics.Canvas
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Drawing.roundedRect
import com.eminalan.blocknova.engine.Node
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.Texture
import com.eminalan.blocknova.engine.at
import com.eminalan.blocknova.engine.dot
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.engine.polygon
import com.eminalan.blocknova.engine.rect
import com.eminalan.blocknova.engine.stroke
import com.eminalan.blocknova.engine.withAlpha
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin
import kotlin.random.Random

class FanScenery(theme: Theme, private val width: Float, private val height: Float) : Node() {
    private val movers = mutableListOf<(time: Float, dt: Float, pulse: Float) -> Unit>()

    /** 390 dp'lik tasarımdaki 1 birim. */
    private val u = width / 390

    init {
        z = 1f
        when (theme.id) {
            Theme.ID.NOVA, Theme.ID.JOLE, Theme.ID.KRISTAL -> Unit
            Theme.ID.ASLAN -> buildStadium()
            Theme.ID.KARTAL -> buildFeathers()
            Theme.ID.KANARYA -> buildSun()
            Theme.ID.FIRTINA -> buildStorm()
        }
    }

    /** `pulse`: çizgi kırılınca 1'e yaklaşır, sonra söner. */
    fun advance(time: Float, dt: Float, pulse: Float) = movers.forEach { it(time, dt, pulse) }

    private fun add(texture: Texture, width: Float, height: Float, x: Float = 0f, y: Float = 0f, z: Float = 0f): SpriteNode {
        val node = SpriteNode(texture, width, height)
        node.moveTo(x, y)
        node.z = z
        addChild(node)
        return node
    }

    private fun randomX() = Random.between(0f, width)
    private fun randomY() = Random.between(0f, height)
    private fun randomDepth() = Random.between(0.3f, 1f)
    private fun randomPhase() = Random.between(0f, 2 * PI.toFloat())

    // Aslan: meşaleli gece maçı

    private fun buildStadium() {
        val beam = Drawing.texture(190f, 560f, scale = 1f) { canvas ->
            val cone = Drawing.polygon(listOf(87f to 0f, 103f to 0f, 190f to 560f, 0f to 560f))
            canvas.fill(cone, Drawing.linear(listOf(hex(0xFFD98A, 0.19f), hex(0xFFD98A, 0f)), 0f, 0f, 0f, 560f))
        }
        for ((x, angle) in listOf(40f to 0.5f, 350f to -0.5f, 195f to 0f)) {
            val node = add(beam, 190 * u, 560 * u, x * u, height + 30 * u)
            node.anchorY = 1f
            node.isAdditive = true
            movers += { time, _, _ -> node.rotation = -(angle + sin(time * 0.5f + x) * 0.08f) }
        }

        val flare = Drawing.texture(200f, 200f, scale = 1f) {
            val glow = listOf(hex(0xFF7A1C, 0.6f), hex(0xFF3A1C, 0.2f), hex(0xFF3A1C, 0f))
            it.fill(Drawing.oval(0f, 0f, 200f, 200f), Drawing.radial(glow, 100f, 100f, 100f))
        }
        for ((x, phase) in listOf(24f to 0f, 366f to 2f)) {
            val node = add(flare, 380 * u, 380 * u, x * u, 44 * u, z = 1f)
            node.isAdditive = true
            movers += { time, _, pulse -> node.setScale(1 + 0.12f * sin(time * 11 + phase) + 0.08f * sin(time * 17 + phase) + pulse) }
        }

        val ember = Drawing.texture(6f, 6f) { it.dot(3f, 3f, 2.6f, hex(0xFFC04A)) }
        repeat(26) {
            val depth = randomDepth()
            val startX = randomX()
            val startY = randomY()
            val phase = randomPhase()
            val node = add(ember, 3.8f * depth * u, 3.8f * depth * u, z = 1f)
            movers += { time, _, _ ->
                val y = (startY + time * 42 * depth * u) % height
                node.moveTo(startX + sin(time + phase) * 14 * u, y)
                node.alpha = 0.7f * depth * (1 - y / height)
            }
        }

        hexes(0x5E0818, 0x430511, 0x2B030B).forEachIndexed { row, color ->
            val fan = Drawing.texture(26f, 58f) {
                it.dot(13f, 10f, 9f, color)
                it.fill(roundedRect(0f, 18f, 26f, 40f, 10f), color)
            }
            repeat(15) { seat ->
                val x = seat * 28f + row % 2 * 14 - 4
                val y = 17f - row * 17
                val phase = seat * 1.7f + row
                val node = add(fan, 26 * u, 58 * u, x * u, y * u, z = 2f + row)
                movers += { time, _, pulse -> node.y = (y + abs(sin(time * 2.4f + phase)) * (4 + pulse * 10)) * u }
            }
        }
    }

    // Kartal: karlı dağlar, süzülen tüyler

    private fun buildFeathers() {
        val feathers = listOf(WHITE, hex(0x3B3C43)).map { color ->
            Drawing.texture(40f, 80f) { canvas ->
                canvas.at(20f, 38f) { MascotArt.feather(canvas, 36f, color, edge = MascotArt.ink.withAlpha(0.33f)) }
            }
        }
        repeat(9) { index ->
            val depth = randomDepth()
            val startX = randomX()
            val startY = randomY()
            val phase = randomPhase()
            val scale = (13 * depth + 5) / 36 * u
            val node = add(feathers[index % 2], 40 * scale, 80 * scale)
            node.alpha = 0.55f * depth
            movers += { time, _, _ ->
                val fallen = (startY + time * 24 * depth * u) % (height + 60)
                node.moveTo(startX + sin(time * 0.8f + phase) * 34 * u, height + 30 - fallen)
                node.rotation = -(sin(time * 0.8f + phase) * 0.9f + 1.2f)
            }
        }
    }

    // Kanarya: güneş, flamalar, kuşlar

    private fun buildSun() {
        // Işınların ucu ekranın dışında kalmalı.
        val reach = height * 2.1f
        val rays = add(
            Drawing.texture(1000f, 1000f, scale = 1f) { drawRays(it, 500f, count = 14, color = WHITE) },
            reach, reach, width / 2, height - 125 * u,
        )
        movers += { time, _, pulse ->
            rays.rotation = -time * 0.06f
            rays.alpha = 0.24f + pulse * 0.3f
        }

        val stand = SpriteNode(MascotArt.navy, width, 44 * u)
        stand.anchorX = 0f
        stand.anchorY = 0f
        stand.z = 1f
        addChild(stand)
        val pennants = listOf(hex(0xFFE100), WHITE).map { color ->
            Drawing.texture(31f, 24f) { it.polygon(color, 0 to 0, 31 to 0, 15.5f to 24) }
        }
        repeat(13) { index ->
            val node = add(pennants[index % 2], 31 * u, 24 * u, (index * 31 + 9.5f) * u, z = 2f)
            movers += { time, _, _ -> node.y = (34 + sin(time * 2 + index) * 2) * u }
        }

        val art = BirdArt(hex(0xFFFBE0))
        repeat(3) { index ->
            val depth = randomDepth()
            val start = index * 150 * u
            val bird = art.makeBird((6 + depth * 3) * u)
            bird.y = height - (40 + depth * 22) * u
            bird.alpha = 0.8f
            bird.z = 1f
            addChild(bird)
            movers += { time, _, _ -> bird.x = (start + time * 30 * depth * u) % (width + 80) - 40 }
        }
    }

    // Fırtına: bulut, yağmur, dalga, şimşek

    private fun buildStorm() {
        if (!reducesMotion) {
            val flash = SpriteNode(hex(0xBEE8FF), width, height)
            flash.moveTo(width / 2, height / 2)
            addChild(flash)
            movers += { _, _, pulse -> flash.alpha = pulse * 0.3f }
        }

        val clouds = hexes(0x2A0A1C, 0x38122A, 0x471A35).map { color ->
            Drawing.texture(156f, 90f) { canvas ->
                canvas.dot(24f, 50f, 24f, color)
                canvas.dot(62f, 36f, 34f, color)
                canvas.dot(102f, 48f, 26f, color)
                canvas.dot(134f, 54f, 16f, color)
            }
        }
        repeat(5) { index ->
            val start = index * 113 * u
            val speed = (5 + index * 2) * u
            val node = add(clouds[index % 3], 156 * u, 90 * u, y = height - (26 + index % 3 * 24) * u, z = 1f)
            node.alpha = 0.82f
            movers += { time, _, _ -> node.x = (start + time * speed) % (width + 220 * u) - 110 * u }
        }

        val drop = Drawing.texture(6f, 22f) { canvas ->
            canvas.stroke(
                Drawing.path {
                    moveTo(4.5f, 1f)
                    lineTo(1f, 21f)
                },
                hex(0xCDEAFF), 1.2f,
            )
        }
        repeat(60) {
            val depth = randomDepth()
            val node = add(drop, 6 * u, 22 * depth * u, randomX(), randomY(), z = 1f)
            node.alpha = 0.2f
            movers += { _, dt, _ ->
                node.y -= 620 * depth * u * dt
                node.x -= 90 * depth * u * dt
                if (node.y < -20) node.y += height + 40
                if (node.x < 0) node.x += width
            }
        }

        val length = 240f
        val waves = listOf(Triple(208f, 0x1C5F92, 42f), Triple(144f, 0x174F7F, -52f), Triple(72f, 0x7A1230, 66f), Triple(62f, 0x103F69, 66f))
        waves.forEachIndexed { index, (top, color, speed) ->
            val depth = top + 16
            val texture = Drawing.texture(390 + length, depth, scale = 2f) { canvas ->
                canvas.at(0f, 14f) {
                    MascotArt.water(canvas, 390 + length, depth, length, height = 9f, hex(color), phase = if (index < 2) index * 2f else 4f)
                }
            }
            val node = add(texture, (390 + length) * u, depth * u, z = 2f + index)
            node.anchorX = 0f
            node.anchorY = 0f
            movers += { time, _, _ ->
                val shift = time * speed % length
                node.x = (if (speed > 0) shift - length else shift) * u
            }
        }
    }

    companion object {
        /** Sabit zemin; renk geçişinin üstüne çizilir. Koordinatlar y aşağıdır. */
        fun drawBase(canvas: Canvas, theme: Theme, w: Float, h: Float) {
            val u = w / 390
            when (theme.id) {
                Theme.ID.NOVA, Theme.ID.JOLE, Theme.ID.KRISTAL, Theme.ID.ASLAN, Theme.ID.FIRTINA -> Unit
                Theme.ID.KARTAL -> {
                    canvas.at(w / 2, h / 2, angle = -0.32f) {
                        for (index in -7..7) {
                            val color = if (index % 2 == 0) MascotArt.ink.withAlpha(0.04f) else WHITE.withAlpha(0.44f)
                            canvas.rect(index * 64 * u, -h, 64 * u, h * 2, color)
                        }
                    }
                    fun ridge(color: Int, vararg points: Pair<Int, Int>) =
                        canvas.fill(Drawing.polygon(points.map { (x, y) -> x * u to h - (844 - y) * u }), color)
                    ridge(hex(0xAEB1BC), 0 to 760, 70 to 690, 130 to 735, 215 to 660, 290 to 730, 340 to 700, 390 to 745, 390 to 844, 0 to 844)
                    ridge(WHITE.withAlpha(0.8f), 215 to 660, 190 to 683, 212 to 678, 228 to 690, 246 to 688)
                    ridge(WHITE.withAlpha(0.8f), 70 to 690, 50 to 710, 70 to 706, 90 to 706)
                    ridge(hex(0x7F828E), 0 to 800, 90 to 752, 180 to 800, 260 to 765, 390 to 812, 390 to 844, 0 to 844)
                }
                Theme.ID.KANARYA -> for (index in 0..6 step 2) canvas.rect(index * w / 7, 0f, w / 7, h, WHITE.withAlpha(0.19f))
            }
        }
    }
}
