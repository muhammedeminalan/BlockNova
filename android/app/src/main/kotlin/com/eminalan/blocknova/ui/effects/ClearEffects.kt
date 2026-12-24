// Çizgi kırılma animasyonu. Yalnızca görseldir; oyunun durumunu değiştirmez. iOS: UI/Effects/ClearEffects.swift
//
// Kırılma, konan parçadan dışarı doğru dalga gibi yayılır.
// Nova: satır beyaza kızışır, ışın geçer, bloklar süpernova gibi patlar; kıvılcımlar skora akar.

package com.eminalan.blocknova.ui.effects

import com.eminalan.blocknova.engine.Action
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Easing
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.Texture
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.engine.stroke
import com.eminalan.blocknova.engine.withAlpha
import com.eminalan.blocknova.game.CompletedLines
import com.eminalan.blocknova.game.MoveOutcome
import com.eminalan.blocknova.ui.game.BoardNode
import com.eminalan.blocknova.ui.game.SceneMetrics
import com.eminalan.blocknova.ui.theme.BackdropNode
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.TileTextures
import com.eminalan.blocknova.ui.theme.WHITE
import com.eminalan.blocknova.ui.theme.between
import com.eminalan.blocknova.ui.theme.reducesMotion
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.random.Random

class ClearEffects(
    private val theme: Theme,
    private val metrics: SceneMetrics,
    private val textures: TileTextures,
    private val board: BoardNode,
    private val backdrop: BackdropNode,
) {
    /** Tahtayla aynı koordinatları kullanır ama onunla birlikte sarsılmaz. */
    val particles = ParticleField().apply { moveTo(metrics.boardCenterX, metrics.boardCenterY) }

    /** Hızlar ve boylar 44 dp'lik hücreye göre yazıldı; büyük ekranda orantılı büyür. */
    private val unit = metrics.cell / 44

    private val spark = Drawing.texture(32f, 32f) {
        it.fill(Drawing.radial(listOf(WHITE, WHITE.withAlpha(0.7f), WHITE.withAlpha(0f)), 16f, 16f, 16f))
    }
    private val ring = Drawing.texture(128f, 128f) { it.stroke(Drawing.oval(6f, 6f, 116f, 116f), WHITE, 8f) }

    /** Tüm tahtayı aşan şok dalgası; çok büyütüldüğü için çizgisi incedir. */
    private val wave = Drawing.texture(256f, 256f) {
        it.stroke(Drawing.oval(6f, 6f, 244f, 244f), WHITE.withAlpha(0.35f), 9f)
        it.stroke(Drawing.oval(6f, 6f, 244f, 244f), WHITE, 3f)
    }

    fun duration(outcome: MoveOutcome): Float = (delays(outcome).maxOrNull() ?: 0f) + DIE_DURATION + 0.25f

    fun play(outcome: MoveOutcome) {
        val count = outcome.lines.count
        val delays = delays(outcome)
        outcome.cleared.forEachIndexed { index, tile ->
            val sprite = board.detachTile(tile.point) ?: return@forEachIndexed
            sprite.run(
                Action.sequence(
                    Action.wait(delays[index]), ignite(sprite), Action.run { supernova(tile, count) }, Action.removeFromParent(),
                ),
            )
        }
        sendBeams(outcome.lines)
        particles.run(
            Action.sequence(
                Action.wait(0.3f),
                Action.run {
                    backdrop.react(count)
                    if (!reducesMotion) board.shake(count * 4 * unit)
                    if (count > 1 || outcome.didClearBoard) shockwave()
                },
            ),
        )
    }

    private fun delays(outcome: MoveOutcome): List<Float> {
        val row = outcome.placed.map { it.point.row }.average().toFloat()
        val col = outcome.placed.map { it.point.col }.average().toFloat()
        return outcome.cleared.map { hypot(it.point.row - row, it.point.col - col) * 0.035f }
    }

    private fun ignite(sprite: SpriteNode): Action {
        val heat = SpriteNode(textures.highlight)
        heat.alpha = 0f
        sprite.addChild(heat)
        return Action.group(Action.scaleTo(1.16f, DIE_DURATION), Action.run { heat.run(Action.fadeIn(DIE_DURATION)) })
    }

    private fun supernova(tile: MoveOutcome.Tile, lineCount: Int) {
        val x = metrics.cellX(tile.point.col)
        val y = metrics.cellY(tile.point.row)
        val color = theme.color(tile.type)
        ring(ring, x, y, from = 6f, to = 30f + lineCount * 10, color = color, duration = 0.4f)
        repeat(6) { index ->
            val angle = Random.between(0f, 2 * PI.toFloat())
            val speed = Random.between(80f, 220f + lineCount * 50) * unit
            particles.emit(
                light(spark, Random.between(5f, 10f) * unit, if (index % 2 == 0) WHITE else color, x, y),
                ParticleField.Motion(
                    cos(angle) * speed, sin(angle) * speed,
                    drag = 3f, life = Random.between(0.35f, 0.7f), look = ParticleField.Look.STREAK,
                ),
            )
        }
        val score = Pair(metrics.scoreX - metrics.boardCenterX, metrics.scoreY - metrics.boardCenterY)
        repeat(2) {
            particles.emit(
                light(spark, 11 * unit, color, x, y),
                ParticleField.Motion(
                    Random.between(-160f, 160f) * unit, Random.between(-160f, 60f) * unit,
                    life = Random.between(0.65f, 0.95f), target = score,
                ),
            )
        }
    }

    /** Bloklar yok olmadan önce çizginin üstünden geçen ışın. */
    private fun sendBeams(lines: CompletedLines) {
        val lanes = lines.rows.map { Triple(0f, metrics.cellY(it), 0f) } +
            lines.cols.map { Triple(metrics.cellX(it), 0f, PI.toFloat() / 2) }
        for ((x, y, rotation) in lanes) {
            val beam = light(spark, metrics.cell, hex(0xFFF3D6), x, y)
            beam.rotation = rotation
            beam.alpha = 0.85f
            particles.addChild(beam)
            beam.run(
                Action.sequence(
                    Action.group(
                        Action.resizeWidth(metrics.boardSide * 1.15f, 0.16f, Easing.OUT),
                        Action.resizeHeight(2f, 0.42f),
                        Action.fadeOut(0.42f),
                    ),
                    Action.removeFromParent(),
                ),
            )
        }
    }

    private fun shockwave() {
        ring(wave, 0f, 0f, from = 20f, to = 420f, color = hex(0xFFD9A0), duration = 0.8f, isAdditive = true)
        if (reducesMotion) return
        val flash = SpriteNode(hex(0xFFF1D9), metrics.width, metrics.height)
        flash.moveTo(metrics.width / 2 - metrics.boardCenterX, metrics.height / 2 - metrics.boardCenterY)
        flash.alpha = 0.38f
        particles.addChild(flash)
        flash.run(Action.sequence(Action.fadeOut(0.4f), Action.removeFromParent()))
    }

    private fun ring(
        texture: Texture, x: Float, y: Float, from: Float, to: Float, color: Int, duration: Float, isAdditive: Boolean = false,
    ) {
        val node = SpriteNode(texture, to * 2 * unit, to * 2 * unit)
        node.moveTo(x, y)
        node.color = color
        node.isAdditive = isAdditive
        node.setScale(from / to)
        particles.addChild(node)
        node.run(
            Action.sequence(
                Action.group(Action.scaleTo(1f, duration, Easing.OUT), Action.fadeOut(duration)), Action.removeFromParent(),
            ),
        )
    }

    private fun light(texture: Texture, size: Float, color: Int, x: Float, y: Float) = SpriteNode(texture, size, size).also {
        it.moveTo(x, y)
        it.color = color
        it.isAdditive = true
    }

    private companion object {
        const val DIE_DURATION = 0.24f
    }
}
