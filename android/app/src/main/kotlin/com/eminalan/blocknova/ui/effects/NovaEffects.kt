// Nova: satır beyaza kızışır, ışın geçer, bloklar süpernova gibi patlar; kıvılcımlar skora akar.

package com.eminalan.blocknova.ui.effects

import com.eminalan.blocknova.engine.Action
import com.eminalan.blocknova.engine.Easing
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.game.CompletedLines
import com.eminalan.blocknova.ui.effects.ParticleField.Look
import com.eminalan.blocknova.ui.effects.ParticleField.Motion
import com.eminalan.blocknova.ui.theme.WHITE
import com.eminalan.blocknova.ui.theme.between
import kotlin.random.Random

internal fun ClearEffects.ignite(sprite: SpriteNode, duration: Float): Action {
    val heat = SpriteNode(textures.highlight)
    heat.alpha = 0f
    sprite.addChild(heat)
    return Action.group(Action.scaleTo(1.16f, duration), Action.run { heat.run(Action.fadeIn(duration)) })
}

internal fun ClearEffects.supernova(x: Float, y: Float, color: Int, lineCount: Int) {
    ring(x, y, from = 6f, to = 30f + lineCount * 10, color, duration = 0.4f)
    repeat(6) { index ->
        val (dx, dy) = randomVelocity(80f, 220f + lineCount * 50)
        particles.emit(
            sprite(art.spark, scaled(5f, 10f), if (index % 2 == 0) WHITE else color, x, y, isAdditive = true),
            Motion(dx, dy, drag = 3f, life = Random.between(0.35f, 0.7f), look = Look.STREAK),
        )
    }
    val score = metrics.scoreX - metrics.boardCenterX to metrics.scoreY - metrics.boardCenterY
    repeat(2) {
        particles.emit(
            sprite(art.spark, 11 * unit, color, x, y, isAdditive = true),
            Motion(scaled(-160f, 160f), scaled(-160f, 60f), life = Random.between(0.65f, 0.95f), target = score),
        )
    }
}

internal fun ClearEffects.sendBeams(lines: CompletedLines) {
    for (lane in lanes(lines)) {
        val beam = sprite(art.spark, metrics.cell, hex(0xFFF3D6), lane.x, lane.y, isAdditive = true)
        beam.rotation = lane.rotation
        beam.alpha = 0.85f
        particles.addChild(beam)
        beam.run(
            Action.sequence(
                Action.group(
                    Action.resizeWidth(metrics.boardSide * 1.15f, 0.16f, Easing.OUT), Action.resizeHeight(2f, 0.42f), Action.fadeOut(0.42f),
                ),
                Action.removeFromParent(),
            ),
        )
    }
}

internal fun ClearEffects.shockwave() {
    ring(0f, 0f, from = 20f, to = 420f, hex(0xFFD9A0), duration = 0.8f, isWave = true)
    flash(hex(0xFFF1D9), alpha = 0.38f)
}
