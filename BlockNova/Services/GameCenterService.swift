// Game Center girişi, skor gönderimi ve liderlik tablosu.
// Oyun hiçbir adımda Game Center'ı beklemez.

import GameKit
import OSLog

final class GameCenterService {
    /// 1.1.0'da kombo çarpanıyla puanlar değişti. Eski tablo ("com.novablock.highscore") 1.0.4 ve öncesinin.
    private static let leaderboardID = "com.novablock.highscore.v2"

    private let highScores: HighScoreStore
    private let logger = Logger(subsystem: "BlockNova", category: "GameCenter")

    init(highScores: HighScoreStore) {
        self.highScores = highScores
    }

    var isSignedIn: Bool { GKLocalPlayer.local.isAuthenticated }

    func signIn() {
        // Handler herhangi bir thread'den çağrılabilir; bu yüzden açıkça @Sendable.
        GKLocalPlayer.local.authenticateHandler = { @Sendable [weak self] controller, error in
            let message = error?.localizedDescription
            Task { @MainActor in
                self?.handleSignIn(controller: controller, errorMessage: message)
            }
        }
    }

    private func handleSignIn(controller: UIViewController?, errorMessage: String?) {
        if let controller {
            UIApplication.shared.topViewController?.present(controller, animated: true)
        } else if isSignedIn {
            Task { await syncBestScore() }
        } else if let errorMessage {
            logger.info("Game Center girişi yapılmadı: \(errorMessage)")
        }
    }

    /// Giriş yoksa skor cihazda bekler, girişte gönderilir.
    func submit(_ score: Int) {
        highScores.recordRanked(score)
        guard isSignedIn, score > 0 else { return }
        Task {
            do {
                try await GKLeaderboard.submitScore(
                    score,
                    context: 0,
                    player: GKLocalPlayer.local,
                    leaderboardIDs: [Self.leaderboardID]
                )
            } catch {
                logger.error("Skor gönderilemedi: \(error.localizedDescription)")
            }
        }
    }

    /// Giriş yoksa false döner; ekran kullanıcıya bunu söyler.
    func showLeaderboard() -> Bool {
        guard isSignedIn else { return false }
        GKAccessPoint.shared.trigger(
            leaderboardID: Self.leaderboardID,
            playerScope: .global,
            timeScope: .allTime
        ) { @Sendable in }
        return true
    }

    /// Tablodaki skoru cihaza alır, çevrimdışı biten oyunun skorunu tabloya gönderir.
    private func syncBestScore() async {
        do {
            guard let board = try await GKLeaderboard.loadLeaderboards(IDs: [Self.leaderboardID]).first
            else { return }
            let (entry, _) = try await board.loadEntries(for: [GKLocalPlayer.local], timeScope: .allTime)
            let remote = entry?.score ?? 0
            highScores.record(remote)
            if highScores.rankedBest > remote { submit(highScores.rankedBest) }
        } catch {
            logger.info("Rekor eşitlenemedi: \(error.localizedDescription)")
        }
    }
}

private extension UIApplication {
    var topViewController: UIViewController? {
        let window = connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first
        var top = window?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}
