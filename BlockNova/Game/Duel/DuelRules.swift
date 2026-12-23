nonisolated enum DuelRules {
    /// Mesaj biçimi, puanlar ya da `SharedPieceSequence` değişirse artırılır; farklı sürümler eşleşmez.
    static let version = 1
    static let duration: Duration = .seconds(120)
    static let countdown = 3
    static let stuckPenalty = 250
    static let connectTimeout: Duration = .seconds(30)
    /// Kopan rakip ve gelmeyen son skor bu kadar beklenir.
    static let reconnectGrace: Duration = .seconds(10)
}
