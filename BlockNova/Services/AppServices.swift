// Uygulama boyunca yaşayan servisler tek yerde kurulur.

import Foundation

final class AppServices {
    let saves: GameSaveStore
    let highScores: HighScoreStore
    let gameCenter: GameCenterService
    let challenges = ChallengeService()
    let matchmaking = MatchmakingService()
    let scores: any ScoreSubmitting
    let lives: LifeLedger
    let purchases: any LifePurchasing
    let duelHistory: DuelHistoryStore
    /// Oda kodlu düellonun sunucusu.
    let rooms: any RoomConnector

    /// `scores`, `purchases` ve `rooms` testte sahteleriyle değiştirilir.
    init(
        saves: GameSaveStore = GameSaveStore(),
        highScores: HighScoreStore = HighScoreStore(),
        scores: (any ScoreSubmitting)? = nil,
        lives: LifeLedger = LifeLedger(),
        purchases: (any LifePurchasing)? = nil,
        rooms: (any RoomConnector)? = nil,
        duelHistory: DuelHistoryStore = DuelHistoryStore()
    ) {
        self.saves = saves
        self.highScores = highScores
        self.lives = lives
        self.duelHistory = duelHistory
        self.rooms = rooms ?? RoomSocket()
        self.purchases = purchases ?? PurchaseService(lives: lives)
        let gameCenter = GameCenterService(highScores: highScores)
        self.gameCenter = gameCenter
        self.scores = scores ?? gameCenter
        gameCenter.onSignIn = { [challenges, matchmaking] in
            challenges.startListening()
            matchmaking.startListening()
        }
    }
}
