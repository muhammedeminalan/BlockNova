// Tek bir oyunun tüm durumu ve kuralları.
//
// Hamle `place` içinde baştan sona çözülür: yerleştir → çizgileri temizle → puanla →
// yeni parça dağıt → oyun bitti mi → kaydet. Sahne yalnızca dönen sonucu canlandırır;
// bu yüzden animasyon sürerken yapılan ikinci hamle çift puan üretemez.

import Foundation
import Observation

/// Bir hamlenin sonucu. Sahne animasyonları buna göre oynatır.
struct MoveOutcome {
    struct Tile: Equatable {
        let point: GridPoint
        let type: BlockShapeType
    }

    let placed: [Tile]
    let lines: CompletedLines
    let cleared: [Tile]
    /// Kırılan çizgilerin puanı; kombo çarpanı ve tahta boşaltma ödülü dahil.
    let linePoints: Int
    let multiplier: Int
    let didClearBoard: Bool
    let didBreakRecord: Bool
    let didDealNewTray: Bool
    /// Hamle kalmadığı için tahta boşaltıldı (yalnızca düello).
    let didResetBoard: Bool
}

@Observable
final class GameSession {
    nonisolated static let traySize = 3
    /// Seri, bu kadar hamle boyunca hiç çizgi kırılmazsa sıfırlanır.
    static let streakGraceMoves = 3

    private(set) var board = GameBoard()
    private(set) var tray: [BlockShapeType?] = []
    private(set) var score = 0
    private(set) var streak = 0
    private(set) var isGameOver = false
    /// Bu oyun kaç kez uzatıldı?
    private(set) var continueCount = 0
    /// Son devamın bedeli.
    private(set) var lastPayment: LifePayment?
    /// Açıkken hamle yapılamaz.
    @ObservationIgnored var isPaused = false

    private var movesSinceClear = 0
    /// Oyun başlarken geçerli olan rekor; "yeni rekor" buna göre belirlenir.
    private var recordToBeat = 0

    @ObservationIgnored private var pieces: any PieceSource
    @ObservationIgnored private let stuckRule: StuckRule
    @ObservationIgnored private let allowsContinue: Bool
    /// nil ise oyun kaydedilmez ve kayıttan açılmaz.
    @ObservationIgnored private let saves: GameSaveStore?
    /// nil ise skor rekora sayılmaz.
    private let highScores: HighScoreStore?

    var highScore: Int { highScores?.best ?? 0 }
    var isNewRecord: Bool { score > recordToBeat }
    var isContinued: Bool { continueCount > 0 }
    /// Biten oyuna devam etmenin can bedeli; devam edilemiyorsa nil.
    var continueCost: Int? {
        isGameOver && allowsContinue ? ContinueRules.cost(afterContinues: continueCount) : nil
    }
    /// Kayıt bu sürede saklanır.
    var canContinue: Bool { continueCost != nil }
    /// Şu anki kombonun puan çarpanı.
    var multiplier: Int { ScoreRules.multiplier(forStreak: streak) }
    /// Seri bozulmadan çizgi kırmadan yapılabilecek hamle sayısı.
    var streakMovesLeft: Int { max(0, Self.streakGraceMoves - movesSinceClear) }

    init(
        saves: GameSaveStore?,
        highScores: HighScoreStore?,
        pieces: any PieceSource = ShapeDispenser(),
        stuckRule: StuckRule = .endGame,
        allowsContinue: Bool = false
    ) {
        self.saves = saves
        self.highScores = highScores
        self.pieces = pieces
        self.stuckRule = stuckRule
        self.allowsContinue = allowsContinue

        if let saved = saves?.load() {
            restore(saved)
        } else {
            restart()
        }
    }

    func restart() {
        board = GameBoard()
        score = 0
        streak = 0
        movesSinceClear = 0
        recordToBeat = highScore
        isGameOver = false
        continueCount = 0
        lastPayment = nil
        pieces.reset()
        tray = pieces.nextSet(for: board, streak: streak)
        saves?.delete()
    }

