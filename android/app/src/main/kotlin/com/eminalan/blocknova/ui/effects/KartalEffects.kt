// Kartal: rüzgâr satırı süpürür, bloklar tüye dönüşür. Kombo olunca kartal ekranın üstünden geçer.

package com.eminalan.blocknova.ui.effects

import com.eminalan.blocknova.engine.Action
import com.eminalan.blocknova.engine.Easing
import com.eminalan.blocknova.engine.Node
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.game.CompletedLines
import com.eminalan.blocknova.ui.effects.ParticleField.Motion
import com.eminalan.blocknova.ui.theme.between
import kotlin.math.PI
import kotlin.math.atan2
import kotlin.random.Random

internal fun ClearEffects.blowWind(lines: CompletedLines) {
    val reach = metrics.boardSide / 2 + 40 * unit
    for (lane in lanes(lines)) {
        val stream = Node()
        stream.moveTo(lane.x, lane.y)
        stream.rotation = lane.rotation
        particles.addChild(stream)
        repeat(6) { index ->
            val gust = SpriteNode(art.wind, scaled(70f, 150f), 16 * unit)
            gust.moveTo(-reach, scaled(-18f, 18f))
            gust.alpha = 0f
            stream.addChild(gust)
            gust.run(
                Action.sequence(
                    Action.wait(index * 0.03f), Action.fadeIn(0f),
                    Action.group(Action.moveToX(reach, 0.42f, Easing.OUT), Action.fadeOut(0.42f)),
                ),
            )
        }
        stream.run(Action.sequence(Action.wait(0.65f), Action.removeFromParent()))
    }
}

internal fun ClearEffects.blowAway(duration: Float): Action = Action.group(
    Action.scaleTo(0.65f, 0.25f, duration, Easing.IN),
    Action.moveBy(26 * unit, 10 * unit, duration, Easing.IN),
    Action.rotateBy(-0.5f, duration, Easing.IN),
    Action.fadeTo(0.6f, duration, Easing.IN),
)

internal fun ClearEffects.scatterFeathers(x: Float, y: Float, color: Int, lineCount: Int) = repeat(3) { index ->
    val tone = if (index == 0) theme.palette.take(2).random() else color
    particles.emit(
        feather(tone, scaled(9f, 16f), x + scaled(-12f, 12f), y + scaled(-12f, 12f)),
        Motion(
            scaled(-30f, 170f + lineCount * 30), scaled(30f, 170f),
            gravity = 150 * unit, drag = 1.9f, spin = Random.between(-3f, 3f), life = Random.between(1f, 1.8f),
        ),
    )
}

private fun ClearEffects.feather(color: Int, length: Float, x: Float, y: Float): SpriteNode {
    val texture = art.feather(color)
    val scale = length / 28
    val node = SpriteNode(texture, texture.width * scale, texture.height * scale)
    node.moveTo(x, y)
    node.rotation = Random.between(0f, 2 * PI.toFloat())
    return node
}

internal fun ClearEffects.flyEagle(lineCount: Int) {
    val eagle = SpriteNode(art.eagleBody)
    art.eagleWings.forEachIndexed { index, texture ->
        val side = if (index == 0) -1f else 1f
        val wing = SpriteNode(texture)
        wing.z = -0.1f
        eagle.addChild(wing)
        fun beat(angle: Float, scaleY: Float) =
            Action.group(Action.rotateTo(angle, 0.28f, Easing.IN_OUT), Action.scaleTo(1f, scaleY, 0.28f, Easing.IN_OUT))
        wing.run(Action.repeatForever(Action.sequence(beat(-side * 0.18f, 0.84f), beat(side * 0.18f, 1f))))
    }
    // Baş yukarı çizili; uçtuğu yöne döner.
    val startX = -halfWidth - 150 * unit
    val startY = -170 * unit
    val endX = halfWidth + 170 * unit
    val endY = 210 * unit
    eagle.moveTo(startX, startY)
    eagle.z = 1f
    eagle.rotation = atan2(endY - startY, endX - startX) - PI.toFloat() / 2
    eagle.setScale(unit)
    particles.addChild(eagle)
    eagle.run(Action.sequence(Action.moveTo(endX, endY, 1.15f), Action.removeFromParent()))

    repeat(10 + lineCount * 6) {
        val color = listOf(theme.palette[0], theme.palette[1], theme.accent).random()
        particles.emit(
            feather(color, scaled(9f, 18f), Random.between(-halfWidth, halfWidth), screenTop + scaled(-200f, 120f)),
            Motion(
                scaled(-20f, 60f), -scaled(40f, 140f),
                spin = Random.between(-2f, 2f), life = Random.between(1.2f, 2f), delay = Random.between(0.2f, 0.8f),
            ),
        )
    }
}
