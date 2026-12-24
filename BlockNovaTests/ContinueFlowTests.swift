import Foundation
import Testing
@testable import BlockNova

/// Oyun sonu kartı: ödeme, kayıt ve skor birlikte.
struct ContinueFlowTests {
    private final class ScoreSpy: ScoreSubmitting {
        var sent: [Int] = []
        func submit(_ score: Int, mode: GameMode) { sent.append(score) }
    }

    private final class FakeStore: ContinuePurchasing {
        var price: String? = "₺39,99"
        var result = PurchaseResult.bought
        var onBuy: () -> Void = {}
        func listen() async {}
        func loadProduct() async {}
        func buy() async -> PurchaseResult {
            onBuy()
            return result
        }
    }

    private let defaults = UserDefaults.isolated()
    private let spy = ScoreSpy()
    private let store = FakeStore()
    private let credits: ContinueCredits

    init() {
        credits = ContinueCredits(defaults: defaults)
        store.onBuy = { [credits] in credits.grant("1") }
        GameSaveStore(defaults: defaults).save(SavedGame(
            score: 640,
            board: GameBoard((0..<8).map { row in String((0..<8).map { ($0 + row).isMultiple(of: 2) ? "X" : "." }) }),
            tray: [.square2x2, nil, nil]
        ))
    }

    private var saves: GameSaveStore { GameSaveStore(defaults: defaults) }

    private func makeServices() -> AppServices {
        AppServices(
            saves: saves, highScores: HighScoreStore(defaults: defaults, cloud: nil),
            scores: spy, credits: credits, purchases: store
        )
    }

    /// Kart açılmış oyun.
    private func makeFinishedGame(mode: GameMode = .solo) -> GameScreenModel {
        let model = GameScreenModel(services: makeServices(), theme: .nova, mode: mode)
        model.scene.onGameOver?()
        return model
    }

    private func fail(_ result: PurchaseResult) {
        store.result = result
        store.onBuy = {}
    }

    @Test func buyingContinuesTheGame() async {
        let model = makeFinishedGame()
        #expect(model.continueOffer == .buy(price: "₺39,99"))
        #expect(spy.sent == [640])

        await model.continueGame()
        #expect(model.gameOver == nil)
        #expect(!model.session.isGameOver)
        #expect(credits.available == 0)
        #expect(saves.load()?.continuedWith == "1")
    }

    @Test func continuedScoreIsNeverSubmitted() async {
        let model = makeFinishedGame()
        await model.continueGame()
        model.scene.onGameOver?()
        #expect(spy.sent == [640])
        #expect(model.continueOffer == nil)

        // Uygulama kapanıp açılsa da.
        makeFinishedGame().scene.onGameOver?()
        #expect(spy.sent == [640])
    }

    @Test func cancellingChangesNothing() async {
        fail(.cancelled)
        let model = makeFinishedGame()
        await model.continueGame()
        #expect(model.gameOver != nil)
        #expect(!model.didPurchaseFail)
        #expect(model.continueOffer == .buy(price: "₺39,99"))
        #expect(saves.load()?.score == 640)
    }

    @Test func failureIsShownAndCanBeRetried() async {
        fail(.failed)
        let model = makeFinishedGame()
        await model.continueGame()
        #expect(model.didPurchaseFail)
        #expect(model.continueOffer?.isAvailable == true)
        #expect(saves.load()?.score == 640)
    }

    @Test func waitingForApprovalKeepsTheGame() async {
        fail(.pending)
        let model = makeFinishedGame()
        await model.continueGame()
        #expect(model.continueOffer == .awaitingApproval)
        model.giveUp()
        #expect(saves.load()?.score == 640)

        // Onay gelince oyun kendiliğinden başlamaz, hak kartta görünür.
        credits.grant("1")
        #expect(model.gameOver != nil)
        #expect(model.continueOffer == .credit(count: 1))
    }

    @Test func givingUpDeletesTheGame() {
        makeFinishedGame().giveUp()
        #expect(saves.load() == nil)
    }

    @Test func creditIsUsedBeforeBuying() async {
        credits.grant("0")
        store.onBuy = { Issue.record("Hak varken satın alındı") }
        let model = makeFinishedGame()
        #expect(model.continueOffer == .credit(count: 1))
        await model.continueGame()
        #expect(!model.session.isGameOver)
        #expect(credits.available == 0)
    }

    /// Ödeme sürerken düello daveti kabul edildi.
    @Test func leavingDuringThePurchaseKeepsTheCredit() async {
        let model = makeFinishedGame()
        store.onBuy = { [credits] in
            credits.grant("1")
            #expect(model.continueOffer == .purchasing)
            model.leave()
        }
        await model.continueGame()
        #expect(credits.available == 1)
        #expect(saves.load()?.continuedWith == nil)
        #expect(makeFinishedGame().continueOffer == .credit(count: 1))
    }

    /// Oyun kaydedildi ama hak işaretlenmeden uygulama kapandı.
    @Test func aCreditIsNeverUsedTwice() {
        credits.grant("1")
        #expect(GameSession(saves: saves, highScores: nil, allowsContinue: true).continueGame(with: "1"))
        #expect(credits.available == 1)
        _ = GameScreenModel(services: makeServices(), theme: .nova)
        #expect(credits.available == 0)
    }

    @Test func noButtonWithoutAProduct() {
        store.price = nil
        #expect(makeFinishedGame().continueOffer == nil)
    }

    @Test func challengesCannotBeContinued() {
        credits.grant("1")
        #expect(makeFinishedGame(mode: .challenge).continueOffer == nil)
        #expect(saves.load()?.score == 640)
    }
}
