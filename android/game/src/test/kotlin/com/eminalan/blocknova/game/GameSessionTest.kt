package com.eminalan.blocknova.game

import com.eminalan.blocknova.game.BlockShapeType.miniL
import com.eminalan.blocknova.game.BlockShapeType.single
import com.eminalan.blocknova.game.BlockShapeType.square2x2
import kotlin.random.Random
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class GameSessionTest {
    private val store = MemoryStore()

    private fun session(saved: SavedGame? = null): GameSession {
        val saves = GameSaveStore(store)
        saved?.let(saves::save)
        return GameSession(saves, HighScoreStore(store), ShapeDispenser(Random(1)))
    }

    /** Hata: patlama sürerken konan ikinci parça aynı satırı tekrar puanlıyordu. */
    @Test
    fun clearedLineIsScoredOnlyOnce() {
        val session = session(SavedGame(0, boardOf("XXXXXXX", "X"), listOf(single, single, single)))
        val first = assertNotNull(session.place(0, GridPoint(0, 7)))
        assertEquals(1, first.lines.count)
        assertEquals(8, first.cleared.size)
        assertEquals(105, session.score)

        val second = assertNotNull(session.place(1, GridPoint(5, 5)))
        assertTrue(second.lines.isEmpty)
        assertEquals(110, session.score)
    }

    /** Hata: ana menüye dönünce oyun kaydedilmiyordu. */
    @Test
    fun everyMoveSurvivesLeavingTheGame() {
        val session = session(SavedGame(40, GameBoard(), listOf(square2x2, single, miniL)))
        session.place(0, GridPoint(3, 3))

        val reopened = session()
        assertEquals(session.board, reopened.board)
        assertEquals(session.score, reopened.score)
        assertEquals(listOf(null, single, miniL), reopened.tray)
    }

    /** Hata: seri hiç sıfırlanmıyordu. */
    @Test
    fun streakEndsAfterThreeMovesWithoutClear() {
        val session = session(SavedGame(0, boardOf("XXXXXXX"), listOf(single, single, single)))
        session.place(0, GridPoint(0, 7))
        assertEquals(1, session.streak)

        for (move in 1..3) {
            val slot = session.tray.indexOfFirst { it != null && session.board.hasRoomFor(it.shape) }
            val shape = assertNotNull(session.tray[slot]).shape
            val origin = GameBoard.allPoints.first {
                session.board.canPlace(shape, it) && session.board.linesCompletedByPlacing(shape, it).isEmpty
            }
            session.place(slot, origin)
            assertEquals(if (move < 3) 1 else 0, session.streak)
        }
    }

    @Test
    fun comboMultipliesLinePoints() {
        val session = session(SavedGame(0, boardOf("XXXXXXX", "XXXXXXX", "X"), listOf(single, single, single)))
        assertEquals(100, assertNotNull(session.place(0, GridPoint(0, 7))).linePoints)
        val second = assertNotNull(session.place(1, GridPoint(1, 7)))
        assertEquals(2, second.multiplier)
        assertEquals(200, second.linePoints)
        assertFalse(second.didClearBoard)
        assertEquals(310, session.score)
    }

    @Test
    fun emptyingTheBoardGivesABonus() {
        val session = session(SavedGame(0, boardOf("XXXXXXX"), listOf(single, single, single)))
        val outcome = assertNotNull(session.place(0, GridPoint(0, 7)))
        assertTrue(outcome.didClearBoard)
        assertEquals(1100, outcome.linePoints)
    }

    @Test
    fun clearingMoreLinesAtOnceIsWorthMore() =
        assertEquals(listOf(0, 100, 300, 600, 1000, 1500), (0..5).map(ScoreRules::pointsForClearing))

    @Test
    fun multiplierHasALimit() {
        assertEquals(1, ScoreRules.multiplier(0))
        assertEquals(8, ScoreRules.multiplier(99))
    }

    @Test
    fun invalidMoveChangesNothing() {
        val session = session(SavedGame(9, boardOf("X"), listOf(single, null, null)))
        assertNull(session.place(0, GridPoint(0, 0)))
        assertNull(session.place(1, GridPoint(4, 4)))
        assertNull(session.place(9, GridPoint(4, 4)))
        assertEquals(9, session.score)
        assertEquals(listOf(single, null, null), session.tray)
    }

    @Test
    fun newTrayIsDealtWhenEmpty() {
        val session = session(SavedGame(0, GameBoard(), listOf(null, single, null)))
        assertTrue(assertNotNull(session.place(1, GridPoint(0, 0))).didDealNewTray)
        assertEquals(3, session.tray.filterNotNull().size)
    }

    /** Hata: hiçbir parçanın sığmadığı kayıt açılınca oyun kilitleniyordu. */
    @Test
    fun restoredGameWithoutMovesIsOver() {
        val checker = Array(8) { row -> (0 until 8).joinToString("") { if ((it + row) % 2 == 0) "X" else "." } }
        val session = session(SavedGame(50, boardOf(*checker), listOf(square2x2, null, null)))
        assertTrue(session.isGameOver)
        assertNull(GameSaveStore(store).load())
        assertNull(session.place(0, GridPoint(0, 1)))
    }

    @Test
    fun recordIsCelebratedOnceAndNotOnFirstGame() {
        val tray = listOf(single, single, single)
        val firstGame = session(SavedGame(0, GameBoard(), tray, recordToBeat = 0))
        assertFalse(assertNotNull(firstGame.place(0, GridPoint(0, 0))).didBreakRecord)

        val session = session(SavedGame(98, GameBoard(), tray, recordToBeat = 100))
        assertTrue(assertNotNull(session.place(0, GridPoint(0, 0))).didBreakRecord)
        assertFalse(assertNotNull(session.place(1, GridPoint(2, 0))).didBreakRecord)
        assertTrue(session.isNewRecord)
    }

    @Test
    fun restartKeepsHighScore() {
        val session = session(SavedGame(500, GameBoard(), listOf(single, null, null)))
        session.restart()
        assertEquals(0, session.score)
        assertEquals(500, session.highScore)
        assertEquals(GameBoard(), session.board)
        assertFalse(session.isGameOver)
    }
}
