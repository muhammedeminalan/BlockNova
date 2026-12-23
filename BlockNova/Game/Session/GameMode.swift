// Oyunun türü. Kurallar ve puanlar ikisinde de aynıdır.

nonisolated enum GameMode: Equatable, Sendable {
    /// Tek kişilik; yarım kalırsa kaydedilir.
    case solo
    /// Meydan okuma denemesi: hep boş tahtayla başlar, kaydedilmez.
    case challenge
}
