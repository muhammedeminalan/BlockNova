/// Oda kodunun biçimi. Karışan I, L, O, 0 ve 1 kullanılmaz.
nonisolated enum RoomCode {
    static let length = 6
    private static let alphabet = Set("ABCDEFGHJKMNPQRSTUVWXYZ23456789")

    /// Yazılan ya da yapıştırılan metinden geçerli karakterleri alır.
    static func clean(_ text: String) -> String {
        String(text.uppercased().filter(alphabet.contains).prefix(length))
    }
}
