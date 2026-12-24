// Tepsiye gelecek 3 parçayı seçer. iOS: Game/Logic/ShapeDispenser.swift
//
// 1. Dağıtılan üç parçanın hepsi, doğru sırayla, mutlaka yerleşebilir. Bu aramayla kanıtlanır.
// 2. Zorluk dalgalanır: oyun kolay başlar, zorlaşır, ara ara nefes aldırır.
// 3. Tahta dolunca ya da kombo sürerken çizgi kırabilen setler öne çıkar.
// 4. Tahta boşalmaya yakınsa bazen onu tam boşaltacak parçalar gelir.

package com.eminalan.blocknova.game

import com.eminalan.blocknova.game.BlockShapeType.*
import kotlin.math.PI
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.random.Random

class ShapeDispenser(private val random: Random = Random.Default) : PieceSource {
    private var recent = emptyList<BlockShapeType>()
    private var dealCount = 0

    override fun reset() {
        recent = emptyList()
        dealCount = 0
    }

    override fun nextSet(board: GameBoard, streak: Int): List<BlockShapeType> {
        val mask = BoardMask.of(board)
        val set = finisher(mask) ?: bestCandidate(mask, streak) ?: fallback(mask)
        dealCount += 1
        recent = (recent + set).takeLast(HISTORY_CAPACITY)
        return set.shuffled(random)
    }

    // Set seçimi

    private fun bestCandidate(board: BoardMask, streak: Int): List<BlockShapeType>? {
        val weights = weights()
        val candidates = List(CANDIDATE_COUNT) { randomSet(weights) }
            .filter { board.canPlaceAll(it, BoardMask.SearchBudget(SEARCH_BUDGET)) }
        val first = candidates.firstOrNull() ?: return null
        if (random.nextDouble() >= helpChance(board, streak)) return first
        // Eşitlikte küçük parçalı set: yer açması daha kolaydır.
        return candidates.maxBy { set -> set.sumOf { board.bestClear(it) * 10 - it.shape.cells.size } }
    }

    /** Yardımcı set gelme olasılığı. */
    private fun helpChance(board: BoardMask, streak: Int): Double {
        val fillRatio = board.filledCount.toDouble() / (GameBoard.SIZE * GameBoard.SIZE)
        if (fillRatio >= CROWDED_THRESHOLD) return 0.95
        return (if (streak > 0) 0.75 else 0.6) - 0.25 * difficulty
    }

    private fun finisher(board: BoardMask): List<BlockShapeType>? {
        if (board.isEmpty || board.filledCount > FINISHER_MAX_FILLED || random.nextDouble() >= FINISHER_CHANCE) return null
        val types = BlockShapeType.entries.filter { it.shape.cells.size > 1 }.shuffled(random)
        val sequence = board.emptyingSequence(types, GameSession.TRAY_SIZE) ?: return null
        // Tahta boşaldıktan sonra her parça sığar.
        return filled(sequence, weights())
    }

    /**
     * Hiçbir aday kanıtlanamazsa set, tahtada sırayla denenerek kurulur. Dolu çizgi hep silindiği için
     * tahtada en az 8 boş hücre vardır; bu yüzden tek hücrelik parça her adımda sığar.
     */
    private fun fallback(start: BoardMask): List<BlockShapeType> {
        var board = start
        val set = mutableListOf<BlockShapeType>()
        repeat(GameSession.TRAY_SIZE) {
            val options = BlockShapeType.entries.shuffled(random).mapNotNull { type ->
                BoardMask.placements(type).firstOrNull(board::fits)?.let { type to it }
            }
            val fresh = options.filter { it.first !in set }
            val (type, piece) = fresh.ifEmpty { options }.maxBy { board.linesCompletedBy(it.second) }
            set += type
            board = board.placing(piece)
        }
        return set
    }

    // Rastgele seçim

    private fun randomSet(weights: List<Double>) = filled(emptyList(), weights)

    private fun filled(start: List<BlockShapeType>, weights: List<Double>): List<BlockShapeType> {
        val set = start.toMutableList()
        while (set.size < GameSession.TRAY_SIZE) set += randomType(weights, excluding = set)
        return set
    }

    private fun randomType(weights: List<Double>, excluding: List<BlockShapeType>): BlockShapeType {
        val options = BlockShapeType.entries.filter { it !in excluding }
        var target = random.nextDouble() * options.sumOf { weights[it.ordinal] }
        for (type in options) {
            target -= weights[type.ordinal]
            if (target < 0) return type
        }
        return single
    }

    /** 0 kolay, 1 zor. İlk 35 dağıtımda yükselir, sonra 14 dağıtımlık dalgalarla iner çıkar. */
    private val difficulty: Double
        get() {
            val ramp = min(1.0, dealCount / 35.0)
            val wave = 0.75 + 0.25 * sin(dealCount * 2 * PI / 14)
            return ramp * wave
        }

    /** Sırası `BlockShapeType.entries` ile aynıdır. */
    private fun weights(): List<Double> = BlockShapeType.entries.map { type ->
        val isLarge = type.shape.cells.size >= 5
        val sizeFactor = if (isLarge) 0.5 + 0.9 * difficulty else 1.2 - 0.3 * difficulty
        baseWeight(type) * sizeFactor * REPEAT_PENALTY.pow(recent.count { it == type })
    }

    private companion object {
        const val CANDIDATE_COUNT = 16
        const val SEARCH_BUDGET = 6000
        const val HISTORY_CAPACITY = 6
        const val REPEAT_PENALTY = 0.45
        const val CROWDED_THRESHOLD = 0.38
        const val FINISHER_MAX_FILLED = 24
        const val FINISHER_CHANCE = 0.35

        /** Parçaların gelme sıklığı. Yönleri çok olan şekillerin tek yönü düşük tutulur. */
        fun baseWeight(type: BlockShapeType): Double = when (type) {
            single -> 3.0
            singleGold -> 1.0
            horizontal2, vertical2 -> 5.0
            horizontal3, vertical3 -> 9.0
            horizontal4, vertical4 -> 7.0
            horizontal5, vertical5 -> 4.0
            square2x2 -> 10.0
            rect2x3, rect3x2 -> 6.0
            square3x3 -> 6.0
            rect3x4, rect4x3 -> 0.8
            square4x4 -> 0.3
            miniL, miniJ, miniLUp, cornerShape -> 4.0
            lShape, jShape, lShapeUp, lShapeUpLeft, lFlat, jFlat, lFlatDown, jFlatDown -> 3.0
            lShape4, jShape4 -> 1.0
            tUp, tDown, tLeft, tRight -> 1.6
            sShape, zShape, sVertical, zVertical -> 1.0
            bigCornerTopLeft, bigCornerTopRight, bigCornerBottomLeft, bigCornerBottomRight -> 1.5
            diagonal2Down, diagonal2Up -> 1.0
            diagonal3Down, diagonal3Up -> 0.6
        }
    }
}
