// Can satın alma. StoreKit'e yalnızca bu dosya dokunur.
//
// Sıra önemlidir: can önce deftere yazılır, işlem sonra kapatılır. Arada uygulama kapanırsa Apple işlemi
// yeniden gönderir ve defter onu ikinci kez saymaz.

import Foundation
import Observation
import OSLog
import StoreKit

enum LifePack: String, CaseIterable {
    // İlk ürün "Devam et" adıyla açıldı; ürün kimliği sonradan değiştirilemez.
    case single = "com.novablock.continue"
    case five = "com.novablock.lives5"

    var lives: Int {
        switch self {
        case .single: 1
        case .five: 5
        }
    }
}

enum PurchaseResult {
    case bought
    /// Ebeveyn onayı bekleniyor; onaylanırsa can sonradan gelir.
    case pending
    case cancelled
    case failed
}

protocol LifePurchasing: AnyObject {
    /// Oyuncunun ülkesindeki yazılışıyla toplam fiyat. Ürün yüklenmediyse ya da satın alma kapalıysa nil.
    func price(of pack: LifePack, quantity: Int) -> String?
    /// Uygulama açık kaldığı sürece dışarıdan gelen işlemleri dinler.
    func listen() async
    func loadProducts() async
    /// Bütün adet tek ödemede alınır.
    func buy(_ pack: LifePack, quantity: Int) async -> PurchaseResult
}

@Observable
final class PurchaseService: LifePurchasing {
    private var products: [LifePack: Product] = [:]
    @ObservationIgnored private let lives: LifeLedger
    @ObservationIgnored private let logger = Logger(subsystem: "BlockNova", category: "Purchase")

    init(lives: LifeLedger) {
        self.lives = lives
    }

    func price(of pack: LifePack, quantity: Int) -> String? {
        products[pack].map { ($0.price * Decimal(quantity)).formatted($0.priceFormatStyle) }
    }

    func listen() async {
        // Uygulama kapalıyken olanlar. Belgeler `updates`in hepsini gönderdiğini söylemiyor;
        // defter aynı işlemi iki kez saymadığı için yeniden okumak zararsızdır.
        let missed = Task {
            // Yarım kalan ödemeler ve sonradan gelen ebeveyn onayları.
            for await result in Transaction.unfinished { await deliver(result) }
            // Kapatılmış işlemlerden iade edilenler yalnızca burada görünür.
            for await result in Transaction.all { await deliver(result) }
        }
        for await result in Transaction.updates { await deliver(result) }
        missed.cancel()
    }

    func loadProducts() async {
        guard products.count < LifePack.allCases.count, AppStore.canMakePayments else { return }
        do {
            for product in try await Product.products(for: LifePack.allCases.map(\.rawValue)) {
                if let pack = LifePack(rawValue: product.id) { products[pack] = product }
            }
        } catch {
            logger.info("Ürünler yüklenemedi: \(error.localizedDescription)")
        }
    }

    func buy(_ pack: LifePack, quantity: Int) async -> PurchaseResult {
        guard let product = products[pack] else { return .failed }
        do {
            switch try await product.purchase(options: [.quantity(quantity)]) {
            case .success(let result): return await deliver(result) ? .bought : .failed
            case .pending: return .pending
            case .userCancelled: return .cancelled
            @unknown default: return .failed
            }
        } catch {
            logger.error("Satın alınamadı: \(error.localizedDescription)")
            return .failed
        }
    }

    /// Can verildiyse true döner. Doğrulanamayan işlem kapatılmaz.
    @discardableResult
    private func deliver(_ result: VerificationResult<Transaction>) async -> Bool {
        guard case .verified(let transaction) = result, let pack = LifePack(rawValue: transaction.productID) else {
            logger.error("Doğrulanamayan ya da bilinmeyen işlem")
            return false
        }
        let id = ledgerID(of: transaction)
        let isRefunded = transaction.revocationDate != nil
        if isRefunded { lives.revoke(id) } else { lives.grant(id, lives: pack.lives * transaction.purchasedQuantity) }
        await transaction.finish()
        return !isRefunded
    }

    /// Xcode'un test mağazasında numaralar her sıfırlamada baştan başlar, defter ise iCloud'da kalır.
    private func ledgerID(of transaction: Transaction) -> String {
        guard transaction.environment == .xcode else { return String(transaction.id) }
        return "xcode-\(transaction.id)-\(Int(transaction.purchaseDate.timeIntervalSince1970))"
    }
}
