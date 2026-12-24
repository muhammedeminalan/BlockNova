// Kristal: üstünden ışık geçer, taş çatlar, köşeli parçalara ayrılıp dökülür.

package com.eminalan.blocknova.ui.effects

import com.eminalan.blocknova.engine.Action
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.game.BlockShapeType
import com.eminalan.blocknova.ui.effects.ParticleField.Look
import com.eminalan.blocknova.ui.effects.ParticleField.Motion
import com.eminalan.blocknova.ui.theme.between
import com.eminalan.blocknova.ui.theme.reducesMotion
import kotlin.math.hypot
import kotlin.math.max
import kotlin.random.Random

internal fun ClearEffects.fracture(sprite: SpriteNode, duration: Float): Action {
    val gleam = SpriteNode(textures.highlight)
    gleam.color = hex(0xFFF0CD)
    gleam.isAdditive = true
    gleam.alpha = 0f
    val crack = SpriteNode(textures.crack)
    crack.setScale(0.1f)
    crack.isHidden = true
    sprite.addChild(gleam)
    sprite.addChild(crack)

    val homeX = sprite.x
    val homeY = sprite.y
    val jitter = if (reducesMotion) 0f else 1.6f * unit
    return Action.group(
        Action.custom(duration) { node, elapsed ->
            val reach = jitter * elapsed / duration
            node.moveTo(homeX + Random.between(-1f, 1f) * reach, homeY + Random.between(-1f, 1f) * reach)
        },
        Action.run {
            gleam.run(Action.sequence(Action.fadeTo(0.7f, duration * 0.25f), Action.fadeOut(duration * 0.25f)))
            crack.run(
                Action.sequence(
                    Action.wait(duration * 0.3f), Action.run { crack.isHidden = false }, Action.scaleTo(1f, duration * 0.45f),
                ),
            )
        },
    )
}

internal fun ClearEffects.shatter(x: Float, y: Float, type: BlockShapeType, lineCount: Int) {
    for (shard in textures.shards(type)) {
        val piece = SpriteNode(shard.texture)
        piece.moveTo(x + shard.dx, y + shard.dy)
        val distance = max(1f, hypot(shard.dx, shard.dy))
        val speed = Random.between(60f, 150f + lineCount * 25)
        particles.emit(
            piece,
            Motion(
                (shard.dx / distance * speed + Random.between(-25f, 25f)) * unit,
                (shard.dy / distance * speed + Random.between(50f, 150f)) * unit,
                gravity = 900 * unit, spin = Random.between(-9f, 9f), life = Random.between(0.75f, 1.15f),
            ),
        )
    }
    repeat(2) {
        particles.emit(
            sprite(art.glint, scaled(14f, 26f), x = x + scaled(-18f, 18f), y = y + scaled(-18f, 18f)),
            Motion(0f, 14 * unit, life = Random.between(0.4f, 0.8f), delay = Random.between(0f, 0.25f), look = Look.GLINT),
        )
    }
}

internal fun ClearEffects.coinFountain() = repeat(34) {
    particles.emit(
        sprite(art.coin, scaled(11f, 18f), x = 0f, y = 0f),
        Motion(
            scaled(-260f, 260f), scaled(80f, 430f),
            gravity = 620 * unit, spin = Random.between(6f, 13f), life = Random.between(1f, 1.6f), look = Look.COIN,
        ),
    )
}
