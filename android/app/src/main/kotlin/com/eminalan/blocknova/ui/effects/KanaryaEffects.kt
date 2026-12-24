// Kanarya: bloklar zıplar ve küçük kuşlara dönüşüp uçar. Kombo olunca serpantin yağar.

package com.eminalan.blocknova.ui.effects

import com.eminalan.blocknova.engine.Action
import com.eminalan.blocknova.engine.Easing
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.game.BlockShapeType
import com.eminalan.blocknova.game.CompletedLines
import com.eminalan.blocknova.ui.effects.ParticleField.Look
import com.eminalan.blocknova.ui.effects.ParticleField.Motion
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.between
import com.eminalan.blocknova.ui.theme.hexes
import kotlin.random.Random

internal fun ClearEffects.flashBand(lines: CompletedLines) {
    for (lane in lanes(lines)) {
        val band = sprite(art.confetti, metrics.cell, hex(0xFFFBD0), lane.x, lane.y)
        band.rotation = lane.rotation
        particles.addChild(band)
        band.run(
            Action.sequence(
                Action.group(Action.resizeWidth(metrics.boardSide, 0.2f, Easing.OUT), Action.resizeHeight(0f, 0.4f)),
                Action.removeFromParent(),
            ),
        )
    }
}

internal fun ClearEffects.hop(sprite: SpriteNode, duration: Float): Action {
    val wings = listOf(-1f, 1f).map { side ->
        val wing = SpriteNode(art.wing, 14 * unit, 30 * unit)
        wing.moveTo(side * metrics.tile * 0.5f, 4 * unit)
        wing.z = -0.1f
        wing.setScale(0.01f)
        sprite.addChild(wing)
        side to wing
    }
    return Action.sequence(
        Action.scaleTo(1.21f, 0.79f, duration * 0.3f),
        // Kanat, sırası gelen blokla birlikte açılır.
        Action.run {
            for ((side, wing) in wings) {
                wing.run(Action.scaleTo(1f, duration * 0.5f))
                wing.run(Action.repeatForever(Action.sequence(Action.rotateTo(-side * 1.2f, 0.05f), Action.rotateTo(side * 0.2f, 0.05f))))
            }
        },
        Action.group(
            Action.scaleTo(0.85f, 0.95f, duration * 0.7f, Easing.OUT), Action.moveBy(0f, 16 * unit, duration * 0.7f, Easing.OUT),
        ),
    )
}

internal fun ClearEffects.releaseBird(x: Float, y: Float, type: BlockShapeType) {
    val bird = art.birds[Theme.colorIndex(type) % 2].makeBird(scaled(8f, 12f))
    val speed = scaled(-120f, 120f)
    bird.moveTo(x, y + 16 * unit)
    bird.scaleX = if (speed < 0) -1f else 1f
    bird.rotation = if (speed < 0) -0.35f else 0.35f
    particles.emit(bird, Motion(speed, scaled(60f, 150f), gravity = -330 * unit, life = Random.between(0.95f, 1.5f)))

    val drops = hexes(0xFFE100, 0xFFFFFF, 0x6FB6FF)
    repeat(4) {
        val (dx, dy) = randomVelocity(60f, 170f)
        particles.emit(
            sprite(art.droplet, scaled(6f, 12f), drops.random(), x, y),
            Motion(dx, dy + 60 * unit, gravity = 420 * unit, life = Random.between(0.4f, 0.7f), look = Look.SHRINK),
        )
    }
}

internal fun ClearEffects.throwStreamers(lineCount: Int) {
    val colors = hexes(0x12389C, 0xFFFFFF, 0x2F6BFF, 0xFFE100)
    repeat(9 + lineCount * 3) {
        val ribbon = sprite(art.streamer, 40 * unit, colors.random(), Random.between(-halfWidth, halfWidth), screenTop + scaled(60f, 260f))
        ribbon.height = scaled(100f, 150f)
        particles.emit(
            ribbon,
            Motion(scaled(-20f, 20f), -scaled(300f, 470f), spin = Random.between(-0.3f, 0.3f), life = Random.between(1.5f, 2.2f)),
        )
    }
    // Sarı konfeti sarı zeminde görünmez.
    confettiRain(colors.dropLast(1))
}
