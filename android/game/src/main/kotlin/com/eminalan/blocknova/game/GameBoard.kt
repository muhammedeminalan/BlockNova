// 8x8 tahtanın kuralları: yerleştirme, satır/sütun tamamlama, temizleme.
// Arayüzden tamamen bağımsızdır; animasyon süresi oyunun durumunu etkileyemez.

package com.eminalan.blocknova.game

data class CompletedLines(val rows: List<Int> = emptyList(), val cols: List<Int> = emptyList()) {
    val count: Int get() = rows.size + cols.size
    val isEmpty: Boolean get() = count == 0

    /** Temizlenecek hücreler. Satır-sütun kesişimi yalnızca bir kez yer alır. */
    val cells: List<GridPoint>
        get() {
            val all = 0 until GameBoard.SIZE
            val fromRows = rows.flatMap { row -> all.map { GridPoint(row, it) } }
            val fromCols = cols.flatMap { col -> all.filter { it !in rows }.map { GridPoint(it, col) } }
            return fromRows + fromCols
        }
}

/** Değişmez: her hamle yeni bir tahta üretir. */
class GameBoard private constructor(private val tiles: List<BlockShapeType?>) {
    constructor() : this(List(SIZE * SIZE) { null })

    /** Tahta dışındaki adresler için null döner. */
    operator fun get(point: GridPoint): BlockShapeType? =
        if (point in this) tiles[point.row * SIZE + point.col] else null

    operator fun contains(point: GridPoint): Boolean = isInside(point)

    /** Tahta dışındaki adresler yok sayılır. */
    fun with(point: GridPoint, type: BlockShapeType?): GameBoard = with(listOf(point), type)

    private fun with(points: List<GridPoint>, type: BlockShapeType?): GameBoard {
        val copy = tiles.toMutableList()
        for (point in points) if (point in this) copy[point.row * SIZE + point.col] = type
        return GameBoard(copy)
    }

    val isEmpty: Boolean get() = tiles.all { it == null }

    // Yerleştirme

    fun canPlace(shape: BlockShape, origin: GridPoint): Boolean =
        shape.cells.all { origin + it in this && this[origin + it] == null }

    fun hasRoomFor(shape: BlockShape): Boolean = allPoints.any { canPlace(shape, it) }

    /** Parça sığmıyorsa null. */
    fun placing(shape: BlockShape, origin: GridPoint): GameBoard? =
        if (canPlace(shape, origin)) with(shape.cells.map { origin + it }, shape.type) else null

    // Çizgiler

    val completedLines: CompletedLines
        get() {
            val all = 0 until SIZE
            return CompletedLines(
                rows = all.filter { row -> all.all { this[GridPoint(row, it)] != null } },
                cols = all.filter { col -> all.all { this[GridPoint(it, col)] != null } },
            )
        }

    /** Sürükleme önizlemesi: parça buraya konursa hangi çizgiler dolar? */
    fun linesCompletedByPlacing(shape: BlockShape, origin: GridPoint): CompletedLines =
        placing(shape, origin)?.completedLines ?: CompletedLines()

    fun clearing(lines: CompletedLines): GameBoard = if (lines.isEmpty) this else with(lines.cells, null)

    override fun equals(other: Any?): Boolean = other is GameBoard && other.tiles == tiles
    override fun hashCode(): Int = tiles.hashCode()
    override fun toString(): String =
        tiles.chunked(SIZE).joinToString("\n") { row -> row.joinToString("") { if (it == null) "." else "X" } }

    companion object {
        const val SIZE = 8

        val allPoints: List<GridPoint> = List(SIZE * SIZE) { GridPoint(it / SIZE, it % SIZE) }

        fun isInside(point: GridPoint): Boolean = point.row in 0 until SIZE && point.col in 0 until SIZE
    }
}
