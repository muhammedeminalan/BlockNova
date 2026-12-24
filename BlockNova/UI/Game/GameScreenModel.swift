// Oyun ekranının durumu: oturumu, sahneyi, satın almayı ve SwiftUI katmanlarını birbirine bağlar.

import Observation

@Observable
final class GameScreenModel {
    let mode: GameMode
    let session: GameSession
    private(set) var gameOver: GameOverPresentation?
    private(set) var isSceneReady = false
    private(set) var isPurchasing = false
    private(set) var didPurchaseFail = false
    private var isAwaitingApproval = false

    @ObservationIgnored let scene: GameScene
    @ObservationIgnored private let scores: any ScoreSubmitting
    @ObservationIgnored private let credits: ContinueCredits
    @ObservationIgnored private let purchases: any ContinuePurchasing
    @ObservationIgnored private var didSubmit = false
    @ObservationIgnored private var hasLeft = false

    init(services: AppServices, theme: Theme, mode: GameMode = .solo) {
        self.mode = mode
        session = GameSession(
            saves: mode == .solo ? services.saves : nil,
            highScores: services.highScores,
            allowsContinue: mode == .solo
        )
        scene = GameScene(session: session, theme: theme)
        scores = services.scores
        credits = services.credits
        purchases = services.purchases
        // Uygulama, oyun kaydedilip hak işaretlenmeden kapandıysa hak ikinci kez kullanılamasın.
        if let used = session.continuedWith { credits.markUsed(used) }
        scene.onFirstFrame = { [weak self] in self?.isSceneReady = true }
        scene.onGameOver = { [weak self] in self?.finish() }
    }

    func restart() {
        gameOver = nil
        didSubmit = false
        didPurchaseFail = false
        isAwaitingApproval = false
        scene.restart()
    }

    /// Ekrandan çıkarken çağrılır. Yarıda bırakılan meydan okuma da bir denemedir, skoru gönderilir.
    func leave() {
        hasLeft = true
        if mode == .challenge { submitOnce() }
    }

    private func finish() {
        gameOver = GameOverPresentation(
            score: session.score,
            highScore: session.highScore,
            isNewRecord: session.isNewRecord
        )
        // Parayla uzatılan skor sıralamaya girmez.
        if !session.isContinued { submitOnce() }
        if session.canContinue { Task { await purchases.loadProduct() } }
    }

    /// Bir deneme en fazla bir kez gönderilir.
    private func submitOnce() {
        guard !didSubmit else { return }
        didSubmit = true
        scores.submit(session.score, mode: mode)
    }

    // MARK: - Devam et

    /// nil ise kartta düğme yoktur.
    var continueOffer: ContinueOffer? {
        guard gameOver != nil, session.canContinue else { return nil }
        if isPurchasing { return .purchasing }
        if credits.available > 0 { return .credit(count: credits.available) }
        if isAwaitingApproval { return .awaitingApproval }
        return purchases.price.map(ContinueOffer.buy)
    }

    /// Hak varsa onu kullanır, yoksa satın alır.
    func continueGame() async {
        guard let offer = continueOffer, offer.isAvailable else { return }
        didPurchaseFail = false
        if case .buy = offer {
            isPurchasing = true
            let result = await purchases.buy()
            isPurchasing = false
            isAwaitingApproval = result == .pending
            didPurchaseFail = result == .failed
            guard result == .bought else { return }
        }
        // Ödeme sürerken düelloya geçildiyse hak sonraki oyuna kalır.
        guard !hasLeft, let credit = credits.next, scene.continueGame(with: credit) else { return }
        credits.markUsed(credit)
        gameOver = nil
    }

    /// Karttan ana menüye dönüş. Onay bekleniyorsa oyun saklanır, yoksa oyuncu vazgeçmiştir.
    func giveUp() {
        if continueOffer != .awaitingApproval { session.discardFinishedGame() }
    }
}
