// Rekoru cihazda ve iCloud'da saklar; büyük olan kazanır, rekor asla küçülmez.

import Foundation
import Observation

@Observable
final class HighScoreStore {
    // Eski sürümlerle aynı anahtar: değişirse mevcut oyuncuların rekoru sıfırlanır.
    static let key = "BlockBlast_HighScore"
    static let rankedKey = "BlockNova_RankedBest_v2"

    private(set) var best: Int
    /// Yalnızca bugünkü puan kurallarıyla biten oyunların rekoru. `best` eski kurallardan kalmış
    /// olabilir; liderlik tablosuna o gönderilmez.
    private(set) var rankedBest: Int

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let cloud: NSUbiquitousKeyValueStore?

    init(defaults: UserDefaults = .standard, cloud: NSUbiquitousKeyValueStore? = .default) {
        self.defaults = defaults
        self.cloud = cloud
        best = defaults.integer(forKey: Self.key)
        rankedBest = defaults.integer(forKey: Self.rankedKey)
        cloud?.synchronize()
        mergeFromCloud()
    }

    func record(_ score: Int) {
        guard score > best else { return }
        best = score
        defaults.set(score, forKey: Self.key)
        // Sistem uygun zamanda kendisi eşitler; her puanda synchronize() çağrılmaz.
        cloud?.set(Int64(score), forKey: Self.key)
    }

    func recordRanked(_ score: Int) {
        guard score > rankedBest else { return }
        rankedBest = score
        defaults.set(score, forKey: Self.rankedKey)
    }

    /// Uygulama açık kaldığı sürece başka cihazlardan gelen rekorları dinler.
    func observeCloudChanges() async {
        let changes = NotificationCenter.default
            .notifications(named: NSUbiquitousKeyValueStore.didChangeExternallyNotification)
            .map { _ in () }
        for await _ in changes { mergeFromCloud() }
    }

    private func mergeFromCloud() {
        guard let cloud else { return }
        let remote = Int(cloud.longLong(forKey: Self.key))
        if remote > best {
            record(remote)
        } else if best > remote {
            cloud.set(Int64(best), forKey: Self.key)
        }
    }
}
