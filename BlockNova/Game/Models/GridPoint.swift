// Tahta üzerindeki tek bir hücrenin adresi. row 0 = en üst, col 0 = en sol.

nonisolated struct GridPoint: Hashable, Codable, Sendable {
    let row: Int
    let col: Int

    static func + (lhs: GridPoint, rhs: GridPoint) -> GridPoint {
        GridPoint(row: lhs.row + rhs.row, col: lhs.col + rhs.col)
    }
}
