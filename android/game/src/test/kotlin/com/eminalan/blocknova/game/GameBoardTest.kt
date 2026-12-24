package com.eminalan.blocknova.game

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class GameBoardTest {
    @Test
    fun rejectsPlacementOutsideOrOnFilledCells() {
        val board = boardOf("X")
        val line = BlockShapeType.horizontal3.shape
        assertFalse(board.canPlace(line, GridPoint(0, 0)))
        assertFalse(board.canPlace(line, GridPoint(0, 6)))
        assertFalse(board.canPlace(line, GridPoint(-1, 0)))
        assertTrue(board.canPlace(line, GridPoint(0, 5)))
    }

    @Test
    fun crossingRowAndColumnClearTogetherWithoutDuplicates() {
        val board = boardOf("XXXXXXXX", "X", "X", "X", "X", "X", "X", "X")
        val lines = board.completedLines
        assertEquals(CompletedLines(rows = listOf(0), cols = listOf(0)), lines)
        assertEquals(15, lines.cells.size)
        assertEquals(15, lines.cells.toSet().size)
        assertEquals(GameBoard(), board.clearing(lines))
    }

    @Test
    fun previewFindsTheLineThatWouldComplete() {
        val lines = boardOf("XXXXX").linesCompletedByPlacing(BlockShapeType.horizontal3.shape, GridPoint(0, 5))
        assertEquals(listOf(0), lines.rows)
    }

    @Test
    fun everyShapeTouchesItsTopLeftBounds() {
        for (type in BlockShapeType.entries) {
            val shape = type.shape
            assertEquals(type, shape.type)
            assertEquals(0, shape.cells.minOf { it.row }, type.name)
            assertEquals(0, shape.cells.minOf { it.col }, type.name)
            assertEquals(shape.rowSpan - 1, shape.cells.maxOf { it.row }, type.name)
            assertEquals(shape.colSpan - 1, shape.cells.maxOf { it.col }, type.name)
        }
    }

    /** README ve mağaza metni 47 şekil der; iOS ile aynı liste olmalı. */
    @Test
    fun hasTheSameNumberOfShapesAsIos() = assertEquals(47, BlockShapeType.entries.size)
}
