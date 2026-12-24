// Aslan: pençe satırı boydan boya yırtar, bloklar ikiye ayrılır. Kombo olunca tribünde meşale yanar.

package com.eminalan.blocknova.ui.effects

import com.eminalan.blocknova.engine.Action
import com.eminalan.blocknova.engine.Easing
import com.eminalan.blocknova.engine.Node
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.game.BlockShapeType
import com.eminalan.blocknova.game.CompletedLines
import com.eminalan.blocknova.ui.effects.ParticleField.Look
import com.eminalan.blocknova.ui.effects.ParticleField.Motion
import com.eminalan.blocknova.ui.theme.between
import com.eminalan.blocknova.ui.theme.hexes
import kotlin.random.Random

internal fun ClearEffects.slash(lines: CompletedLines) {
    val length = metrics.boardSide + 24 * unit
    for (lane in lanes(lines)) {
        val paw = Node()
        paw.moveTo(lane.x, lane.y)
        paw.rotation = lane.rotation
        particles.addChild(paw)
        for (offset in listOf(-12f, 0f, 12f)) {
            val claw = SpriteNode(art.claw, length, 34 * unit)
            claw.anchorX = 0f
            claw.moveTo(-length / 2, offset * unit)
            claw.isAdditive = true
            claw.scaleX = 0.01f
            paw.addChild(claw)
            claw.run(Action.scaleTo(1f, 1f, 0.2f, Easing.OUT))
        }
        paw.run(Action.sequence(Action.wait(0.2f), Action.fadeOut(0.3f), Action.removeFromParent()))
    }
}

internal fun ClearEffects.tear(sprite: SpriteNode, type: BlockShapeType, duration: Float): Action {
    val marks = SpriteNode(textures.clawMarks)
    marks.alpha = 0f
    marks.z = 0.2f
    sprite.addChild(marks)
    return Action.sequence(
        Action.run { marks.run(Action.fadeIn(duration * 0.3f)) },
        Action.wait(duration * 0.45f),
        Action.run {
            // Blok yerini iki yarısına bırakır.
            sprite.texture = null
            textures.halves(type).forEachIndexed { index, texture ->
                val side = if (index == 0) -1f else 1f
                val half = SpriteNode(texture)
                sprite.addChild(half)
                half.run(
                    Action.group(
                        Action.moveBy(side * 9 * unit, -4 * unit, duration * 0.55f), Action.rotateBy(-side * 0.22f, duration * 0.55f),
                    ),
                )
            }
        },
        Action.wait(duration * 0.55f),
    )
}

internal fun ClearEffects.throwHalves(x: Float, y: Float, type: BlockShapeType, lineCount: Int) {
    textures.halves(type).forEachIndexed { index, texture ->
        val side = if (index == 0) -1f else 1f
        val half = SpriteNode(texture)
        half.moveTo(x + side * 9 * unit, y - 4 * unit)
        half.rotation = -side * 0.22f
        particles.emit(
            half,
            Motion(
                side * scaled(60f, 150f), scaled(70f, 190f),
                gravity = 820 * unit, spin = -side * Random.between(3f, 9f), life = Random.between(0.6f, 0.9f),
            ),
        )
    }
    val sparks = hexes(0xFFD862, 0xFF8A1C, 0xFFF3D6)
    repeat(5) {
        val (dx, dy) = randomVelocity(90f, 240f + lineCount * 40)
        particles.emit(
            sprite(art.spark, scaled(5f, 10f), sparks.random(), x, y, isAdditive = true),
            Motion(dx, dy + 40 * unit, gravity = 260 * unit, drag = 2f, life = Random.between(0.4f, 0.8f), look = Look.STREAK),
        )
    }
}

internal fun ClearEffects.lightFlares(lineCount: Int) {
    flash(hex(0xFF7A1C), alpha = 0.3f)
    val smoke = hexes(0xFDB913, 0xE4002B, 0xFF8A1C)
    for (side in listOf(-1f, 1f)) repeat(10 + lineCount * 7) {
        particles.emit(
            sprite(art.spark, scaled(32f, 68f), smoke.random(), side * (halfWidth - 26 * unit), screenBottom + 34 * unit),
            Motion(
                -side * scaled(0f, 120f), scaled(160f, 460f),
                drag = 1.1f, life = Random.between(0.9f, 1.7f), delay = Random.between(0f, 0.5f), look = Look.SMOKE,
            ),
        )
    }
}
