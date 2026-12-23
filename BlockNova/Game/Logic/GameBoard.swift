// 8x8 tahtanın kuralları: yerleştirme, satır/sütun tamamlama, temizleme.
// Arayüzden tamamen bağımsızdır; animasyon süresi oyunun durumunu etkileyemez.

nonisolated struct CompletedLines: Equatable, Sendable {
    var rows: [Int] = []
    var cols: [Int] = []

    var count: Int { rows.count + cols.count }
    var isEmpty: Bool { rows.isEmpty && cols.isEmpty }

    /// Temizlenecek hücreler. Satır-sütun kesişimi yalnızca bir kez yer alır.
    var cells: [GridPoint] {
        let all = 0..<GameBoard.size
        let fromRows = rows.flatMap { row in all.map { GridPoint(row: row, col: $0) } }
        let fromCols = cols.flatMap { col in
            all.filter { !rows.contains($0) }.map { GridPoint(row: $0, col: col) }
        }
        return fromRows + fromCols
    }
}

nonisolated struct GameBoard: Equatable, Sendable {
    static let size = 8

    private var tiles: [BlockShapeType?] = Array(repeating: nil, count: size * size)

    init() {}

    static func contains(_ point: GridPoint) -> Bool {
        (0..<size).contains(point.row) && (0..<size).contains(point.col)
    }

    /// Tahta dışındaki adresler okunurken nil döner, yazılırken yok sayılır.
    subscript(point: GridPoint) -> BlockShapeType? {
        get { Self.contains(point) ? tiles[point.row * Self.size + point.col] : nil }
        set {
            guard Self.contains(point) else { return }
            tiles[point.row * Self.size + point.col] = newValue
        }
    }

    static let allPoints: [GridPoint] = (0..<size).flatMap { row in
        (0..<size).map { GridPoint(row: row, col: $0) }
    }

    var isEmpty: Bool { tiles.allSatisfy { $0 == nil } }

    var fillRatio: Double {
        Double(tiles.count { $0 != nil }) / Double(tiles.count)
    }

    func filledCount(inRow row: Int) -> Int {
        (0..<Self.size).count { self[GridPoint(row: row, col: $0)] != nil }
    }

    func filledCount(inCol col: Int) -> Int {
        (0..<Self.size).count { self[GridPoint(row: $0, col: col)] != nil }
    }

    // MARK: - Yerleştirme

    func canPlace(_ shape: BlockShape, at origin: GridPoint) -> Bool {
        shape.cells.allSatisfy { Self.contains(origin + $0) && self[origin + $0] == nil }
    }

    func placementCount(for shape: BlockShape) -> Int {
        Self.allPoints.count { canPlace(shape, at: $0) }
    }

    func hasRoom(for shape: BlockShape) -> Bool {
        Self.allPoints.contains { canPlace(shape, at: $0) }
    }

    @discardableResult
    mutating func place(_ shape: BlockShape, at origin: GridPoint) -> Bool {
        guard canPlace(shape, at: origin) else { return false }
        for cell in shape.cells { self[origin + cell] = shape.type }
        return true
    }

    // MARK: - Çizgiler

    var completedLines: CompletedLines {
        CompletedLines(
            rows: (0..<Self.size).filter { filledCount(inRow: $0) == Self.size },
            cols: (0..<Self.size).filter { filledCount(inCol: $0) == Self.size }
        )
    }

    /// Sürükleme önizlemesi: parça buraya konursa hangi çizgiler dolar?
    func linesCompleted(byPlacing shape: BlockShape, at origin: GridPoint) -> CompletedLines {
        var copy = self
        return copy.place(shape, at: origin) ? copy.completedLines : CompletedLines()
    }

    mutating func clear(_ lines: CompletedLines) {
        for cell in lines.cells { self[cell] = nil }
    }
}
