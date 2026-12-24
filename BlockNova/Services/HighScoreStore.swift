// Rekoru cihazda ve iCloud'da saklar; büyük olan kazanır, rekor asla küçülmez.
//
// İki rekor vardır: `ranked` Game Center'a gider, `best` oyuncunun gördüğüdür. Parayla devam edilen
// oyunun skoru yalnızca `best`'i büyütür; yoksa sıralama satın alınabilirdi.

import Foundation
import Observation

@Observable
final class HighScoreStore {
    // Eski sürümlerle aynı anahtar: değişirse mevcut oyuncuların rekoru sıfırlanır.
    // Başka cihazdaki eski sürüm bunu Game Center'a gönderir; devam edilen skor buraya yazılmaz.
    static let key = "BlockBlast_HighScore"
    static let continuedKey = "BlockNova_ContinuedBest"

    private(set) var ranked: Int
    private var continued: Int

    var best: Int { max(ranked, continued) }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let cloud: NSUbiquitousKeyValueStore?

    init(defaults: UserDefaults = .standard, cloud: NSUbiquitousKeyValueStore? = .default) {
        self.defaults = defaults
        self.cloud = cloud
        ranked = defaults.integer(forKey: Self.key)
        continued = defaults.integer(forKey: Self.continuedKey)
        cloud?.synchronize()
        mergeFromCloud()
    }

    func record(_ score: Int, isContinued: Bool = false) {
        if isContinued {
            guard score > best else { return }
            continued = score
            store(score, forKey: Self.continuedKey)
        } else {
            guard score > ranked else { return }
            ranked = score
            store(score, forKey: Self.key)
        }
    }

    /// Uygulama açık kaldığı sürece başka cihazlardan gelen rekorları dinler.
    func observeCloudChanges() async {
        let changes = NotificationCenter.default
            .notifications(named: NSUbiquitousKeyValueStore.didChangeExternallyNotification)
            .map { _ in () }
        for await _ in changes { mergeFromCloud() }
    }

    private func store(_ score: Int, forKey key: String) {
        defaults.set(score, forKey: key)
        // Sistem uygun zamanda kendisi eşitler; her puanda synchronize() çağrılmaz.
        cloud?.set(Int64(score), forKey: key)
    }

    private func mergeFromCloud() {
        ranked = merged(ranked, forKey: Self.key)
        continued = merged(continued, forKey: Self.continuedKey)
    }

    private func merged(_ local: Int, forKey key: String) -> Int {
        guard let cloud else { return local }
        let remote = Int(cloud.longLong(forKey: key))
        if remote > local {
            defaults.set(remote, forKey: key)
        } else if local > remote {
            cloud.set(Int64(local), forKey: key)
        }
        return max(local, remote)
    }
}
