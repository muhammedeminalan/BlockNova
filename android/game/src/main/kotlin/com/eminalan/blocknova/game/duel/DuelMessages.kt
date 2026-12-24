// Düello sunucusuyla konuşulan JSON mesajları.
// Asıl tanım sunucu reposundadır: internal/protocol/protocol.go. Alan adları orayla aynı kalmalıdır.

package com.eminalan.blocknova.game.duel

import com.eminalan.blocknova.game.BoardMask
import com.eminalan.blocknova.game.GameBoard
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

/** Telefondan sunucuya. Hangi alanların dolu olduğu `type`a bağlıdır. */
@Serializable
data class ClientMessage(
    val type: String,
    val proto: Int? = null,
    val rules: Int? = null,
    val name: String? = null,
    val code: String? = null,
    val token: String? = null,
    val round: Int? = null,
    val seq: Int? = null,
    val slot: Int? = null,
    val row: Int? = null,
    val col: Int? = null,
    val score: Int? = null,
    val board: String? = null,
) {
    fun encode(): String = duelJson.encodeToString(serializer(), this)
}

/** Sunucudan telefona. Sunucu sıfır ve boş değerleri göndermez; eksik alan sıfır sayılır. */
@Serializable
data class ServerMessage(
    val type: String,
    val code: String = "",
    val token: String = "",
    val expiresMs: Long = 0,
    val name: String = "",
    val connected: Boolean = false,
    val left: Boolean = false,
    val round: Int = 0,
    val countdownMs: Long = 0,
    val durationMs: Long = 0,
    val pieces: List<List<String>> = emptyList(),
    val seq: Int = 0,
    val score: Int = 0,
    val opponentScore: Int = 0,
    val board: String = "",
    val outcome: String = "",
    val reason: String = "",
) {
    companion object {
        /** Bozuk mesajda null döner. */
        fun decode(text: String): ServerMessage? = try {
            duelJson.decodeFromString(serializer(), text)
        } catch (_: IllegalArgumentException) {
            null
        }
    }
}

/** Yeni sunucu fazladan alan gönderirse eski uygulama bozulmasın. */
private val duelJson = Json { ignoreUnknownKeys = true }

/** 16 haneli onaltılık metin; bit = satır × 8 + sütun. */
internal fun GameBoard.toHex(): String = BoardMask.of(this).bits.toULong().toString(16).padStart(16, '0')
