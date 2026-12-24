package com.eminalan.blocknova.game

/** Hiçbir parça sığmayınca ne olur? */
sealed interface StuckRule {
    data object EndGame : StuckRule

    /** Tahta boşalır, ceza düşer, oyun sürer. Skor sıfırın altına inmez. */
    data class ClearBoard(val penalty: Int) : StuckRule
}