    /// Geçersiz hamlede nil döner ve hiçbir şey değişmez.
    func place(slot: Int, at origin: GridPoint) -> MoveOutcome? {
        guard !isGameOver, !isPaused, tray.indices.contains(slot), let type = tray[slot] else { return nil }
        let shape = type.shape
        guard board.place(shape, at: origin) else { return nil }
        tray[slot] = nil

        let lines = board.completedLines
        let cleared = lines.cells.compactMap { point in
            board[point].map { MoveOutcome.Tile(point: point, type: $0) }
        }
        board.clear(lines)
        updateStreak(didClear: !lines.isEmpty)

        let hadBrokenRecord = isNewRecord
        let didClearBoard = !lines.isEmpty && board.isEmpty
        var linePoints = ScoreRules.points(forClearing: lines.count) * multiplier
        if didClearBoard { linePoints += ScoreRules.boardClearBonus }
        score += ScoreRules.points(forPlacing: shape.cells.count) + linePoints
        highScores?.record(score, isContinued: isContinued)

        let needsDeal = tray.allSatisfy { $0 == nil }
        if needsDeal { tray = pieces.nextSet(for: board, streak: streak) }

        // Çarpan, sıfırlamadan önceki seriye aittir.
        let moveMultiplier = multiplier
        let didResetBoard = resolveStuck()
        saveOrDelete()

        return MoveOutcome(
            placed: shape.cells.map { .init(point: origin + $0, type: type) },
            lines: lines,
            cleared: cleared,
            linePoints: linePoints,
            multiplier: moveMultiplier,
            didClearBoard: didClearBoard,
            // İlk oyunda her hamle "rekor" sayılmasın.
            didBreakRecord: !hadBrokenRecord && isNewRecord && recordToBeat > 0,
            didDealNewTray: needsDeal,
            didResetBoard: didResetBoard
        )
    }

    /// Biten oyunu sürdürür: en dolu satırlar puan vermeden boşalır, yeni parçalar gelir.
    /// Skor ve kombo korunur. Devam edilemiyorsa false döner ve hiçbir şey değişmez.
    func continueGame(paying payment: LifePayment) -> Bool {
        guard canContinue else { return false }
        continueCount += 1
        lastPayment = payment
        board.clear(CompletedLines(rows: ContinueRules.rowsToClear(on: board)))
        movesSinceClear = 0
        isGameOver = false
        // Dağıtıcı, üç parçanın da bu tahtaya sırayla sığdığını kanıtlar.
        tray = pieces.nextSet(for: board, streak: streak)
        save()
        return true
    }

    /// Oyuncu devam etmek istemedi; biten oyunun kaydı silinir.
    func discardFinishedGame() {
        if isGameOver { saves?.delete() }
    }

    // MARK: - Yardımcılar

    private func updateStreak(didClear: Bool) {
        if didClear {
            streak += 1
            movesSinceClear = 0
        } else {
            movesSinceClear += 1
            if movesSinceClear >= Self.streakGraceMoves { streak = 0 }
        }
    }

    private var hasMove: Bool {
        tray.contains { type in type.map { board.hasRoom(for: $0.shape) } ?? false }
    }

    /// Tahta boşaltıldıysa true döner.
    private func resolveStuck() -> Bool {
        guard !hasMove else { return false }
        switch stuckRule {
        case .endGame:
            isGameOver = true
            return false
        case .clearBoard(let penalty):
            // Her parça boş tahtaya sığar.
            board = GameBoard()
            score = max(0, score - penalty)
            streak = 0
            movesSinceClear = 0
            return true
        }
    }

    private func saveOrDelete() {
        if isGameOver, !canContinue { saves?.delete() } else { save() }
    }

    private func save() {
        saves?.save(
            SavedGame(
                score: score,
                board: board,
                tray: tray,
                streak: streak,
                movesSinceClear: movesSinceClear,
                recordToBeat: recordToBeat,
                continueCount: continueCount,
                lastPayment: lastPayment
            )
        )
    }

    private func restore(_ saved: SavedGame) {
        board = saved.board
        // Eski sürüm, patlama sürerken kaydedince tahtada dolu satır bırakabiliyordu.
        board.clear(board.completedLines)
        score = saved.score
        streak = saved.streak
        movesSinceClear = saved.movesSinceClear
        recordToBeat = saved.recordToBeat ?? highScore
        continueCount = saved.continueCount
        lastPayment = saved.lastPayment
        highScores?.record(saved.score, isContinued: isContinued)

        tray = Array(saved.tray.prefix(Self.traySize))
        tray += Array(repeating: nil, count: Self.traySize - tray.count)
        if tray.allSatisfy({ $0 == nil }) { tray = pieces.nextSet(for: board, streak: streak) }
        _ = resolveStuck()
        saveOrDelete()
    }
}
