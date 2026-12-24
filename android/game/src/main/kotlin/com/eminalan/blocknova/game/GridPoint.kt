package com.eminalan.blocknova.game

/** Tahta üzerindeki tek bir hücrenin adresi. row 0 = en üst, col 0 = en sol. */
data class GridPoint(val row: Int, val col: Int) {
    operator fun plus(other: GridPoint) = GridPoint(row + other.row, col + other.col)
}
