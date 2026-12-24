// Tek bir oyunun tüm durumu ve kuralları. iOS: Game/Session/GameSession.swift
//
// Hamle `place` içinde baştan sona çözülür: yerleştir → çizgileri temizle → puanla →
// yeni parça dağıt → oyun bitti mi → kaydet. Sahne yalnızca dönen sonucu canlandırır;
// bu yüzden animasyon sürerken yapılan ikinci hamle çift puan üretemez.

package com.eminalan.blocknova.game

/** Bir hamlenin sonucu. Sahne animasyonları buna göre oynatır. */
data class MoveOutcome(
    val placed: List<Tile>,
    val lines: CompletedLines,
    val cleared: List<Tile>,
    /** Kırılan çizgilerin puanı; kombo çarpanı ve tahta boşaltma ödülü dahil. */
    val linePoints: Int,
    val multiplier: Int,
    val didClearBoard: Boolean,
    val didBreakRecord: Boolean,
    val didDealNewTray: Boolean,
    /** Hamle kalmadığı için tahta boşaltıldı (yalnızca düello). */
    val didResetBoard: Boolean,
) {
    data class Tile(val point: GridPoint, val type: BlockShapeType)
}

class GameSession(
    /** null ise oyun kaydedilmez ve kayıttan açılmaz. */
    private val saves: GameSaveStore? = null,
    /** null ise skor rekora sayılmaz. */
    private val highScores: HighScoreStore? = null,
    private val pieces: PieceSource = ShapeDispenser(),
    private val stuckRule: StuckRule = StuckRule.EndGame,
) {
    /** Açıkken hamle yapılamaz. */
    var isPaused = false

    var board = GameBoard()
        private set
    var tray: List<BlockShapeType?> = emptyList()
        private set
    var score = 0
        private set
    var streak = 0
        private set
    var isGameOver = false
        private set

    private var movesSinceClear = 0

    /** Oyun başlarken geçerli olan rekor; "yeni rekor" buna göre belirlenir. */
    private var recordToBeat = 0

    val highScore: Int get() = highScores?.best ?: 0
    val isNewRecord: Boolean get() = score > recordToBeat

    /** Şu anki kombonun puan çarpanı. */
    val multiplier: Int get() = ScoreRules.multiplier(streak)

    /** Seri bozulmadan çizgi kırmadan yapılabilecek hamle sayısı. */
    val streakMovesLeft: Int get() = (STREAK_GRACE_MOVES - movesSinceClear).coerceAtLeast(0)

    init {
        val saved = saves?.load()
        if (saved != null) restore(saved) else restart()
    }

    fun restart() {
        board = GameBoard()
        score = 0
        streak = 0
        movesSinceClear = 0
        recordToBeat = highScore
        isGameOver = false
        pieces.reset()
        tray = pieces.nextSet(board, streak)
        saves?.delete()
    }

    /** Geçersiz hamlede null döner ve hiçbir şey değişmez. */
    fun place(slot: Int, origin: GridPoint): MoveOutcome? {
        if (isGameOver || isPaused) return null
        val shape = tray.getOrNull(slot)?.shape ?: return null
        val placed = board.placing(shape, origin) ?: return null
        tray = tray.mapIndexed { index, type -> if (index == slot) null else type }

        val lines = placed.completedLines
        val cleared = lines.cells.mapNotNull { point -> placed[point]?.let { MoveOutcome.Tile(point, it) } }
        board = placed.clearing(lines)
        updateStreak(didClear = !lines.isEmpty)

        val hadBrokenRecord = isNewRecord
        val didClearBoard = !lines.isEmpty && board.isEmpty
        var linePoints = ScoreRules.pointsForClearing(lines.count) * multiplier
        if (didClearBoard) linePoints += ScoreRules.BOARD_CLEAR_BONUS
        score += ScoreRules.pointsForPlacing(shape.cells.size) + linePoints
        highScores?.record(score)

        val needsDeal = tray.all { it == null }
        if (needsDeal) tray = pieces.nextSet(board, streak)
        // Çarpan, sıfırlamadan önceki seriye aittir.
        val moveMultiplier = multiplier
        val didResetBoard = resolveStuck()
        saveOrDelete()

        return MoveOutcome(
            placed = shape.cells.map { MoveOutcome.Tile(origin + it, shape.type) },
            lines = lines,
            cleared = cleared,
            linePoints = linePoints,
            multiplier = moveMultiplier,
            didClearBoard = didClearBoard,
            // İlk oyunda her hamle "rekor" sayılmasın.
            didBreakRecord = !hadBrokenRecord && isNewRecord && recordToBeat > 0,
            didDealNewTray = needsDeal,
            didResetBoard = didResetBoard,
        )
    }

    private fun updateStreak(didClear: Boolean) {
        if (didClear) {
            streak += 1
            movesSinceClear = 0
        } else {
            movesSinceClear += 1
            if (movesSinceClear >= STREAK_GRACE_MOVES) streak = 0
        }
    }

    private val hasMove: Boolean get() = tray.any { it != null && board.hasRoomFor(it.shape) }

    /** Tahta boşaltıldıysa true döner. */
    private fun resolveStuck(): Boolean {
        isGameOver = false
        if (hasMove) return false
        when (stuckRule) {
            StuckRule.EndGame -> {
                isGameOver = true
                return false
            }
            is StuckRule.ClearBoard -> {
                // Her parça boş tahtaya sığar.
                board = GameBoard()
                score = (score - stuckRule.penalty).coerceAtLeast(0)
                streak = 0
                movesSinceClear = 0
                return true
            }
        }
    }

    private fun saveOrDelete() {
        if (isGameOver) {
            saves?.delete()
        } else {
            saves?.save(SavedGame(score, board, tray, streak, movesSinceClear, recordToBeat))
        }
    }

    private fun restore(saved: SavedGame) {
        board = saved.board.clearing(saved.board.completedLines)
        score = saved.score
        streak = saved.streak
        movesSinceClear = saved.movesSinceClear
        recordToBeat = saved.recordToBeat ?: highScore
        highScores?.record(saved.score)

        tray = List(TRAY_SIZE) { saved.tray.getOrNull(it) }
        if (tray.all { it == null }) tray = pieces.nextSet(board, streak)
        resolveStuck()
        saveOrDelete()
    }

    companion object {
        const val TRAY_SIZE = 3

        /** Seri, bu kadar hamle boyunca hiç çizgi kırılmazsa sıfırlanır. */
        const val STREAK_GRACE_MOVES = 3
    }
}
