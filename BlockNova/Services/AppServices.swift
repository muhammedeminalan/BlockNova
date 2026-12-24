// Uygulama boyunca yaşayan servisler tek yerde kurulur.

import Foundation

final class AppServices {
    let saves: GameSaveStore
    let highScores: HighScoreStore
    let gameCenter: GameCenterService
    let challenges = ChallengeService()
    let matchmaking = MatchmakingService()
    let scores: any ScoreSubmitting
    let credits: ContinueCredits
    let purchases: any ContinuePurchasing

    /// `scores` ve `purchases` testte sahteleriyle değiştirilir.
    init(
        saves: GameSaveStore = GameSaveStore(),
        highScores: HighScoreStore = HighScoreStore(),
        scores: (any ScoreSubmitting)? = nil,
        credits: ContinueCredits = ContinueCredits(),
        purchases: (any ContinuePurchasing)? = nil
    ) {
        self.saves = saves
        self.highScores = highScores
        self.credits = credits
        self.purchases = purchases ?? PurchaseService(credits: credits)
        let gameCenter = GameCenterService(highScores: highScores)
        self.gameCenter = gameCenter
        self.scores = scores ?? gameCenter
        gameCenter.onSignIn = { [challenges, matchmaking] in
            challenges.startListening()
            matchmaking.startListening()
        }
    }
}
