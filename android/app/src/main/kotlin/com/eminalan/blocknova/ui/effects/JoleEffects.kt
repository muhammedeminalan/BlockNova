// Jöle: bloklar şaşırır, ezilip esner ve damlalara ayrılır; komşular sallanır.

package com.eminalan.blocknova.ui.effects

import com.eminalan.blocknova.engine.Action
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.mixedWith
import com.eminalan.blocknova.game.GridPoint
import com.eminalan.blocknova.ui.effects.ParticleField.Look
import com.eminalan.blocknova.ui.effects.ParticleField.Motion
import com.eminalan.blocknova.ui.theme.WHITE
import com.eminalan.blocknova.ui.theme.between
import kotlin.math.PI
import kotlin.random.Random

internal fun ClearEffects.squash(sprite: SpriteNode, duration: Float): Action {
    val half = metrics.tile / 2
    return Action.sequence(
        Action.run { sprite.addChild(SpriteNode(textures.surprisedFace)) },
        // Alt kenar yerinde kalsın diye ölçekle birlikte merkez de kayar.
        Action.group(Action.scaleTo(1.24f, 0.7f, duration * 0.4f), Action.moveBy(0f, -half * 0.3f, duration * 0.4f)),
        Action.group(Action.scaleTo(1.3f, 1.32f, duration * 0.6f), Action.moveBy(0f, half * 0.62f, duration * 0.6f)),
    )
}

internal fun ClearEffects.pop(point: GridPoint, x: Float, y: Float, color: Int, lineCount: Int) {
    ring(x, y, from = 14f, to = 36f, WHITE, duration = 0.28f)
    repeat(8) { index ->
        val tone = if (index % 3 == 0) color.mixedWith(WHITE, 0.5f) else color
        val (dx, dy) = randomVelocity(70f, 210f + lineCount * 30)
        particles.emit(
            sprite(art.droplet, scaled(6f, 17f), tone, x, y),
            Motion(dx, dy + 110 * unit, gravity = 720 * unit, life = Random.between(0.5f, 0.9f), look = Look.SHRINK),
        )
    }
    board.wobble(point)
}

internal fun ClearEffects.confettiRain(colors: List<Int> = theme.palette) = repeat(70) {
    val strip = sprite(art.confetti, 1f, colors.random(), Random.between(-halfWidth, halfWidth), screenTop + Random.between(10f, 160f))
    strip.width = scaled(10f, 18f)
    strip.height = strip.width / 2
    strip.rotation = Random.between(0f, 2 * PI.toFloat())
    particles.emit(
        strip,
        Motion(
            scaled(-30f, 30f), -scaled(120f, 260f),
            gravity = 160 * unit, spin = Random.between(-8f, 8f), life = Random.between(1.2f, 2f),
        ),
    )
}
