// Tahtanın 64 bitlik hali. Parça dağıtıcısı bir dağıtımda on binlerce olasılık denediği için
// arama GameBoard yerine bunun üstünde yapılır.

package com.eminalan.blocknova.game

@JvmInline
value class BoardMask(val bits: Long) {
    val isEmpty: Boolean get() = bits == 0L
    val filledCount: Int get() = bits.countOneBits()

    fun fits(piece: Long): Boolean = bits and piece == 0L

    /** Parçayı koyar, dolan çizgileri siler. */
    fun placing(piece: Long): BoardMask {
        val filled = bits or piece
        var cleared = 0L
        for (line in lines) if (filled and line == line) cleared = cleared or line
        return BoardMask(filled and cleared.inv())
    }

    /** Parça konunca kaç çizgi dolar? */
    fun linesCompletedBy(piece: Long): Int {
        val filled = bits or piece
        return lines.count { filled and it == it }
    }

    /**
     * Parçalar bir sırayla, aradaki kırılmalar da hesaba katılarak, hepsi yerleşebiliyor mu?
     * Bütçe biterse "hayır" der: kanıtlanmamış set dağıtılmaz.
     */
    fun canPlaceAll(types: List<BlockShapeType>, budget: SearchBudget): Boolean {
        if (types.isEmpty()) return true
        for ((index, type) in types.withIndex()) {
            if (types.indexOf(type) != index) continue
            val rest = types.filterIndexed { other, _ -> other != index }
            for (piece in placements(type)) {
                if (!fits(piece)) continue
                if (!budget.spend()) return false
                if (placing(piece).canPlaceAll(rest, budget)) return true
            }
        }
        return false
    }

    /** Bu parçayla tek hamlede en çok kaç çizgi kırılır? */
    fun bestClear(type: BlockShapeType): Int =
        placements(type).maxOf { if (fits(it)) linesCompletedBy(it) else 0 }

    /** Tahtayı tamamen boşaltan en çok `depth` parçalık bir dizi arar. */
    fun emptyingSequence(types: List<BlockShapeType>, depth: Int): List<BlockShapeType>? {
        if (depth <= 0) return null
        val steps = mutableListOf<Step>()
        for (type in types) {
            for (piece in placements(type)) {
                if (!fits(piece)) continue
                val board = placing(piece)
                if (board.isEmpty) return listOf(type)
                steps += Step(type, board, linesCompletedBy(piece) * 8 - board.filledCount)
            }
        }
        if (depth == 1) return null
        // Yalnızca en umut verici birkaç hamle derinleştirilir.
        for (step in steps.sortedByDescending { it.rank }.take(SEARCH_WIDTH)) {
            step.board.emptyingSequence(types, depth - 1)?.let { return listOf(step.type) + it }
        }
        return null
    }

    private class Step(val type: BlockShapeType, val board: BoardMask, val rank: Int)

    class SearchBudget(private var left: Int) {
        fun spend(): Boolean = --left > 0
    }

    companion object {
        private const val SEARCH_WIDTH = 6

        fun of(board: GameBoard): BoardMask =
            BoardMask(GameBoard.allPoints.fold(0L) { bits, point -> if (board[point] == null) bits else bits or bit(point) })

        /** Parçanın boş tahtada durabileceği bütün yerler. */
        fun placements(type: BlockShapeType): LongArray = placementTable[type.ordinal]

        private val placementTable: List<LongArray> = BlockShapeType.entries.map { type ->
            val cells = type.shape.cells
            GameBoard.allPoints
                .filter { origin -> cells.all { GameBoard.isInside(origin + it) } }
                .map { origin -> cells.fold(0L) { bits, cell -> bits or bit(origin + cell) } }
                .toLongArray()
        }

        private val lines: LongArray = run {
            val all = 0 until GameBoard.SIZE
            val rows = all.map { row -> all.fold(0L) { bits, col -> bits or bit(GridPoint(row, col)) } }
            val cols = all.map { col -> all.fold(0L) { bits, row -> bits or bit(GridPoint(row, col)) } }
            (rows + cols).toLongArray()
        }

        private fun bit(point: GridPoint): Long = 1L shl (point.row * GameBoard.SIZE + point.col)
    }
}
