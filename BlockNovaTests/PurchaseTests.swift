import Foundation
import StoreKit
import StoreKitTest
import Testing
@testable import BlockNova

struct LifeLedgerTests {
    let defaults = UserDefaults.isolated()

    private func makeLedger(_ defaults: UserDefaults = .isolated()) -> LifeLedger {
        LifeLedger(defaults: defaults, cloud: nil)
    }

    private func pay(_ cost: Int, from ledger: LifeLedger) throws {
        ledger.settle(try #require(ledger.payment(for: cost)))
    }

    /// Apple aynı işlemi birden çok kez gönderebilir.
    @Test func aTransactionIsCountedOnce() throws {
        let ledger = makeLedger(defaults)
        ledger.grant("7", lives: 5)
        ledger.grant("7", lives: 5)
        #expect(ledger.available == 5)

        try pay(2, from: ledger)
        ledger.grant("7", lives: 5)
        #expect(ledger.available == 3)
        #expect(makeLedger(defaults).available == 3)
    }

    @Test func aPaymentCanUseSeveralPurchases() throws {
        let ledger = makeLedger()
        ledger.grant("1", lives: 1)
        ledger.grant("2", lives: 5)
        #expect(ledger.payment(for: 7) == nil)

        let payment = try #require(ledger.payment(for: 4))
        #expect(ledger.available == 6)
        ledger.settle(payment)
        ledger.settle(payment)
        #expect(ledger.available == 2)
    }

    @Test func refundTakesOnlyUnusedLives() throws {
        let ledger = makeLedger()
        ledger.grant("1", lives: 5)
        try pay(2, from: ledger)
        ledger.revoke("1")
        ledger.grant("1", lives: 5)
        #expect(ledger.available == 0)

        // Yeni alınan can eski iadeye gitmez.
        ledger.grant("2", lives: 1)
        #expect(ledger.available == 1)
    }

    @Test func twoDevicesAgreeInAnyOrder() throws {
        let phoneDefaults = UserDefaults.isolated(), padDefaults = UserDefaults.isolated()
        let phone = makeLedger(phoneDefaults), pad = makeLedger(padDefaults)
        phone.grant("1", lives: 5)
        try pay(2, from: phone)
        pad.grant("1", lives: 5)
        pad.grant("2", lives: 1)
        try pay(1, from: pad)

        let fromPhone = try #require(phoneDefaults.data(forKey: LifeLedger.key))
        let fromPad = try #require(padDefaults.data(forKey: LifeLedger.key))
        phone.merge(fromPad)
        pad.merge(fromPhone)
        #expect(phone.available == 4)
        #expect(pad.available == 4)

        // Silinip yeniden kurulan uygulama.
        let reinstalled = makeLedger()
        reinstalled.merge(try #require(padDefaults.data(forKey: LifeLedger.key)))
        #expect(reinstalled.available == 4)
    }

    @Test func unreadableDataChangesNothing() {
        let ledger = makeLedger()
        ledger.grant("1", lives: 1)
        ledger.merge(Data("bozuk".utf8))
        #expect(ledger.available == 1)
    }
}

/// Temiz kurulumda ilk `SKTestSession`, ayarını kaydetmeden önce mağazaya bağlanır; o süreçteki satın alma
/// Sandbox'a gider ve Apple girişi bekler. Bu yüzden satın alma testleri ilk kurulumda atlanır, sonra çalışır.
/// Mağazayı ilk kurulumda `storeStartsEmpty` hazırlar.
nonisolated private let isStoreReady: Bool = {
    let key = "test-store-is-ready"
    defer { UserDefaults.standard.set(true, forKey: key) }
    return UserDefaults.standard.bool(forKey: key)
}()

nonisolated private let firstInstall: Comment = "Test mağazası ilk kurulumda hazır değil, testleri bir kez daha çalıştır"

/// Apple'ın yerel test mağazasıyla gerçek StoreKit akışı. Mağaza ortak olduğu için sırayla çalışır.
/// Bu mağaza kapatılmış işlemin iadesini bildirmez; iade Sandbox hesabıyla denenir.
@Suite(.serialized, .timeLimit(.minutes(1)))
struct PurchaseServiceTests {
    private let lives = LifeLedger(defaults: .isolated(), cloud: nil)
    private let store: SKTestSession

    init() throws {
        let file = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "BlockNova.storekit")
        store = try SKTestSession(contentsOf: file)
        store.resetToDefaultState()
        store.clearTransactions()
        store.disableDialogs = true
    }

    private func makeService() async throws -> PurchaseService {
        let service = PurchaseService(lives: lives)
        await service.loadProducts()
        _ = try #require(service.price(of: .single, quantity: 1))
        _ = try #require(service.price(of: .five, quantity: 1))
        return service
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        for _ in 0..<100 where !condition() { try await Task.sleep(for: .milliseconds(50)) }
        #expect(condition())
    }

    /// Dinleyiciyle çalışan test, işlemi kapanmadan bitmemeli. Mağaza numaraları her testte baştan başlar;
    /// geç kalan `finish` sonraki testin aynı numaralı ödemesini kapatırdı.
    private func whileListening(_ service: PurchaseService, _ body: () async throws -> Void) async throws {
        let listener = Task { await service.listen() }
        defer { listener.cancel() }
        try await body()
        for _ in 0..<100 {
            guard await hasUnfinishedTransaction() else { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(await !hasUnfinishedTransaction())
        listener.cancel()
        await listener.value
    }

    private func hasUnfinishedTransaction() async -> Bool {
        for await _ in Transaction.unfinished { return true }
        return false
    }

    @Test func storeStartsEmpty() {
        #expect(store.allTransactions().isEmpty)
    }

    @Test(.enabled(if: isStoreReady, firstInstall)) func buyingGivesALifeAndFinishesTheTransaction() async throws {
        let service = try await makeService()
        #expect(await service.buy(.single, quantity: 1) == .bought)
        #expect(lives.available == 1)
        #expect(store.allTransactions().count == 1)
        for await _ in Transaction.unfinished { Issue.record("İşlem kapatılmadı") }
    }

    @Test(.enabled(if: isStoreReady, firstInstall)) func quantityAndPackGiveTheRightNumberOfLives() async throws {
        let service = try await makeService()
        #expect(service.price(of: .single, quantity: 4)?.contains("79,96") == true)
        #expect(await service.buy(.single, quantity: 4) == .bought)
        #expect(lives.available == 4)
        #expect(await service.buy(.five, quantity: 1) == .bought)
        #expect(lives.available == 9)
        #expect(store.allTransactions().count == 2)
    }

    @Test(.enabled(if: isStoreReady, firstInstall)) func failedPurchaseGivesNothing() async throws {
        let service = try await makeService()
        try await store.setSimulatedError(.generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .purchase)
        #expect(await service.buy(.single, quantity: 1) == .failed)
        #expect(lives.available == 0)
    }

    @Test(.enabled(if: isStoreReady, firstInstall)) func parentApprovalArrivesLater() async throws {
        store.askToBuyEnabled = true
        let service = try await makeService()
        try await whileListening(service) {
            #expect(await service.buy(.single, quantity: 1) == .pending)
            #expect(lives.available == 0)

            let waiting = try #require(store.allTransactions().first)
            try store.approveAskToBuyTransaction(identifier: waiting.identifier)
            try await waitUntil { lives.available == 1 }
        }
    }

    /// Uygulama, ödemeden sonra hak yazılmadan kapandı.
    @Test(.enabled(if: isStoreReady, firstInstall)) func unfinishedPurchaseIsDeliveredAtLaunch() async throws {
        _ = try await store.buyProduct(identifier: LifePack.single.rawValue)
        try await whileListening(PurchaseService(lives: lives)) {
            try await waitUntil { lives.available == 1 }
        }
    }
}
