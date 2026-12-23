// Oyundaki blok şekilleri. Saf veri: renk ve çizim bilgisi içermez (bkz. UI/Theme).

/// rawValue kayıt dosyasına yazılır; mevcut isimleri değiştirmek eski kayıtları bozar.
nonisolated enum BlockShapeType: String, CaseIterable, Codable, Sendable {
    case single, singleGold
    case horizontal2, horizontal3, horizontal4, horizontal5
    case vertical2, vertical3, vertical4, vertical5
    case square2x2, rect2x3, rect3x2, square3x3, square4x4, rect3x4, rect4x3
    case lShape, jShape, lShapeUp, lShapeUpLeft, lShape4, jShape4
    case miniL, miniJ, miniLUp, cornerShape
    case sShape, zShape
    case lFlat, jFlat, lFlatDown, jFlatDown
    case tUp, tDown, tLeft, tRight
    case sVertical, zVertical
    case bigCornerTopLeft, bigCornerTopRight, bigCornerBottomLeft, bigCornerBottomRight
    case diagonal2Down, diagonal2Up, diagonal3Down, diagonal3Up

    var shape: BlockShape { BlockShape.table[self] ?? BlockShape(type: self) }

    /// Şeklin çizimi: "X" dolu hücre. switch sayesinde yeni tip eklenince burası derleme hatası verir.
    fileprivate var pattern: [String] {
        switch self {
        case .single, .singleGold: ["X"]
        case .horizontal2: ["XX"]
        case .horizontal3: ["XXX"]
        case .horizontal4: ["XXXX"]
        case .horizontal5: ["XXXXX"]
        case .vertical2: ["X", "X"]
        case .vertical3: ["X", "X", "X"]
        case .vertical4: ["X", "X", "X", "X"]
        case .vertical5: ["X", "X", "X", "X", "X"]
        case .square2x2: ["XX", "XX"]
        case .rect2x3: ["XXX", "XXX"]
        case .rect3x2: ["XX", "XX", "XX"]
        case .square3x3: ["XXX", "XXX", "XXX"]
        case .square4x4: ["XXXX", "XXXX", "XXXX", "XXXX"]
        case .rect3x4: ["XXXX", "XXXX", "XXXX"]
        case .rect4x3: ["XXX", "XXX", "XXX", "XXX"]
        case .lShape: ["X.", "X.", "XX"]
        case .jShape: [".X", ".X", "XX"]
        case .lShapeUp: ["XX", "X.", "X."]
        case .lShapeUpLeft: ["XX", ".X", ".X"]
        case .lShape4: ["X.", "X.", "X.", "XX"]
        case .jShape4: [".X", ".X", ".X", "XX"]
        case .miniL: ["X.", "XX"]
        case .miniJ: [".X", "XX"]
        case .miniLUp: ["XX", "X."]
        case .cornerShape: ["XX", ".X"]
        case .sShape: [".XX", "XX."]
        case .zShape: ["XX.", ".XX"]
        case .lFlat: ["X..", "XXX"]
        case .jFlat: ["..X", "XXX"]
        case .lFlatDown: ["XXX", "X.."]
        case .jFlatDown: ["XXX", "..X"]
        case .tUp: [".X.", "XXX"]
        case .tDown: ["XXX", ".X."]
        case .tLeft: [".X", "XX", ".X"]
        case .tRight: ["X.", "XX", "X."]
        case .sVertical: ["X.", "XX", ".X"]
        case .zVertical: [".X", "XX", "X."]
        case .bigCornerTopLeft: ["XXX", "X..", "X.."]
        case .bigCornerTopRight: ["XXX", "..X", "..X"]
        case .bigCornerBottomLeft: ["X..", "X..", "XXX"]
        case .bigCornerBottomRight: ["..X", "..X", "XXX"]
        case .diagonal2Down: ["X.", ".X"]
        case .diagonal2Up: [".X", "X."]
        case .diagonal3Down: ["X..", ".X.", "..X"]
        case .diagonal3Up: ["..X", ".X.", "X.."]
        }
    }
}

nonisolated struct BlockShape: Equatable, Sendable {
    let type: BlockShapeType
    /// Şeklin sol üst köşesine göre dolu hücreler.
    let cells: [GridPoint]
    let rowSpan: Int
    let colSpan: Int

    fileprivate init(type: BlockShapeType) {
        let pattern = type.pattern
        self.type = type
        rowSpan = pattern.count
        colSpan = pattern.first?.count ?? 0
        cells = pattern.enumerated().flatMap { row, line in
            line.enumerated().compactMap { col, mark in
                mark == "X" ? GridPoint(row: row, col: col) : nil
            }
        }
    }

    fileprivate static let table = Dictionary(
        uniqueKeysWithValues: BlockShapeType.allCases.map { ($0, BlockShape(type: $0)) }
    )
}
