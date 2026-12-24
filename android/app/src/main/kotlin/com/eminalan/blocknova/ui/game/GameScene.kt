// Oyun sahnesi: dokunmayı hamleye çevirir, hamlenin sonucunu canlandırır.
// Kurallar ve oyun durumu GameSession'dadır. iOS: UI/Scenes/GameScene.swift

package com.eminalan.blocknova.ui.game

import com.eminalan.blocknova.engine.Action
import com.eminalan.blocknova.engine.Easing
import com.eminalan.blocknova.engine.Scene
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.game.GameBoard
import com.eminalan.blocknova.game.GameSession
import com.eminalan.blocknova.game.GridPoint
import com.eminalan.blocknova.game.MoveOutcome
import com.eminalan.blocknova.game.duel.DuelMatch
import com.eminalan.blocknova.services.Feedback
import com.eminalan.blocknova.services.Haptic
import com.eminalan.blocknova.services.SoundEffect
import com.eminalan.blocknova.ui.effects.ClearEffects
import com.eminalan.blocknova.ui.effects.ComboWord
import com.eminalan.blocknova.ui.theme.BackdropNode
import com.eminalan.blocknova.ui.theme.TextArt
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.TileArt
import com.eminalan.blocknova.ui.theme.TileTextures
import com.eminalan.blocknova.ui.theme.tray

object SceneLayer {
    const val BOARD = 1f
    const val TRAY = 10f
    const val EFFECTS = 20f
    const val POPUP = 60f
    const val DRAG = 100f
}

class GameScene(private val session: GameSession, private var theme: Theme, private val feedback: Feedback) : Scene() {
    var onGameOver: () -> Unit = {}

    /** Her geçerli hamleden sonra çağrılır. */
    var onMove: (slot: Int, origin: GridPoint) -> Unit = { _, _ -> }

    /** Ekran boyutuna bağlı her şey; boyut değişince baştan kurulur. */
    private class Stage(val metrics: SceneMetrics, theme: Theme) {
        val textures = TileTextures(theme, metrics.tile)
        val backdrop = BackdropNode(
            theme, metrics.width, metrics.height,
            focusX = metrics.scoreX, focusY = if (theme.id == Theme.ID.KRISTAL) metrics.boardCenterY else metrics.scoreY,
        )
        val tray = TileArt.tray(theme, metrics.plateWidth, metrics.plateHeight, metrics.cell)?.let(::SpriteNode)
        val board = BoardNode(metrics, textures)
        val effects = ClearEffects(theme, metrics, textures, board, backdrop)
    }

    private var stage: Stage? = null
    private var pieces = emptyList<PieceNode>()
    private var dragged: PieceNode? = null
    private var drag: DragMotion? = null

    // Yerleşim

    /** Boyut veya güvenli alan her değiştiğinde sahne oturumdaki duruma göre yeniden kurulur. */
    fun updateLayout(metrics: SceneMetrics) {
        if (metrics == stage?.metrics || !metrics.isUsable) return
        height = metrics.height
        stage = Stage(metrics, theme)
        rebuild()
    }

    /** Oyun sürerken tema değişebilir; tahta ve tepsi oturumdan aynen yeniden çizilir. */
    fun apply(newTheme: Theme) {
        if (newTheme == theme) return
        theme = newTheme
        stage = stage?.let { Stage(it.metrics, theme) }
        rebuild()
    }

    fun restart() {
        session.restart()
        rebuild()
    }

    private fun rebuild() {
        val stage = stage ?: return
        root.removeAllActions()
        root.removeAllChildren()
        dragged = null
        drag = null
        stage.backdrop.z = -100f
        stage.board.z = SceneLayer.BOARD
        stage.effects.particles.z = SceneLayer.EFFECTS
        root.addChild(stage.backdrop)
        stage.tray?.let {
            it.moveTo(stage.metrics.width / 2, stage.metrics.slotCenterY)
            it.z = SceneLayer.BOARD
            root.addChild(it)
        }
        root.addChild(stage.board)
        root.addChild(stage.effects.particles)
        stage.board.show(Ghost.None)
        stage.board.render(session.board)
        dealPieces()
        if (session.isGameOver) announceGameOver(0.4f)
    }

