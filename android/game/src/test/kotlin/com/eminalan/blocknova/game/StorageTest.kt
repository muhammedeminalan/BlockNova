package com.eminalan.blocknova.game

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull

class StorageTest {
    private val store = MemoryStore()

    @Test
    fun corruptSaveIsDiscarded() {
        store.write(GameSaveStore.KEY, "bozuk")
        assertNull(GameSaveStore(store).load())
        assertNull(store.read(GameSaveStore.KEY))
    }

    /** Bir şekil ileride kaldırılırsa oyuncunun kaydı tümden silinmesin. */
    @Test
    fun unknownShapeBecomesAnEmptyCell() {
        val empty = List(8) { "null" }.joinToString(",", "[", "]")
        val first = "[\"kaldirilan\",\"single\",null,null,null,null,null,null]"
        val rows = (listOf(first) + List(7) { empty }).joinToString(",")
        store.write(
            GameSaveStore.KEY,
            """{"score":275,"board":[$rows],"tray":["kaldirilan","miniL",null],"streak":2,"movesSinceClear":1}""",
        )
        val saved = assertNotNull(GameSaveStore(store).load())
        assertEquals(275, saved.score)
        assertEquals(boardOf(".X"), saved.board)
        assertEquals(listOf(null, BlockShapeType.miniL, null), saved.tray)
        assertEquals(2, saved.streak)
        assertNull(saved.recordToBeat)
    }

    @Test
    fun highScoreNeverDecreases() {
        val scores = HighScoreStore(store)
        scores.record(300)
        scores.record(120)
        assertEquals(300, scores.best)
        assertEquals(300, HighScoreStore(store).best)
    }
}
