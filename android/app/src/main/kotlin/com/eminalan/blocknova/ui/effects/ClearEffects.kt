// Çizgi kırılma animasyonu. Yalnızca görseldir; oyunun durumunu değiştirmez. iOS: UI/Effects/ClearEffects.swift
//
// Kırılma, konan parçadan dışarı doğru dalga gibi yayılır. Her tema bloğu kendi tarzında yok eder;
// tek dosyada tek tema: NovaEffects, JoleEffects, AslanEffects...

package com.eminalan.blocknova.ui.effects

import com.eminalan.blocknova.engine.Action
import com.eminalan.blocknova.engine.Easing
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.Texture
import com.eminalan.blocknova.game.BlockShapeType
import com.eminalan.blocknova.game.CompletedLines
import com.eminalan.blocknova.game.MoveOutcome
import com.eminalan.blocknova.ui.game.BoardNode
import com.eminalan.blocknova.ui.game.SceneMetrics
import com.eminalan.blocknova.ui.theme.BackdropNode
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.TileTextures
import com.eminalan.blocknova.ui.theme.between
import com.eminalan.blocknova.ui.theme.reducesMotion
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.random.Random

class ClearEffects(
    val theme: Theme,
    val metrics: SceneMetrics,
    val textures: TileTextures,
    val board: BoardNode,
    private val backdrop: BackdropNode,
) {
    /** Tahtayla aynı koordinatları kullanır ama onunla birlikte sarsılmaz. */
    val particles = ParticleField().apply { moveTo(metrics.boardCenterX, metrics.boardCenterY) }
    val art = EffectTextures().apply { warmUp(theme) }

    /** Hızlar ve boylar 44 dp'lik hücreye göre yazıldı; büyük ekranda orantılı büyür. */
    val unit = metrics.cell / 44

    private val dieDuration = when (theme.id) {
        Theme.ID.NOVA -> 0.24f
        Theme.ID.JOLE -> 0.34f
        Theme.ID.KRISTAL, Theme.ID.ASLAN -> 0.36f
        Theme.ID.KARTAL, Theme.ID.KANARYA -> 0.3f
        Theme.ID.FIRTINA -> 0.32f
    }

    fun duration(outcome: MoveOutcome): Float = (delays(outcome).maxOrNull() ?: 0f) + dieDuration + 0.25f

    fun play(outcome: MoveOutcome) {
        val count = outcome.lines.count
        val delays = delays(outcome)
        outcome.cleared.forEachIndexed { index, tile ->
            val sprite = board.detachTile(tile.point) ?: return@forEachIndexed
            sprite.run(
                Action.sequence(
                    Action.wait(delays[index]), dying(sprite, tile.type), Action.run { burst(tile, count) }, Action.removeFromParent(),
                ),
            )
        }
        sweep(outcome.lines)
        particles.run(
            Action.sequence(
                Action.wait(0.3f),
                Action.run {
                    backdrop.react(count)
                    if (!reducesMotion) board.shake(count * 4 * unit)
                    if (outcome.didClearBoard) celebrate(4) else if (count > 1) celebrate(count)
                },
            ),
        )
    }

    private fun delays(outcome: MoveOutcome): List<Float> {
        val row = outcome.placed.map { it.point.row }.average().toFloat()
        val col = outcome.placed.map { it.point.col }.average().toFloat()
        return outcome.cleared.map { hypot(it.point.row - row, it.point.col - col) * 0.035f }
    }

    // Temaya göre

    /** Bloklar yok olmadan önce çizginin üstünden geçen iz. */
    private fun sweep(lines: CompletedLines) = when (theme.id) {
        Theme.ID.NOVA -> sendBeams(lines)
        Theme.ID.JOLE, Theme.ID.KRISTAL -> Unit
        Theme.ID.ASLAN -> slash(lines)
        Theme.ID.KARTAL -> blowWind(lines)
        Theme.ID.KANARYA -> flashBand(lines)
        Theme.ID.FIRTINA -> rollWave(lines)
    }

    private fun dying(sprite: SpriteNode, type: BlockShapeType): Action = when (theme.id) {
        Theme.ID.NOVA -> ignite(sprite, dieDuration)
        Theme.ID.JOLE -> squash(sprite, dieDuration)
        Theme.ID.KRISTAL -> fracture(sprite, dieDuration)
        Theme.ID.ASLAN -> tear(sprite, type, dieDuration)
        Theme.ID.KARTAL -> blowAway(dieDuration)
        Theme.ID.KANARYA -> hop(sprite, dieDuration)
        Theme.ID.FIRTINA -> melt(dieDuration)
    }

    private fun burst(tile: MoveOutcome.Tile, lineCount: Int) {
        val x = metrics.cellX(tile.point.col)
        val y = metrics.cellY(tile.point.row)
        val color = theme.color(tile.type)
        when (theme.id) {
            Theme.ID.NOVA -> supernova(x, y, color, lineCount)
            Theme.ID.JOLE -> pop(tile.point, x, y, color, lineCount)
            Theme.ID.KRISTAL -> shatter(x, y, tile.type, lineCount)
            Theme.ID.ASLAN -> throwHalves(x, y, tile.type, lineCount)
            Theme.ID.KARTAL -> scatterFeathers(x, y, color, lineCount)
            Theme.ID.KANARYA -> releaseBird(x, y, tile.type)
            Theme.ID.FIRTINA -> splash(x, y, tile.type, lineCount)
        }
    }

    private fun celebrate(lineCount: Int) = when (theme.id) {
        Theme.ID.NOVA -> shockwave()
        Theme.ID.JOLE -> confettiRain()
        Theme.ID.KRISTAL -> coinFountain()
        Theme.ID.ASLAN -> lightFlares(lineCount)
        Theme.ID.KARTAL -> flyEagle(lineCount)
        Theme.ID.KANARYA -> throwStreamers(lineCount)
        Theme.ID.FIRTINA -> strikeLightning(lineCount)
    }

    // Ortak parçalar

    class Lane(val x: Float, val y: Float, val rotation: Float)

    /** Kırılan her çizginin ortası ve yönü. */
    fun lanes(lines: CompletedLines): List<Lane> =
        lines.rows.map { Lane(0f, metrics.cellY(it), 0f) } + lines.cols.map { Lane(metrics.cellX(it), 0f, PI.toFloat() / 2) }

    // Ekranın kenarlarının tahta koordinatındaki yeri.
    val halfWidth = metrics.width / 2
    val screenBottom = -metrics.boardCenterY
    val screenTop = metrics.height - metrics.boardCenterY

    fun flash(color: Int, alpha: Float) {
        if (reducesMotion) return
        val flash = SpriteNode(color, metrics.width, metrics.height)
        flash.moveTo(0f, (screenBottom + screenTop) / 2)
        flash.alpha = alpha
        particles.addChild(flash)
        flash.run(Action.sequence(Action.fadeOut(0.4f), Action.removeFromParent()))
    }

    fun sprite(texture: Texture, size: Float, color: Int? = null, x: Float, y: Float, isAdditive: Boolean = false) =
        SpriteNode(texture, size, size).also {
            it.moveTo(x, y)
            it.color = color
            it.isAdditive = isAdditive
        }

    fun ring(x: Float, y: Float, from: Float, to: Float, color: Int, duration: Float, isWave: Boolean = false) {
        val ring = sprite(if (isWave) art.wave else art.ring, to * 2 * unit, color, x, y, isAdditive = isWave)
        ring.setScale(from / to)
        particles.addChild(ring)
        ring.run(
            Action.sequence(
                Action.group(Action.scaleTo(1f, duration, Easing.OUT), Action.fadeOut(duration)), Action.removeFromParent(),
            ),
        )
    }

    /** `unit` ile ölçeklenmiş rastgele sayı. */
    fun scaled(from: Float, until: Float): Float = Random.between(from, until) * unit

    /** Rastgele yönde hız. */
    fun randomVelocity(from: Float, until: Float): Pair<Float, Float> {
        val angle = Random.between(0f, 2 * PI.toFloat())
        val speed = scaled(from, until)
        return cos(angle) * speed to sin(angle) * speed
    }
}
