package com.eminalan.blocknova.game

import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

class ShapeDispenserTest {
    @Test
    fun setIsAlwaysPlayable() {
        for (seed in 0 until 200) {
            val random = Random(seed)
            var board = GameBoard()
            for (point in GameBoard.allPoints) {
                if (random.nextDouble() < 0.8) board = board.with(point, BlockShapeType.single)
            }
            board = board.clearing(board.completedLines)
            val set = ShapeDispenser(random).nextSet(board, streak = 0)
            assertEquals(GameSession.TRAY_SIZE, set.size)
            assertTrue(canPlaceAll(set, board), "tohum $seed: $set")
        }
    }

    /** Dağıtıcının 64 bitlik aramasından bağımsız, oyunun kendi kurallarıyla denetler. */
    private fun canPlaceAll(types: List<BlockShapeType>, board: GameBoard): Boolean =
        types.isEmpty() || types.indices.any { index ->
            val rest = types.toMutableList()
            val shape = rest.removeAt(index).shape
            GameBoard.allPoints.any { origin ->
                val next = board.placing(shape, origin) ?: return@any false
                canPlaceAll(rest, next.clearing(next.completedLines))
            }
        }

    @Test
    fun findsThePiecesThatEmptyTheBoard() {
        val board = boardOf("XXXXX", "XXXXX")
        val sequence = assertNotNull(BoardMask.of(board).emptyingSequence(BlockShapeType.entries, depth = 3))
        assertTrue(sequence.isNotEmpty())
        assertTrue(canPlaceAll(sequence, board))
    }

    @Test
    fun sameSeedGivesSamePieces() {
        val first = ShapeDispenser(Random(7))
        val second = ShapeDispenser(Random(7))
        repeat(20) { assertEquals(first.nextSet(GameBoard(), 0), second.nextSet(GameBoard(), 0)) }
    }
}
