// Puanlar. Asıl kazanç birden çok çizgiyi birlikte kırmaktan ve kombo sürdürmekten gelir.

nonisolated enum ScoreRules {
    /// Kombo çarpanı burada durur; sınırsız olsaydı tek uzun seri bütün rekorları anlamsızlaştırırdı.
    static let maxMultiplier = 8
    /// Tahtayı tamamen boşaltma ödülü.
    static let boardClearBonus = 1000

    static func points(forPlacing cellCount: Int) -> Int {
        max(0, cellCount) * 5
    }

    /// 1 → 100, 2 → 300, 3 → 600, 4 → 1000, 5 → 1500...
    static func points(forClearing lineCount: Int) -> Int {
        lineCount > 0 ? 100 * lineCount * (lineCount + 1) / 2 : 0
    }

    /// Üst üste kaçıncı kırılma ise o kadar katı.
    static func multiplier(forStreak streak: Int) -> Int {
        min(max(1, streak), maxMultiplier)
    }
}
