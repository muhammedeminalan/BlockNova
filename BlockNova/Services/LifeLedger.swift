// Satın alınan canların defteri. Her Apple işlemi için kaç can verdiğini ve kaçının kullanıldığını tutar.
//
// Kullanılan işlem silinmez: Apple aynı işlemi yeniden gönderebilir ve o zaman ikinci kez can doğmamalıdır.
// Cihazda ve iCloud'da saklanır. İki defter işlem işlem birleşir; sayılar yalnızca büyür, bu yüzden
// birleştirme sırası sonucu değiştirmez ve bakiye eksiye düşmez.

import Foundation
import Observation
import OSLog

/// Bir devamın bedeli: işlem numarası → ödemeden sonra o işlemden kullanılmış can sayısı.
/// Fark değil son değer tutulur; aynı ödeme iki kez işlenirse can bir kez düşer.
typealias LifePayment = [String: Int]

@Observable
final class LifeLedger {
    static let key = "BlockNova_Lives"

    nonisolated private struct Entry: Codable, Equatable {
        var granted = 0
        var used = 0
        var isRefunded = false

        var available: Int { isRefunded ? 0 : max(0, granted - used) }

        func merged(with other: Entry) -> Entry {
            Entry(
                granted: max(granted, other.granted),
                used: max(used, other.used),
                isRefunded: isRefunded || other.isRefunded
            )
        }
    }

    private var entries: [String: Entry] = [:]
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let cloud: NSUbiquitousKeyValueStore?
    @ObservationIgnored private let logger = Logger(subsystem: "BlockNova", category: "Lives")

    init(defaults: UserDefaults = .standard, cloud: NSUbiquitousKeyValueStore? = .default) {
        self.defaults = defaults
        self.cloud = cloud
        if let saved = defaults.data(forKey: Self.key) { entries = decode(saved) ?? [:] }
        cloud?.synchronize()
        mergeFromCloud()
    }

    var available: Int { entries.values.reduce(0) { $0 + $1.available } }

    func grant(_ id: String, lives: Int) {
        merge([id: Entry(granted: lives)])
    }

    /// İade. Kullanılmış canlar geri alınmaz.
    func revoke(_ id: String) {
        merge([id: Entry(isRefunded: true)])
    }

    /// Yeterli can yoksa nil. Defteri değiştirmez.
    func payment(for cost: Int) -> LifePayment? {
        var remaining = cost
        var payment: LifePayment = [:]
        // Sıra sabittir; iki cihaz aynı canı seçerse birleşince bir kez düşer.
        for (id, entry) in entries.sorted(by: { $0.key < $1.key }) where remaining > 0 && entry.available > 0 {
            let taken = min(remaining, entry.available)
            payment[id] = entry.used + taken
            remaining -= taken
        }
        return remaining == 0 ? payment : nil
    }

    func settle(_ payment: LifePayment) {
        merge(payment.mapValues { Entry(used: $0) })
    }

    /// Başka bir cihazın defterini ekler.
    func merge(_ data: Data) {
        if let other = decode(data) { merge(other) }
    }

    /// Uygulama açık kaldığı sürece başka cihazlardan gelen değişiklikleri dinler.
    func observeCloudChanges() async {
        let changes = NotificationCenter.default
            .notifications(named: NSUbiquitousKeyValueStore.didChangeExternallyNotification)
            .map { _ in () }
        for await _ in changes { mergeFromCloud() }
    }

    // MARK: - Yardımcılar

    private func merge(_ other: [String: Entry]) {
        let merged = entries.merging(other) { $0.merged(with: $1) }
        guard merged != entries else { return }
        entries = merged
        guard let data = encoded else { return }
        defaults.set(data, forKey: Self.key)
        cloud?.set(data, forKey: Self.key)
    }

    private func mergeFromCloud() {
        guard let cloud else { return }
        if let data = cloud.data(forKey: Self.key) {
            // Okunamayan defterin (daha yeni bir sürümden gelmiş olabilir) üstüne yazılmaz.
            guard let remote = decode(data) else { return }
            merge(remote)
            if remote != entries { cloud.set(encoded, forKey: Self.key) }
        } else if !entries.isEmpty {
            cloud.set(encoded, forKey: Self.key)
        }
    }

    private var encoded: Data? {
        do {
            return try JSONEncoder().encode(entries)
        } catch {
            logger.error("Can defteri yazılamadı: \(error.localizedDescription)")
            return nil
        }
    }

    private func decode(_ data: Data) -> [String: Entry]? {
        do {
            return try JSONDecoder().decode([String: Entry].self, from: data)
        } catch {
            logger.error("Can defteri okunamadı: \(error.localizedDescription)")
            return nil
        }
    }
}
