// Fırtına: dalga satırı yutar, bloklar suya dönüşür. Kombo olunca şimşek çakar, hamsiler zıplar.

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
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.between
import kotlin.random.Random

internal fun ClearEffects.rollWave(lines: CompletedLines) {
    val reach = metrics.boardSide / 2
    for (lane in lanes(lines)) {
        val channel = Node()
        channel.moveTo(lane.x, lane.y)
        channel.rotation = lane.rotation
        particles.addChild(channel)
        val crest = SpriteNode(art.crest, 150 * unit, 72 * unit)
        crest.moveTo(-reach - 40 * unit, 6 * unit)
        channel.addChild(crest)
        crest.run(Action.group(Action.moveToX(reach, 0.6f), Action.sequence(Action.wait(0.4f), Action.fadeOut(0.2f))))
        channel.run(Action.sequence(Action.wait(0.62f), Action.removeFromParent()))
    }
}

/** Blok tabanı yerinde kalarak çöker. */
internal fun ClearEffects.melt(duration: Float): Action = Action.group(
    Action.scaleTo(1.16f, 0.12f, duration, Easing.IN), Action.moveBy(0f, -metrics.tile * 0.42f, duration, Easing.IN),
)

internal fun ClearEffects.splash(x: Float, y: Float, type: BlockShapeType, lineCount: Int) {
    val foam = hex(0xEAF6FC)
    val colors = listOfNotNull(theme.color(type), theme.secondColor(Theme.colorIndex(type)), foam)
    repeat(8) {
        particles.emit(
            sprite(art.droplet, scaled(5f, 14f), colors.random(), x + scaled(-14f, 14f), y - 8 * unit),
            Motion(
                scaled(-130f, 130f), scaled(80f, 330f + lineCount * 20),
                gravity = 880 * unit, life = Random.between(0.5f, 0.95f), look = Look.SHRINK,
            ),
        )
    }
    val ripple = sprite(art.ring, 72 * unit, foam, x, y - 12 * unit)
    ripple.scaleX = 0.2f
    ripple.scaleY = 0.07f
    particles.addChild(ripple)
    ripple.run(Action.sequence(Action.group(Action.scaleTo(1f, 0.34f, 0.4f), Action.fadeOut(0.4f)), Action.removeFromParent()))
}

internal fun ClearEffects.strikeLightning(lineCount: Int) {
    flash(hex(0xD8F1FF), alpha = 0.42f)
    repeat(lineCount) { index ->
        val bolt = SpriteNode(art.bolts[index % art.bolts.size])
        bolt.setScale(unit)
        bolt.anchorY = 1f
        bolt.moveTo(Random.between(-halfWidth, halfWidth) * 0.75f, screenTop + 10)
        bolt.z = -1f
        bolt.alpha = 0f
        particles.addChild(bolt)
        bolt.run(
            Action.sequence(
                Action.wait(index * 0.09f), Action.fadeIn(0.03f), Action.fadeTo(0.4f, 0.08f),
                Action.fadeIn(0.05f), Action.fadeOut(0.3f), Action.removeFromParent(),
            ),
        )
    }
    repeat(4 + lineCount * 3) { index ->
        val side = if (index % 2 == 0) 1f else -1f
        val scale = scaled(0.8f, 1.15f)
        val fish = SpriteNode(art.anchovy, art.anchovy.width * scale, art.anchovy.height * scale)
        fish.moveTo(-side * scaled(20f, 190f), screenBottom + scaled(40f, 110f))
        particles.emit(
            fish,
            Motion(
                side * scaled(70f, 170f), scaled(520f, 760f),
                gravity = 900 * unit, life = 1.6f, delay = Random.between(0f, 0.5f), look = Look.DART,
            ),
        )
    }
}
