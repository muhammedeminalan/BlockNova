// Biten düelloların listesi. Yalnızca bu telefonda durur, sunucuya gönderilmez.
// iOS karşılığı: DuelHistoryStore.swift

package com.eminalan.blocknova.game.duel

import com.eminalan.blocknova.game.KeyValueStore
import kotlinx.serialization.Serializable
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.Json

@Serializable
data class DuelRecord(
    /** 1970'ten beri milisaniye. */
    val playedAt: Long,
    val opponentName: String,
    val myScore: Int,
    val opponentScore: Int,
    val outcome: DuelResult.Outcome,
    /** Maçın nasıl bittiği: `score`, `opponent_left`, `opponent_dropped` ya da `you_left`. */
    val reason: String,
)

class DuelHistoryStore(private val store: KeyValueStore) {
    /** En yeni maç başta. */
    var records: List<DuelRecord> = load()
        private set

    /** Sayılmayan maç yazılmaz. */
    fun add(result: DuelResult, opponentName: String, playedAt: Long) {
        if (result.outcome == DuelResult.Outcome.VOID) return
        val record = DuelRecord(playedAt, opponentName, result.myScore, result.opponentScore, result.outcome, result.reason)
        records = (listOf(record) + records).take(LIMIT)
        store.write(KEY, json.encodeToString(records))
    }

    fun count(outcome: DuelResult.Outcome): Int = records.count { it.outcome == outcome }

    fun clear() {
        records = emptyList()
        store.write(KEY, null)
    }

    private fun load(): List<DuelRecord> = try {
        store.read(KEY)?.let { json.decodeFromString<List<DuelRecord>>(it) }.orEmpty()
    } catch (_: SerializationException) {
        emptyList()
    }

    companion object {
        const val KEY = "duel_history"
        const val LIMIT = 500
        private val json = Json { ignoreUnknownKeys = true }
    }
}
