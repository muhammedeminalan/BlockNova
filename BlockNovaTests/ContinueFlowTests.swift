import Foundation
import Testing
@testable import BlockNova

/// Oyun sonu kartı: ödeme, kayıt ve skor birlikte.
struct ContinueFlowTests {
    private final class ScoreSpy: ScoreSubmitting {
        var sent: [Int] = []
        func submit(_ score: Int, mode: GameMode) { sent.append(score) }
    }

    private final class FakeStore: LifePurchasing {
        var isOpen = true
        private(set) var bought: [Int] = []
        var result = PurchaseResult.bought
        var onBuy: () -> Void = {}
        func listen() async {}
        func loadProducts() async {}
        func price(of pack: LifePack, quantity: Int) -> String? { isOpen ? "₺\(quantity * 20)" : nil }
        func buy(_ pack: LifePack, quantity: Int) async -> PurchaseResult {
            bought.append(pack.lives * quantity)
            onBuy()
            return result
        }
    }

    private let defaults = UserDefaults.isolated()
    private let spy = ScoreSpy()
    private let store = FakeStore()
    private let lives: LifeLedger

    init() {
        lives = LifeLedger(defaults: defaults, cloud: nil)
        store.onBuy = { [lives] in lives.grant("1", lives: 1) }
        saveFinishedGame()
    }

    private func saveFinishedGame(continueCount: Int = 0) {
        saves.save(SavedGame(
            score: 640,
            board: GameBoard((0..<8).map { row in String((0..<8).map { ($0 + row).isMultiple(of: 2) ? "X" : "." }) }),
            tray: [.square2x2, nil, nil],
            continueCount: continueCount
        ))
    }

    private var saves: GameSaveStore { GameSaveStore(defaults: defaults) }

    private func makeServices() -> AppServices {
        AppServices(
            saves: saves, highScores: HighScoreStore(defaults: defaults, cloud: nil),
            scores: spy, lives: lives, purchases: store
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
        #expect(model.continueOffer == .buy(price: "₺20", cost: 1, owned: 0))
        #expect(spy.sent == [640])

        await model.continueGame()
        #expect(model.gameOver == nil)
        #expect(!model.session.isGameOver)
        #expect(lives.available == 0)
        #expect(saves.load()?.continueCount == 1)
    }

    @Test func continuedScoreIsNeverSubmitted() async {
        let model = makeFinishedGame()
        await model.continueGame()
        model.scene.onGameOver?()
        #expect(spy.sent == [640])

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
        #expect(model.continueOffer == .buy(price: "₺20", cost: 1, owned: 0))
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

        // Onay gelince oyun kendiliğinden başlamaz, canlar kartta görünür.
        lives.grant("1", lives: 1)
        #expect(model.gameOver != nil)
        #expect(model.continueOffer == .useLives(cost: 1, owned: 1))
    }

    @Test func givingUpDeletesTheGame() {
        makeFinishedGame().giveUp()
        #expect(saves.load() == nil)
    }

    @Test func livesAreUsedBeforeBuying() async {
        lives.grant("0", lives: 1)
        store.onBuy = { Issue.record("Can varken satın alındı") }
        let model = makeFinishedGame()
        #expect(model.continueOffer == .useLives(cost: 1, owned: 1))
        await model.continueGame()
        #expect(!model.session.isGameOver)
        #expect(lives.available == 0)
    }

    /// Ödeme sürerken düello daveti kabul edildi.
    @Test func leavingDuringThePurchaseKeepsTheLives() async {
        let model = makeFinishedGame()
        store.onBuy = { [lives] in
            lives.grant("1", lives: 1)
            #expect(model.continueOffer == .purchasing)
            model.leave()
        }
        await model.continueGame()
        #expect(lives.available == 1)
        #expect(saves.load()?.continueCount == 0)
        #expect(makeFinishedGame().continueOffer == .useLives(cost: 1, owned: 1))
    }

    /// Oyun kaydedildi ama canlar düşülmeden uygulama kapandı.
    @Test func livesAreNeverUsedTwice() {
        lives.grant("1", lives: 1)
        #expect(GameSession(saves: saves, highScores: nil, allowsContinue: true).continueGame(paying: ["1": 1]))
        #expect(lives.available == 1)
        _ = GameScreenModel(services: makeServices(), theme: .nova)
        #expect(lives.available == 0)
    }

    /// Üçüncü devam 4 can ister, oyuncunun 1 canı var.
    @Test func onlyTheMissingLivesAreBought() async {
        saveFinishedGame(continueCount: 2)
        lives.grant("0", lives: 1)
        store.onBuy = { [lives] in lives.grant("1", lives: 3) }
        let model = makeFinishedGame()
        #expect(model.continueOffer == .buy(price: "₺60", cost: 4, owned: 1))
        await model.continueGame()
        #expect(store.bought == [3])
        #expect(!model.session.isGameOver)
        #expect(lives.available == 0)
    }

    @Test func thereIsNoFourthContinue() {
        saveFinishedGame(continueCount: 3)
        lives.grant("0", lives: 9)
        #expect(makeFinishedGame().continueOffer == nil)
        #expect(lives.available == 9)
    }

    @Test func noButtonWithoutAProduct() {
        store.isOpen = false
        #expect(makeFinishedGame().continueOffer == nil)
    }

    @Test func challengesCannotBeContinued() {
        lives.grant("1", lives: 1)
        #expect(makeFinishedGame(mode: .challenge).continueOffer == nil)
        #expect(saves.load()?.score == 640)
    }
}
