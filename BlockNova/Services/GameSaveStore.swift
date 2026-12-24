// Yarım kalan oyunu UserDefaults'ta saklar. 1.0.4 ve öncesinin kayıtlarını da okur.

import Foundation
import OSLog

nonisolated struct SavedGame: Equatable, Sendable {
    var score: Int
    var board: GameBoard
    var tray: [BlockShapeType?]
    var streak = 0
    var movesSinceClear = 0
    var recordToBeat: Int?
    var continueCount = 0
    var lastPayment: LifePayment?
}

nonisolated extension SavedGame: Codable {
    private enum CodingKeys: String, CodingKey {
        case score, board, tray, streak, movesSinceClear, recordToBeat, continueCount, lastPayment
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // Bilinmeyen parça adı (ileride kaldırılırsa) tüm kaydı bozmasın diye String okunur.
        let rows = try container.decode([[String?]].self, forKey: .board)
        let trayNames = try container.decode([String?].self, forKey: .tray)

        score = try container.decode(Int.self, forKey: .score)
        board = GameBoard(rows: rows) { BlockShapeType(rawValue: $0) }
        tray = trayNames.map { $0.flatMap(BlockShapeType.init(rawValue:)) }
        streak = try container.decode(Int.self, forKey: .streak)
        movesSinceClear = try container.decode(Int.self, forKey: .movesSinceClear)
        recordToBeat = try container.decodeIfPresent(Int.self, forKey: .recordToBeat)
        // 1.1.0 ve öncesinde devam yoktu.
        continueCount = try container.decodeIfPresent(Int.self, forKey: .continueCount) ?? 0
        lastPayment = try container.decodeIfPresent(LifePayment.self, forKey: .lastPayment)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        let rows = (0..<GameBoard.size).map { row in
            (0..<GameBoard.size).map { board[GridPoint(row: row, col: $0)]?.rawValue }
        }
        try container.encode(score, forKey: .score)
        try container.encode(rows, forKey: .board)
        try container.encode(tray.map { $0?.rawValue }, forKey: .tray)
        try container.encode(streak, forKey: .streak)
        try container.encode(movesSinceClear, forKey: .movesSinceClear)
        try container.encodeIfPresent(recordToBeat, forKey: .recordToBeat)
        try container.encode(continueCount, forKey: .continueCount)
        try container.encodeIfPresent(lastPayment, forKey: .lastPayment)
    }
}

nonisolated private extension GameBoard {
    init(rows: [[String?]], tile: (String) -> BlockShapeType?) {
        self.init()
        for (row, columns) in rows.enumerated() {
            for (col, value) in columns.enumerated() {
                self[GridPoint(row: row, col: col)] = value.flatMap(tile)
            }
        }
    }
}

final class GameSaveStore {
    static let key = "BlockNova_SavedGame_v2"
    static let legacyKey = "BlockNova_SavedGameState"

    private let defaults: UserDefaults
    private let logger = Logger(subsystem: "BlockNova", category: "Save")

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func save(_ game: SavedGame) {
        do {
            defaults.set(try JSONEncoder().encode(game), forKey: Self.key)
            defaults.removeObject(forKey: Self.legacyKey)
        } catch {
            logger.error("Oyun kaydedilemedi: \(error.localizedDescription)")
        }
    }

    func load() -> SavedGame? {
        do {
            if let data = defaults.data(forKey: Self.key) {
                return try JSONDecoder().decode(SavedGame.self, from: data)
            }
            if let data = defaults.data(forKey: Self.legacyKey) {
                return try JSONDecoder().decode(LegacySavedGame.self, from: data).migrated
            }
        } catch {
            logger.error("Bozuk kayıt silindi: \(error.localizedDescription)")
            delete()
        }
        return nil
    }

    func delete() {
        defaults.removeObject(forKey: Self.key)
        defaults.removeObject(forKey: Self.legacyKey)
    }
}

/// 1.0.4 ve öncesi: hücreler tip yerine renk koduyla kaydediliyordu.
nonisolated private struct LegacySavedGame: Decodable {
    let score: Int
    let gridColors: [[String?]]
    let currentPieceTypes: [String]

    var migrated: SavedGame {
        SavedGame(
            score: score,
            // Tanınmayan renk de dolu hücredir; boşaltmak oyuncunun tahtasını değiştirirdi.
            board: GameBoard(rows: gridColors) { Self.typesByColor[$0.uppercased()] ?? .single },
            tray: currentPieceTypes.map(BlockShapeType.init(rawValue:))
        )
    }

    private static let typesByColor: [String: BlockShapeType] = [
        "#FF4668": .single, "#FFD93A": .singleGold,
        "#FF7B1A": .horizontal2, "#FFE14A": .horizontal3, "#00D9FF": .horizontal4, "#19CFFF": .horizontal5,
        "#2CFF94": .vertical2, "#2D8CFF": .vertical3, "#71F000": .vertical4, "#42E85C": .vertical5,
        "#8A5CFF": .square2x2, "#FFBF3A": .rect2x3, "#FF9A2A": .rect3x2, "#FF2F52": .square3x3,
        "#FF8A00": .square4x4, "#9F5DFF": .rect3x4, "#F3C700": .rect4x3,
        "#FF4FB8": .lShape, "#00E7F3": .jShape, "#6A2BFF": .lShapeUp, "#24A9FF": .lShapeUpLeft,
        "#FF4F94": .lShape4, "#37F58A": .jShape4,
        "#FF5FD3": .miniL, "#4EEBFF": .miniJ, "#FF8A2A": .miniLUp, "#A56FFF": .cornerShape,
        "#45F95E": .sShape, "#D45DFF": .zShape,
    ]
}
