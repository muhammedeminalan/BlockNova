// Uygulama boyunca yaşayan servisler tek yerde kurulur.

import Foundation

final class AppServices {
    let saves: GameSaveStore
    let highScores: HighScoreStore
    let gameCenter: GameCenterService

    init(saves: GameSaveStore = GameSaveStore(), highScores: HighScoreStore = HighScoreStore()) {
        self.saves = saves
        self.highScores = highScores
        gameCenter = GameCenterService(highScores: highScores)
    }
}
