// Yarım kalan oyunun ve rekorun kaydı. Nereye yazıldığını `KeyValueStore` bilir.

package com.eminalan.blocknova.game

import kotlinx.serialization.Serializable
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.Json

/** Uygulamada SharedPreferences, testte bellek. */
interface KeyValueStore {
    fun read(key: String): String?

    /** null değeri siler. */
    fun write(key: String, value: String?)
}

data class SavedGame(
    val score: Int,
    val board: GameBoard,
    val tray: List<BlockShapeType?>,
    val streak: Int = 0,
    val movesSinceClear: Int = 0,
    val recordToBeat: Int? = null,
)

/** Dosyadaki hali; alan adları iOS ile aynıdır. Parça adları, bilinmeyen ad kaydı bozmasın diye metindir. */
@Serializable
private data class SavedGameFile(
    val score: Int,
    val board: List<List<String?>>,
    val tray: List<String?>,
    val streak: Int,
    val movesSinceClear: Int,
    val recordToBeat: Int? = null,
)

class GameSaveStore(private val store: KeyValueStore) {
    fun save(game: SavedGame) {
        val file = SavedGameFile(
            score = game.score,
            board = GameBoard.allPoints.map { game.board[it]?.name }.chunked(GameBoard.SIZE),
            tray = game.tray.map { it?.name },
            streak = game.streak,
            movesSinceClear = game.movesSinceClear,
            recordToBeat = game.recordToBeat,
        )
        store.write(KEY, json.encodeToString(file))
    }

    /** Bozuk kayıt silinir ve null döner. */
    fun load(): SavedGame? {
        val text = store.read(KEY) ?: return null
        val file = try {
            json.decodeFromString<SavedGameFile>(text)
        } catch (_: SerializationException) {
            delete()
            return null
        }
        val board = GameBoard.allPoints.fold(GameBoard()) { board, point ->
            board.with(point, typeNamed(file.board.getOrNull(point.row)?.getOrNull(point.col)))
        }
        return SavedGame(
            file.score, board, file.tray.map(::typeNamed), file.streak, file.movesSinceClear, file.recordToBeat,
        )
    }

    fun delete() = store.write(KEY, null)

    private fun typeNamed(name: String?) = BlockShapeType.entries.find { it.name == name }

    companion object {
        const val KEY = "saved_game"
        private val json = Json { ignoreUnknownKeys = true }
    }
}

/** Rekor asla küçülmez. */
class HighScoreStore(private val store: KeyValueStore) {
    var best: Int = store.read(KEY)?.toIntOrNull() ?: 0
        private set

    fun record(score: Int) {
        if (score <= best) return
        best = score
        store.write(KEY, score.toString())
    }

    private companion object {
        const val KEY = "high_score"
    }
}
