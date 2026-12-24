package com.eminalan.blocknova.game

/** "X" dolu hücre; eksik satırlar boş kabul edilir. */
fun boardOf(vararg rows: String): GameBoard =
    rows.foldIndexed(GameBoard()) { row, board, line ->
        line.foldIndexed(board) { col, current, mark ->
            if (mark == 'X') current.with(GridPoint(row, col), BlockShapeType.single) else current
        }
    }

/** Her test kendi boş deposunu kullanır. */
class MemoryStore : KeyValueStore {
    private val values = mutableMapOf<String, String>()
    override fun read(key: String): String? = values[key]
    override fun write(key: String, value: String?) {
        if (value == null) values.remove(key) else values[key] = value
    }
}
