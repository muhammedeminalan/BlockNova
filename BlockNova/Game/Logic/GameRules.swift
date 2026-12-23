/// Hiçbir parça sığmayınca ne olur?
nonisolated enum StuckRule: Equatable, Sendable {
    case endGame
    /// Tahta boşalır, ceza düşer, oyun sürer. Skor sıfırın altına inmez.
    case clearBoard(penalty: Int)
}
