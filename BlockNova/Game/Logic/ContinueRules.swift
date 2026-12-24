/// Oyun bittikten sonra devam edilince ne olur?
nonisolated enum ContinueRules {
    static let clearedRowCount = 3

    /// En dolu satırlar. Eşitlikte alttaki seçilir; aynı tahta hep aynı sonucu verir.
    static func rowsToClear(on board: GameBoard) -> [Int] {
        (0..<GameBoard.size)
            .map { (filled: board.filledCount(inRow: $0), row: $0) }
            .sorted { $0 > $1 }
            .prefix(clearedRowCount)
            .map(\.row)
            .sorted()
    }
}
