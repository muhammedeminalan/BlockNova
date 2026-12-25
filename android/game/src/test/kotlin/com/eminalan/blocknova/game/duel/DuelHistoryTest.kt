package com.eminalan.blocknova.game.duel

import com.eminalan.blocknova.game.MemoryStore
import com.eminalan.blocknova.game.duel.DuelResult.Outcome
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class DuelHistoryTest {
    private val store = MemoryStore()
    private val history = DuelHistoryStore(store)

    private fun result(outcome: Outcome, reason: String = "score") = DuelResult(outcome, 70, 20, reason)

    @Test
    fun newestMatchComesFirstAndSurvivesARestart() {
        history.add(result(Outcome.WON), "Efe", playedAt = 1_000)
        history.add(result(Outcome.LOST, "opponent_dropped"), "Ece", playedAt = 2_000)
        val expected = listOf(
            DuelRecord(2_000, "Ece", 70, 20, Outcome.LOST, "opponent_dropped"),
            DuelRecord(1_000, "Efe", 70, 20, Outcome.WON, "score"),
        )
        assertEquals(expected, history.records)
        assertEquals(expected, DuelHistoryStore(store).records)
    }

    @Test
    fun voidMatchIsNotKept() {
        history.add(result(Outcome.VOID), "Efe", playedAt = 1)
        assertTrue(history.records.isEmpty())
    }

    @Test
    fun countsEachOutcome() {
        listOf(Outcome.WON, Outcome.WON, Outcome.WON, Outcome.LOST, Outcome.LOST, Outcome.DRAW)
            .forEach { history.add(result(it), "Efe", playedAt = 1) }
        assertEquals(3, history.count(Outcome.WON))
        assertEquals(2, history.count(Outcome.LOST))
        assertEquals(1, history.count(Outcome.DRAW))
    }

    @Test
    fun oldestMatchesAreDroppedAtTheLimit() {
        for (number in 0..DuelHistoryStore.LIMIT) history.add(result(Outcome.WON), "$number", playedAt = number.toLong())
        assertEquals(DuelHistoryStore.LIMIT, history.records.size)
        assertEquals("${DuelHistoryStore.LIMIT}", history.records.first().opponentName)
        assertEquals("1", history.records.last().opponentName)
    }

    @Test
    fun clearingIsPermanent() {
        history.add(result(Outcome.WON), "Efe", playedAt = 1)
        history.clear()
        assertTrue(history.records.isEmpty())
        assertTrue(DuelHistoryStore(store).records.isEmpty())
    }

    /** Bozuk kayıt uygulamayı açılışta düşürmemeli; sonraki maç yine kaydedilir. */
    @Test
    fun corruptFileStartsEmpty() {
        for (text in listOf("bozuk", """[{"playedAt":1,"outcome":"YENI"}]""")) {
            store.write(DuelHistoryStore.KEY, text)
            val history = DuelHistoryStore(store)
            assertTrue(history.records.isEmpty())
            history.add(result(Outcome.WON), "Efe", playedAt = 1)
            assertEquals(1, DuelHistoryStore(store).records.size)
        }
    }
}
