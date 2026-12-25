// Düello sunucusuyla konuşulan JSON mesajları.
// Asıl tanım sunucu reposundadır: internal/protocol/protocol.go. Alan adları orayla aynı kalmalıdır.
// Android karşılığı: DuelMessages.kt

import Foundation

/// Telefondan sunucuya. Hangi alanların dolu olduğu `type`a bağlıdır; nil alan gönderilmez.
nonisolated struct RoomClientMessage: Codable, Equatable, Sendable {
    enum Kind: String, Codable, Sendable {
        case create, join, resume, ready, move, done, rematch, leave
    }

    let type: Kind
    var proto: Int?
    var rules: Int?
    var name: String?
    var code: String?
    var token: String?
    var round: Int?
    var seq: Int?
    var slot: Int?
    var row: Int?
    var col: Int?
    var score: Int?
    var board: String?

    func encoded() -> String {
        // Yalnızca sayı ve metin var; çevirme başarısız olamaz.
        guard let data = try? JSONEncoder().encode(self) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }
}

/// Sunucudan telefona. Sunucu sıfır ve boş değerleri göndermez; eksik alan sıfır sayılır.
nonisolated struct RoomServerMessage: Decodable, Equatable, Sendable {
    /// Yeni sunucu yeni bir tür gönderirse eski uygulama onu atlar; bu yüzden metindir.
    let type: String
    var code: String?
    var token: String?
    var name: String?
    var connected: Bool?
    var left: Bool?
    var round: Int?
    var countdownMs: Int?
    var durationMs: Int?
    var pieces: [[String]]?
    var seq: Int?
    var score: Int?
    var opponentScore: Int?
    var board: String?
    var outcome: String?
    var reason: String?

    /// Bozuk mesajda nil döner.
    init?(text: String) {
        guard let message = try? JSONDecoder().decode(Self.self, from: Data(text.utf8)) else { return nil }
        self = message
    }
}

/// Tahta 16 haneli onaltılık metin olarak gider; bit = satır × 8 + sütun.
nonisolated extension BoardMask {
    var hex: String {
        let digits = String(bits, radix: 16)
        return String(repeating: "0", count: 16 - digits.count) + digits
    }
}
