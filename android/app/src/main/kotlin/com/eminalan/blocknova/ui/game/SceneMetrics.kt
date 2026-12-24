// Sahne ölçüleri (dp, y yukarı). iOS: UI/Scenes/SceneMetrics.swift

package com.eminalan.blocknova.ui.game

import com.eminalan.blocknova.game.BlockShape
import com.eminalan.blocknova.game.GameBoard
import com.eminalan.blocknova.game.GameSession
import com.eminalan.blocknova.game.GridPoint
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** `width` ve `height` tüm ekrandır; sistem çubukları `inset` alanlarındadır. */
data class SceneMetrics(val width: Float, val height: Float, val insetTop: Float, val insetBottom: Float) {
    private val safeHeight = max(0f, height - insetTop - insetBottom)
    private val headerHeight = max(HUD_HEIGHT, height * 0.14f)
    private val trayHeight = height * 0.20f
    private val freeHeight = safeHeight - headerHeight - trayHeight

    val boardSide = min(min(width * 0.92f, freeHeight * 0.96f), 640f)
    val isUsable = boardSide > 80
    val cell = boardSide / GameBoard.SIZE
    val tile = cell * 0.97f

    /** Skor yazısının sahnedeki yeri; kıvılcımlar buraya uçar. */
    val scoreX = width / 2
    val scoreY = height - insetTop - 73

    val boardCenterX = width / 2
    val boardCenterY = insetBottom + trayHeight + freeHeight / 2

    val slotWidth = boardSide / GameSession.TRAY_SIZE
    val slotHeight = trayHeight * 0.78f
    val slotCenterY = insetBottom + trayHeight / 2

    /** Parçaların altındaki plaka. */
    val plateWidth = boardSide + cell * 20 / 44
    val plateHeight = trayHeight * 0.9f

    fun slotCenterX(slot: Int): Float = width / 2 + (slot - (GameSession.TRAY_SIZE - 1) / 2f) * slotWidth

    fun slotAt(x: Float, y: Float): Int? = (0 until GameSession.TRAY_SIZE).firstOrNull {
        abs(x - slotCenterX(it)) <= slotWidth / 2 && abs(y - slotCenterY) <= slotHeight / 2 + 12
    }

    /** Hücre merkezinin tahtanın ortasına uzaklığı. */
    fun cellX(col: Int): Float = (col - MIDDLE) * cell
    fun cellY(row: Int): Float = (MIDDLE - row) * cell

    /** Sahne konumuna en yakın hücre; tahta dışında olabilir. */
    fun nearestPoint(x: Float, y: Float) = GridPoint(
        row = (MIDDLE - (y - boardCenterY) / cell).roundToInt(),
        col = (MIDDLE + (x - boardCenterX) / cell).roundToInt(),
    )

    /** Parça tepside, slotuna taşmadan sığacak kadar küçülür. */
    fun trayScale(shape: BlockShape): Float {
        val fitWidth = slotWidth * 0.88f / (shape.colSpan * cell)
        val fitHeight = slotHeight * 0.88f / (shape.rowSpan * cell)
        return min(min(fitWidth, fitHeight), 0.82f)
    }

    /** Parmak parçayı kapatmasın diye parça bu kadar yukarıda taşınır. */
    fun dragLift(shape: BlockShape): Float = cell * max(2.2f, shape.rowSpan / 2f + 1)

    companion object {
        /** Skor göstergesinin kapladığı yükseklik. */
        const val HUD_HEIGHT = 118f
        private const val MIDDLE = (GameBoard.SIZE - 1) / 2f
    }
}

/** Süren sürükleme: parmağın yerinden parçanın yerini hesaplar. */
class DragMotion(val slot: Int, private val startX: Float, private val startY: Float) {
    var x = startX
    var y = startY
    var age = 0f

    fun piecePosition(shape: BlockShape, metrics: SceneMetrics): Pair<Float, Float> {
        // Parça parmağın üstüne zıplamaz, kısa sürede yükselir.
        val progress = min(1f, age / LIFT_DURATION)
        val eased = 1 - (1 - progress) * (1 - progress)
        val lifted = startY + metrics.dragLift(shape)
        return Pair(
            metrics.slotCenterX(slot) + (x - startX) * GAIN,
            metrics.slotCenterY + (lifted - metrics.slotCenterY) * eased + (y - startY) * GAIN,
        )
    }

    companion object {
        /** Parça parmaktan bu kadar hızlı gider; uzak hücrelere kısa hareketle ulaşılır. */
        const val GAIN = 1.25f
        const val LIFT_DURATION = 0.1f
    }
}