    /** Tepsiyi oturumdaki parçalarla eşitler. */
    private fun dealPieces() {
        val stage = stage ?: return
        pieces.forEach { it.removeFromParent() }
        pieces = session.tray.mapIndexedNotNull { slot, type ->
            type?.let { PieceNode(slot, it, stage.metrics, stage.textures) }
        }
        for (piece in pieces) {
            root.addChild(piece)
            piece.appear(delay = piece.slot * 0.07f)
        }
    }

    override fun advance(dt: Float) {
        super.advance(dt)
        val stage = stage ?: return
        stage.backdrop.advance(dt)
        stage.effects.particles.advance(dt)
        drag?.let {
            if (it.age < DragMotion.LIFT_DURATION) {
                it.age += dt
                moveDragged()
            }
        }
    }

    // Sürükleme (dp, y aşağı doğru artar)

    /** Parça tutulduysa true döner. */
    fun touchDown(x: Float, y: Float): Boolean {
        val metrics = stage?.metrics ?: return false
        if (dragged != null || session.isGameOver || session.isPaused) return false
        val slot = metrics.slotAt(x, height - y)
        val piece = pieces.find { it.slot == slot } ?: return false
        dragged = piece
        drag = DragMotion(piece.slot, x, height - y)
        piece.beginDrag()
        feedback.play(Haptic.LIGHT)
        feedback.play(SoundEffect.PICK)
        moveDragged()
        return true
    }

    fun touchMove(x: Float, y: Float) {
        val drag = drag ?: return
        drag.x = x
        drag.y = height - y
        moveDragged()
    }

    fun touchUp() {
        val piece = dragged ?: return
        val stage = stage ?: return
        // Çok hızlı bırakılırsa yükselme bitmemiş olabilir; hedef yine parmağın gösterdiği yerdir.
        drag?.age = DragMotion.LIFT_DURATION
        moveDragged()
        val origin = stage.metrics.nearestPoint(piece.originX, piece.originY)
        endDrag(stage)

        val outcome = session.place(piece.slot, origin)
        if (outcome == null) {
            feedback.play(Haptic.LIGHT)
            feedback.play(SoundEffect.INVALID)
            piece.returnHome()
            return
        }
        pieces -= piece
        piece.removeFromParent()
        present(outcome, piece, origin)
        onMove(piece.slot, origin)
    }

    fun touchCancel() {
        val stage = stage ?: return
        dragged?.returnHome()
        endDrag(stage)
    }

    private fun endDrag(stage: Stage) {
        dragged = null
        drag = null
        stage.board.show(Ghost.None)
    }

    private fun moveDragged() {
        val piece = dragged ?: return
        val stage = stage ?: return
        val (x, y) = drag?.piecePosition(piece.shape, stage.metrics) ?: return
        piece.moveTo(x, y)
        stage.board.show(ghost(piece, stage.metrics))
    }

    private fun ghost(piece: PieceNode, metrics: SceneMetrics): Ghost {
        val origin = metrics.nearestPoint(piece.originX, piece.originY)
        val points = piece.shape.cells.map { origin + it }
        return when {
            !points.all(GameBoard::isInside) -> Ghost.None
            !session.board.canPlace(piece.shape, origin) -> Ghost.Blocked(points)
            else -> Ghost.Fits(piece.type, points, session.board.linesCompletedByPlacing(piece.shape, origin))
        }
    }

    // Hamle sonucu

    private fun present(outcome: MoveOutcome, piece: PieceNode, origin: GridPoint) {
        val stage = stage ?: return
        val metrics = stage.metrics
        feedback.play(Haptic.MEDIUM)
        feedback.play(SoundEffect.PLACE)
        stage.board.place(
            outcome.placed,
            dx = piece.originX - metrics.boardCenterX - metrics.cellX(origin.col),
            dy = piece.originY - metrics.boardCenterY - metrics.cellY(origin.row),
        )

        var settleTime = 0.1f
        if (!outcome.lines.isEmpty) {
            presentClear(outcome, stage)
            settleTime = stage.effects.duration(outcome)
        }
        if (outcome.didBreakRecord) {
            feedback.play(SoundEffect.RECORD)
            showBanner("YENİ REKOR!", metrics)
        }
        if (outcome.didDealNewTray) {
            // İki dağıtım üst üste gelirse aynı anahtar sayesinde yalnızca sonuncusu çalışır.
            root.run(Action.sequence(Action.wait(0.25f), Action.run(::dealPieces)), key = "deal")
            settleTime = maxOf(settleTime, 0.6f)
        }
        if (outcome.didResetBoard) presentReset(settleTime)
        if (session.isGameOver) announceGameOver(settleTime + 0.45f)
    }

