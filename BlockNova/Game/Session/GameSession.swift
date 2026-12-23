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
}

@Observable
final class GameSession {
    static let traySize = 3
    /// Seri, bu kadar hamle boyunca hiç çizgi kırılmazsa sıfırlanır.
    static let streakGraceMoves = 3

    private(set) var board = GameBoard()
    private(set) var tray: [BlockShapeType?] = []
    private(set) var score = 0
    private(set) var streak = 0
    private(set) var isGameOver = false

    private var movesSinceClear = 0
    /// Oyun başlarken geçerli olan rekor; "yeni rekor" buna göre belirlenir.
    private var recordToBeat = 0

    @ObservationIgnored private var dispenser: ShapeDispenser
    /// nil ise oyun kaydedilmez ve kayıttan açılmaz.
    @ObservationIgnored private let saves: GameSaveStore?
    private let highScores: HighScoreStore

    var highScore: Int { highScores.best }
    var isNewRecord: Bool { score > recordToBeat }
    /// Şu anki kombonun puan çarpanı.
    var multiplier: Int { ScoreRules.multiplier(forStreak: streak) }
    /// Seri bozulmadan çizgi kırmadan yapılabilecek hamle sayısı.
    var streakMovesLeft: Int { max(0, Self.streakGraceMoves - movesSinceClear) }

    init(saves: GameSaveStore?, highScores: HighScoreStore, dispenser: ShapeDispenser = ShapeDispenser()) {
        self.saves = saves
        self.highScores = highScores
        self.dispenser = dispenser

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
        recordToBeat = highScores.best
        isGameOver = false
        dispenser.reset()
        tray = dispenser.nextSet(for: board)
        saves?.delete()
    }

    /// Geçersiz hamlede nil döner ve hiçbir şey değişmez.
    func place(slot: Int, at origin: GridPoint) -> MoveOutcome? {
        guard !isGameOver, tray.indices.contains(slot), let type = tray[slot] else { return nil }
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
        highScores.record(score)

        let needsDeal = tray.allSatisfy { $0 == nil }
        if needsDeal { tray = dispenser.nextSet(for: board, streak: streak) }

        updateGameOver()
        if isGameOver { saves?.delete() } else { save() }

        return MoveOutcome(
            placed: shape.cells.map { .init(point: origin + $0, type: type) },
            lines: lines,
            cleared: cleared,
            linePoints: linePoints,
            multiplier: multiplier,
            didClearBoard: didClearBoard,
            // İlk oyunda her hamle "rekor" sayılmasın.
            didBreakRecord: !hadBrokenRecord && isNewRecord && recordToBeat > 0,
            didDealNewTray: needsDeal
        )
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

    private func updateGameOver() {
        isGameOver = !tray.contains { type in type.map { board.hasRoom(for: $0.shape) } ?? false }
    }

    private func save() {
        saves?.save(
            SavedGame(
                score: score,
                board: board,
                tray: tray,
                streak: streak,
                movesSinceClear: movesSinceClear,
                recordToBeat: recordToBeat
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
        recordToBeat = saved.recordToBeat ?? highScores.best
        highScores.record(saved.score)

        tray = Array(saved.tray.prefix(Self.traySize))
        tray += Array(repeating: nil, count: Self.traySize - tray.count)
        if tray.allSatisfy({ $0 == nil }) { tray = dispenser.nextSet(for: board) }
        updateGameOver()
        if isGameOver { saves?.delete() }
    }
}
