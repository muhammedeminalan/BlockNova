// Game Center girişi, skor gönderimi ve liderlik tablosu.
// Oyun hiçbir adımda Game Center'ı beklemez.

import GameKit
import OSLog

protocol ScoreSubmitting: AnyObject {
    func submit(_ score: Int, mode: GameMode)
}

final class GameCenterService: ScoreSubmitting {
    private static let leaderboardID = "com.novablock.highscore"
    /// Gizli tablo. Her gönderim bir deneme hakkı harcar; açılış eşitlemesi buraya asla skor göndermez.
    private static let challengeLeaderboardID = "com.novablock.challenge"

    static func leaderboardIDs(for mode: GameMode) -> [String] {
        switch mode {
        case .solo: [leaderboardID]
        case .challenge: [leaderboardID, challengeLeaderboardID]
        }
    }

    /// Oyuncu Game Center'a girince bir kez çağrılır.
    var onSignIn: (() -> Void)?

    private let highScores: HighScoreStore
    private var didSignIn = false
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
            guard !didSignIn else { return }
            didSignIn = true
            onSignIn?()
        } else if let errorMessage {
            logger.info("Game Center girişi yapılmadı: \(errorMessage)")
        }
    }

    func submit(_ score: Int, mode: GameMode) {
        guard isSignedIn, score > 0 else { return }
        // Ayrı ayrı gider: bir tablodaki hata diğerinin skorunu düşürmesin.
        for id in Self.leaderboardIDs(for: mode) {
            Task {
                do {
                    try await GKLeaderboard.submitScore(
                        score, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [id]
                    )
                } catch {
                    logger.error("Skor gönderilemedi (\(id)): \(error.localizedDescription)")
                }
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

    /// Game Center ile cihaz rekorunu iki yönde eşitler (çevrimdışı kırılan rekor da gönderilir).
    private func syncBestScore() async {
        do {
            guard let board = try await GKLeaderboard.loadLeaderboards(IDs: [Self.leaderboardID]).first
            else { return }
            let (entry, _) = try await board.loadEntries(for: [GKLocalPlayer.local], timeScope: .allTime)
            let remote = entry?.score ?? 0
            highScores.record(remote)
            if highScores.best > remote { submit(highScores.best, mode: .solo) }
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
