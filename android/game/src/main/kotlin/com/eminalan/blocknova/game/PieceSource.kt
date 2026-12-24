package com.eminalan.blocknova.game

/** Tepsiye gelecek parçaların kaynağı. */
interface PieceSource {
    fun reset()
    fun nextSet(board: GameBoard, streak: Int): List<BlockShapeType>
}

/** Verilen üçlüleri sırayla dağıtır, bitince başa döner. Düelloda sırayı sunucu gönderir. */
class ListPieces(private val sets: List<List<BlockShapeType>>) : PieceSource {
    private var dealt = 0

    init {
        require(sets.isNotEmpty() && sets.all { it.size == GameSession.TRAY_SIZE }) { "Parça listesi bozuk" }
    }

    override fun reset() {
        dealt = 0
    }

    override fun nextSet(board: GameBoard, streak: Int): List<BlockShapeType> = sets[dealt++ % sets.size]
}
