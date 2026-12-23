// Tahtanın 64 bitlik hali. Parça dağıtıcısı bir dağıtımda on binlerce olasılık denediği için
// arama GameBoard yerine bunun üstünde yapılır.

nonisolated struct BoardMask: Equatable, Sendable {
    private(set) var bits: UInt64

    init(bits: UInt64 = 0) {
        self.bits = bits
    }

    init(_ board: GameBoard) {
        bits = GameBoard.allPoints.reduce(0) { board[$1] == nil ? $0 : $0 | Self.bit($1) }
    }

    var isEmpty: Bool { bits == 0 }
    var filledCount: Int { bits.nonzeroBitCount }

    func fits(_ piece: UInt64) -> Bool { bits & piece == 0 }

    /// Parçayı koyar, dolan çizgileri siler.
    func placing(_ piece: UInt64) -> (board: BoardMask, lines: Int) {
        let filled = bits | piece
        var cleared: UInt64 = 0
        var lines = 0
        for line in Self.lines where filled & line == line {
            cleared |= line
            lines += 1
        }
        return (BoardMask(bits: filled & ~cleared), lines)
    }

    /// Parçanın boş tahtada durabileceği bütün yerler.
    static func placements(of type: BlockShapeType) -> [UInt64] { placementTable[type] ?? [] }

    private static let placementTable: [BlockShapeType: [UInt64]] = Dictionary(
        uniqueKeysWithValues: BlockShapeType.allCases.map { type in
            let cells = type.shape.cells
            let masks = GameBoard.allPoints
                .filter { origin in cells.allSatisfy { GameBoard.contains(origin + $0) } }
                .map { origin in cells.reduce(UInt64(0)) { $0 | bit(origin + $1) } }
            return (type, masks)
        }
    )

    private static let lines: [UInt64] = {
        let all = 0..<GameBoard.size
        let rows = all.map { row in all.reduce(UInt64(0)) { $0 | bit(GridPoint(row: row, col: $1)) } }
        let cols = all.map { col in all.reduce(UInt64(0)) { $0 | bit(GridPoint(row: $1, col: col)) } }
        return rows + cols
    }()

    private static func bit(_ point: GridPoint) -> UInt64 {
        1 << UInt64(point.row * GameBoard.size + point.col)
    }
}

// MARK: - Arama

nonisolated extension BoardMask {
    /// Parçalar bir sırayla, aradaki kırılmalar da hesaba katılarak, hepsi yerleşebiliyor mu?
    /// `budget` biterse "hayır" der: kanıtlanmamış set dağıtılmaz.
    func canPlaceAll(_ types: [BlockShapeType], budget: inout Int) -> Bool {
        if types.isEmpty { return true }
        for (index, type) in types.enumerated() where types.firstIndex(of: type) == index {
            var rest = types
            rest.remove(at: index)
            for piece in Self.placements(of: type) where fits(piece) {
                budget -= 1
                guard budget > 0 else { return false }
                if placing(piece).board.canPlaceAll(rest, budget: &budget) { return true }
            }
        }
        return false
    }

    /// Bu parçayla tek hamlede en çok kaç çizgi kırılır?
    func bestClear(with type: BlockShapeType) -> Int {
        Self.placements(of: type).reduce(0) { best, piece in
            fits(piece) ? max(best, placing(piece).lines) : best
        }
    }

    /// Tahtayı tamamen boşaltan en çok `depth` parçalık bir dizi arar.
    func emptyingSequence(from types: [BlockShapeType], depth: Int) -> [BlockShapeType]? {
        guard depth > 0 else { return nil }
        var steps: [(type: BlockShapeType, board: BoardMask, rank: Int)] = []
        for type in types {
            for piece in Self.placements(of: type) where fits(piece) {
                let result = placing(piece)
                if result.board.isEmpty { return [type] }
                steps.append((type, result.board, result.lines * 8 - result.board.filledCount))
            }
        }
        // Yalnızca en umut verici birkaç hamle derinleştirilir.
        for step in steps.sorted(by: { $0.rank > $1.rank }).prefix(6) {
            if let rest = step.board.emptyingSequence(from: types, depth: depth - 1) { return [step.type] + rest }
        }
        return nil
    }
}