    /** Düelloda hamle kalmayınca. Oturumdaki tahta zaten boştur; oyuncu bu sırada oynadıysa o hamle de çizilir. */
    private fun presentReset(delay: Float) {
        val reset = Action.run {
            val stage = stage ?: return@run
            feedback.play(Haptic.ERROR)
            feedback.play(SoundEffect.INVALID)
            stage.board.render(session.board)
            showBanner("TAHTA YENİLENDİ  −${DuelMatch.STUCK_PENALTY}", stage.metrics)
        }
        root.run(Action.sequence(Action.wait(delay), reset), key = "reset")
    }

    private fun presentClear(outcome: MoveOutcome, stage: Stage) {
        feedback.play(Haptic.HEAVY)
        feedback.play(SoundEffect.CLEAR)
        // Rekorun kendi ezgisi var; ikisi birden çalmasın.
        val isBig = outcome.lines.count >= 2 || outcome.didClearBoard
        if (isBig && !outcome.didBreakRecord) feedback.play(SoundEffect.COMBO)
        if (outcome.lines.count >= 3 || outcome.didClearBoard) feedback.play(Haptic.SUCCESS)
        stage.effects.play(outcome)
        root.run(Action.sequence(Action.wait(0.3f), Action.run { showPraise(outcome, stage.metrics) }))
    }

    private fun announceGameOver(delay: Float) {
        val announce = Action.run {
            feedback.play(Haptic.ERROR)
            feedback.play(SoundEffect.GAME_OVER)
            onGameOver()
        }
        root.run(Action.sequence(Action.wait(delay), announce), key = "gameOver")
    }

    // Uçan yazılar

    /** Combo yazısı ve kazanılan puan, parçanın konduğu yükseklikte çıkar. */
    private fun showPraise(outcome: MoveOutcome, metrics: SceneMetrics) {
        val limit = metrics.boardSide * 0.28f
        val height = outcome.placed.map { metrics.cellY(it.point.row) }.average().toFloat().coerceIn(-limit, limit)
        val y = metrics.boardCenterY + height

        val word = if (outcome.didClearBoard) "TERTEMİZ!" else theme.comboWord(outcome.lines.count)
        if (word != null) {
            val node = ComboWord.make(word, theme, metrics.cell * 1.15f, maxWidth = metrics.width * 0.86f)
            node.moveTo(metrics.width / 2, y + metrics.cell * 0.2f)
            node.z = SceneLayer.POPUP + 1
            root.addChild(node)
        }

        // Çarpan, puanın neden büyüdüğünü gösterir.
        val combo = if (outcome.multiplier > 1) "KOMBO ×${outcome.multiplier}  " else ""
        val points = floatingText("$combo+${outcome.linePoints}", metrics.cell * if (word == null) 0.76f else 0.58f, metrics)
        // Combo yazısı varsa altında kalır, üstüne binmez.
        points.moveTo(metrics.width / 2, y - if (word == null) 0f else metrics.cell * 1.15f)
        points.run(
            Action.sequence(
                Action.group(
                    Action.scaleTo(1f, 0.14f),
                    Action.moveBy(0f, metrics.cell * if (word == null) 0.8f else 0.3f, ComboWord.DURATION, Easing.OUT),
                    Action.sequence(Action.wait(ComboWord.DURATION - 0.3f), Action.fadeOut(0.3f)),
                ),
                Action.removeFromParent(),
            ),
        )
    }

    private fun showBanner(text: String, metrics: SceneMetrics) {
        val banner = floatingText(text, metrics.cell * 0.55f, metrics)
        banner.moveTo(metrics.width / 2, metrics.boardCenterY - metrics.boardSide / 2 - metrics.cell * 0.75f)
        banner.run(
            Action.sequence(
                Action.scaleTo(1.2f, 0.18f), Action.scaleTo(1f, 0.18f),
                Action.wait(1.4f), Action.fadeOut(0.35f), Action.removeFromParent(),
            ),
        )
    }

    private fun floatingText(text: String, size: Float, metrics: SceneMetrics): SpriteNode {
        val fitted = TextArt.fittedSize(text, theme, size, metrics.width * 0.86f)
        val node = SpriteNode(TextArt.texture(text, theme, fitted, ComboWord.plainStyle(theme, fitted)))
        node.z = SceneLayer.POPUP
        node.setScale(0.4f)
        root.addChild(node)
        return node
    }
}
