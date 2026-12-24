import Foundation
import StoreKit
import StoreKitTest
import Testing
@testable import BlockNova

struct ContinueCreditsTests {
    let defaults = UserDefaults.isolated()

    /// Apple aynı işlemi birden çok kez gönderebilir.
    @Test func aTransactionGivesOneCredit() {
        let credits = ContinueCredits(defaults: defaults)
        credits.grant("7")
        credits.grant("7")
        #expect(credits.available == 1)

        credits.markUsed("7")
        credits.grant("7")
        #expect(credits.available == 0)
        #expect(credits.next == nil)

        let reopened = ContinueCredits(defaults: defaults)
        reopened.grant("7")
        #expect(reopened.available == 0)
    }

    @Test func unusedCreditSurvivesRelaunch() {
        ContinueCredits(defaults: defaults).grant("7")
        #expect(ContinueCredits(defaults: defaults).next == "7")
    }

    @Test func refundRemovesOnlyUnusedCredits() {
        let credits = ContinueCredits(defaults: defaults)
        credits.grant("1")
        credits.revoke("1")
        credits.grant("1")
        #expect(credits.available == 0)

        credits.grant("2")
        credits.markUsed("2")
        credits.revoke("2")
        credits.grant("2")
        #expect(credits.available == 0)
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
    private let credits = ContinueCredits(defaults: .isolated())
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
        let service = PurchaseService(credits: credits)
        await service.loadProduct()
        _ = try #require(service.price)
        return service
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        for _ in 0..<100 where !condition() { try await Task.sleep(for: .milliseconds(50)) }
        #expect(condition())
    }

    @Test func storeStartsEmpty() {
        #expect(store.allTransactions().isEmpty)
    }

    @Test(.enabled(if: isStoreReady, firstInstall)) func buyingGivesACreditAndFinishesTheTransaction() async throws {
        let service = try await makeService()
        #expect(await service.buy() == .bought)
        #expect(credits.available == 1)
        #expect(store.allTransactions().count == 1)
        for await _ in Transaction.unfinished { Issue.record("İşlem kapatılmadı") }
    }

    @Test(.enabled(if: isStoreReady, firstInstall)) func failedPurchaseGivesNothing() async throws {
        let service = try await makeService()
        try await store.setSimulatedError(.generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .purchase)
        #expect(await service.buy() == .failed)
        #expect(credits.available == 0)
    }

    @Test(.enabled(if: isStoreReady, firstInstall)) func parentApprovalArrivesLater() async throws {
        store.askToBuyEnabled = true
        let service = try await makeService()
        let listener = Task { await service.listen() }
        defer { listener.cancel() }
        #expect(await service.buy() == .pending)
        #expect(credits.available == 0)

        let waiting = try #require(store.allTransactions().first)
        try store.approveAskToBuyTransaction(identifier: waiting.identifier)
        try await waitUntil { credits.available == 1 }
    }

    /// Uygulama, ödemeden sonra hak yazılmadan kapandı.
    @Test(.enabled(if: isStoreReady, firstInstall)) func unfinishedPurchaseIsDeliveredAtLaunch() async throws {
        _ = try await store.buyProduct(identifier: PurchaseService.productID)
        let service = PurchaseService(credits: credits)
        let listener = Task { await service.listen() }
        defer { listener.cancel() }
        try await waitUntil { credits.available == 1 }
    }
}
