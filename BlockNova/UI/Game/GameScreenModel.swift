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
    @ObservationIgnored private let lives: LifeLedger
    @ObservationIgnored private let purchases: any LifePurchasing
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
        lives = services.lives
        purchases = services.purchases
        // Uygulama, oyun kaydedilip canlar düşülmeden kapandıysa aynı canlar ikinci kez kullanılamasın.
        if let payment = session.lastPayment { lives.settle(payment) }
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
        if session.canContinue { Task { await purchases.loadProducts() } }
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
        guard gameOver != nil, let cost = session.continueCost else { return nil }
        if isPurchasing { return .purchasing }
        let owned = lives.available
        if owned >= cost { return .useLives(cost: cost, owned: owned) }
        if isAwaitingApproval { return .awaitingApproval }
        return purchases.price(of: .single, quantity: cost - owned).map { .buy(price: $0, cost: cost, owned: owned) }
    }

    /// Can yetiyorsa onu kullanır, yetmiyorsa eksik kadarını satın alır.
    func continueGame() async {
        guard let offer = continueOffer, offer.isAvailable, let cost = session.continueCost else { return }
        didPurchaseFail = false
        if case .buy = offer {
            isPurchasing = true
            let result = await purchases.buy(.single, quantity: cost - lives.available)
            isPurchasing = false
            isAwaitingApproval = result == .pending
            didPurchaseFail = result == .failed
            guard result == .bought else { return }
        }
        // Ödeme sürerken düelloya geçildiyse canlar oyuncuda kalır.
        guard !hasLeft, let payment = lives.payment(for: cost), scene.continueGame(paying: payment) else { return }
        lives.settle(payment)
        isAwaitingApproval = false
        gameOver = nil
    }

    /// Karttan ana menüye dönüş. Onay bekleniyorsa oyun saklanır, yoksa oyuncu vazgeçmiştir.
    func giveUp() {
        if continueOffer != .awaitingApproval { session.discardFinishedGame() }
    }
}
