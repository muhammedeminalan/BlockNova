package com.eminalan.blocknova.game

/** Puanlar. Asıl kazanç birden çok çizgiyi birlikte kırmaktan ve kombo sürdürmekten gelir. */
object ScoreRules {
    /** Kombo çarpanı burada durur; sınırsız olsaydı tek uzun seri bütün rekorları anlamsızlaştırırdı. */
    const val MAX_MULTIPLIER = 8

    /** Tahtayı tamamen boşaltma ödülü. */
    const val BOARD_CLEAR_BONUS = 1000

    fun pointsForPlacing(cellCount: Int): Int = cellCount * 5

    /** 1 → 100, 2 → 300, 3 → 600, 4 → 1000, 5 → 1500... */
    fun pointsForClearing(lineCount: Int): Int = 100 * lineCount * (lineCount + 1) / 2

    /** Üst üste kaçıncı kırılma ise o kadar katı. */
    fun multiplier(streak: Int): Int = streak.coerceIn(1, MAX_MULTIPLIER)
}
