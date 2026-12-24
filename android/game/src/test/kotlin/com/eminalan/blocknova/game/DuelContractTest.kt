// Kotlin kuralları iOS ve sunucuyla aynı mı? Örnekleri DuelContractTests.swift üretir.

package com.eminalan.blocknova.game

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import java.io.File
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class DuelContractTest {
    @Serializable
    private data class Move(
        val slot: Int, val row: Int, val col: Int, val valid: Boolean,
        val score: Int, val streak: Int, val board: String, val tray: List<String?>,
    )

    @Serializable
    private data class Game(val name: String, val pieces: List<List<String>>, val moves: List<Move>)

    private fun duel(sets: List<List<BlockShapeType>>) =
        GameSession(pieces = ListPieces(sets), stuckRule = StuckRule.ClearBoard(penalty = 250))

    @Test
    fun gamesMatchTheContract() {
        val file = File(System.getProperty("contracts"), "games.json")
        val games = Json.decodeFromString<List<Game>>(file.readText())
        assertTrue(games.isNotEmpty())
        for (game in games) {
            val session = duel(game.pieces.map { set -> set.map(BlockShapeType::valueOf) })
            game.moves.forEachIndexed { index, move ->
                val valid = session.place(move.slot, GridPoint(move.row, move.col)) != null
                val board = BoardMask.of(session.board).bits.toULong().toString(16).padStart(16, '0')
                val actual = move.copy(
                    valid = valid, score = session.score, streak = session.streak,
                    board = board, tray = session.tray.map { it?.name },
                )
                assertEquals(move, actual, "${game.name}, hamle $index")
            }
        }
    }

    @Test
    fun stuckBoardIsReportedToTheScene() {
        val session = duel(listOf(listOf(BlockShapeType.square4x4, BlockShapeType.square4x4, BlockShapeType.square3x3)))
        assertTrue(assertNotNull(session.place(0, GridPoint(2, 2))).didResetBoard)
        assertEquals(false, session.isGameOver)
    }

    @Test
    fun pausedSessionIgnoresMoves() {
        val session = duel(listOf(List(3) { BlockShapeType.single }))
        session.isPaused = true
        assertNull(session.place(0, GridPoint(0, 0)))
        session.isPaused = false
        assertNotNull(session.place(0, GridPoint(0, 0)))
    }
}
