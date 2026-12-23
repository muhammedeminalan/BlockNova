import Testing
@testable import BlockNova

struct GameBoardTests {
    @Test func rejectsPlacementOutsideOrOnFilledCells() {
        let board = GameBoard(["X"])
        let line = BlockShapeType.horizontal3.shape
        #expect(!board.canPlace(line, at: GridPoint(0, 0)))
        #expect(!board.canPlace(line, at: GridPoint(0, 6)))
        #expect(!board.canPlace(line, at: GridPoint(-1, 0)))
        #expect(board.canPlace(line, at: GridPoint(0, 5)))
    }

    @Test func crossingRowAndColumnClearTogetherWithoutDuplicates() {
        var board = GameBoard(["XXXXXXXX"] + Array(repeating: "X", count: 7))
        let lines = board.completedLines
        #expect(lines == CompletedLines(rows: [0], cols: [0]))
        #expect(lines.cells.count == 15)
        #expect(Set(lines.cells).count == 15)
        board.clear(lines)
        #expect(board == GameBoard())
    }

    @Test func previewDoesNotChangeBoard() {
        let board = GameBoard(["XXXXX"])
        let lines = board.linesCompleted(byPlacing: BlockShapeType.horizontal3.shape, at: GridPoint(0, 5))
        #expect(lines.rows == [0])
        #expect(board == GameBoard(["XXXXX"]))
    }

    @Test(arguments: BlockShapeType.allCases)
    func everyShapeTouchesItsTopLeftBounds(type: BlockShapeType) {
        let shape = type.shape
        #expect(shape.type == type)
        #expect(!shape.cells.isEmpty)
        #expect(shape.cells.map(\.row).min() == 0)
        #expect(shape.cells.map(\.col).min() == 0)
        #expect(shape.cells.map(\.row).max() == shape.rowSpan - 1)
        #expect(shape.cells.map(\.col).max() == shape.colSpan - 1)
    }
}

struct ShapeDispenserTests {
    @Test(arguments: 0..<200)
    func setIsAlwaysPlayable(seed: UInt64) {
        var generator = SeededGenerator(state: seed)
        var board = GameBoard()
        for point in GameBoard.allPoints where Double.random(in: 0...1, using: &generator) < 0.8 {
            board[point] = .single
        }
        board.clear(board.completedLines)
        var dispenser = ShapeDispenser(generator: generator)
        let set = dispenser.nextSet(for: board)
        #expect(set.count == GameSession.traySize)
        #expect(canPlaceAll(set, on: board))
    }

    /// Dağıtıcının 64 bitlik aramasından bağımsız, oyunun kendi kurallarıyla denetler.
    private func canPlaceAll(_ types: [BlockShapeType], on board: GameBoard) -> Bool {
        types.isEmpty || types.indices.contains { index in
            var rest = types
            let shape = rest.remove(at: index).shape
            return GameBoard.allPoints.contains { origin in
                var next = board
                guard next.place(shape, at: origin) else { return false }
                next.clear(next.completedLines)
                return canPlaceAll(rest, on: next)
            }
        }
    }

    @Test func findsThePiecesThatEmptyTheBoard() throws {
        let board = GameBoard(["XXXXX", "XXXXX"])
        let sequence = try #require(BoardMask(board).emptyingSequence(from: BlockShapeType.allCases, depth: 3))
        #expect(!sequence.isEmpty)
        #expect(canPlaceAll(sequence, on: board))
    }

    @Test func sameSeedGivesSamePieces() {
        var first = ShapeDispenser(generator: SeededGenerator(state: 7))
        var second = ShapeDispenser(generator: SeededGenerator(state: 7))
        for _ in 0..<20 {
            #expect(first.nextSet(for: GameBoard()) == second.nextSet(for: GameBoard()))
        }
    }
}
