package com.eminalan.blocknova.ui.game

import com.eminalan.blocknova.game.BlockShapeType
import com.eminalan.blocknova.game.GameBoard
import com.eminalan.blocknova.game.GameSession
import com.eminalan.blocknova.game.GridPoint
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

class SceneMetricsTest {
    private val phone = SceneMetrics(width = 411f, height = 891f, insetTop = 40f, insetBottom = 24f)
    private val sizes = listOf(
        phone,
        SceneMetrics(320f, 568f, 24f, 0f),
        SceneMetrics(360f, 640f, 24f, 48f),
        SceneMetrics(800f, 1280f, 24f, 24f),
    )

    /** Tahta ne skorun ne de tepsinin üstüne binmeli. */
    @Test
    fun boardFitsBetweenHudAndTray() {
        for (metrics in sizes) {
            val top = metrics.boardCenterY + metrics.boardSide / 2
            val bottom = metrics.boardCenterY - metrics.boardSide / 2
            val trayTop = metrics.slotCenterY + metrics.slotHeight / 2
            assertTrue(top <= metrics.height - metrics.insetTop - SceneMetrics.HUD_HEIGHT, "$metrics")
            assertTrue(bottom >= trayTop, "$metrics")
            assertTrue(metrics.boardSide <= metrics.width, "$metrics")
        }
    }

    @Test
    fun everyCellCenterMapsBackToItsOwnCell() {
        for (point in GameBoard.allPoints) {
            val x = phone.boardCenterX + phone.cellX(point.col)
            val y = phone.boardCenterY + phone.cellY(point.row)
            assertEquals(point, phone.nearestPoint(x, y))
            val reach = phone.cell * 0.45f
            assertEquals(point, phone.nearestPoint(x + reach, y - reach))
        }
    }

    @Test
    fun nearestPointCanBeOutsideTheBoard() =
        assertEquals(GridPoint(-1, 0), phone.nearestPoint(phone.boardCenterX + phone.cellX(0), phone.boardCenterY + phone.cellY(-1)))

    @Test
    fun everyShapeFitsItsTraySlot() {
        for (metrics in sizes) for (type in BlockShapeType.entries) {
            val scale = metrics.trayScale(type.shape)
            assertTrue(type.shape.colSpan * metrics.cell * scale <= metrics.slotWidth, "$type $metrics")
            assertTrue(type.shape.rowSpan * metrics.cell * scale <= metrics.slotHeight, "$type $metrics")
        }
    }

    @Test
    fun touchFindsTheSlotUnderIt() {
        for (slot in 0 until GameSession.TRAY_SIZE) assertEquals(slot, phone.slotAt(phone.slotCenterX(slot), phone.slotCenterY))
        assertNull(phone.slotAt(phone.boardCenterX, phone.boardCenterY))
    }

    /** Ekranın en altındaki tepsiden en üst satıra, parmak ekrandan çıkmadan ulaşılmalı. */
    @Test
    fun topRowIsReachableByDragging() {
        for (metrics in sizes) {
            val shape = BlockShapeType.single.shape
            val drag = DragMotion(slot = 1, startX = metrics.width / 2, startY = metrics.slotCenterY)
            drag.y = metrics.height - metrics.insetTop
            drag.age = DragMotion.LIFT_DURATION
            val (_, y) = drag.piecePosition(shape, metrics)
            assertTrue(y >= metrics.boardCenterY + metrics.cellY(0), "$metrics")
        }
    }

    /** Parça parmağın üstüne zıplamamalı, slotundan yükselmeli. */
    @Test
    fun pieceStartsDraggingFromItsSlot() {
        val drag = DragMotion(slot = 2, startX = phone.slotCenterX(2) + 9, startY = phone.slotCenterY - 5)
        val (x, y) = drag.piecePosition(BlockShapeType.miniL.shape, phone)
        assertEquals(phone.slotCenterX(2), x, 0.001f)
        assertEquals(phone.slotCenterY, y, 0.001f)
    }
}
