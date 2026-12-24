/// Oyun bittikten sonra devam edilince ne olur?
nonisolated enum ContinueRules {
    static let clearedRowCount = 3
    /// Aynı oyundaki 1., 2. ve 3. devamın can bedeli. Sonrası yoktur.
    private static let costs = [1, 2, 4]

    /// Sıradaki devamın bedeli; hak kalmadıysa nil.
    static func cost(afterContinues count: Int) -> Int? {
        costs.indices.contains(count) ? costs[count] : nil
    }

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
