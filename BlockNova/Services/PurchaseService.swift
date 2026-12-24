// Devam hakkının satın alınması. StoreKit'e yalnızca bu dosya dokunur.
//
// Sıra önemlidir: hak önce deftere yazılır, işlem sonra kapatılır. Arada uygulama kapanırsa Apple işlemi
// yeniden gönderir ve defter onu ikinci kez saymaz.

import Observation
import OSLog
import StoreKit

enum PurchaseResult {
    case bought
    /// Ebeveyn onayı bekleniyor; onaylanırsa hak sonradan gelir.
    case pending
    case cancelled
    case failed
}

protocol ContinuePurchasing: AnyObject {
    /// Oyuncunun ülkesindeki yazılışıyla fiyat. Ürün yüklenmediyse ya da satın alma kapalıysa nil.
    var price: String? { get }
    /// Uygulama açık kaldığı sürece dışarıdan gelen işlemleri dinler.
    func listen() async
    func loadProduct() async
    func buy() async -> PurchaseResult
}

@Observable
final class PurchaseService: ContinuePurchasing {
    static let productID = "com.novablock.continue"

    private var product: Product?
    @ObservationIgnored private let credits: ContinueCredits
    @ObservationIgnored private let logger = Logger(subsystem: "BlockNova", category: "Purchase")

    init(credits: ContinueCredits) {
        self.credits = credits
    }

    var price: String? { product?.displayPrice }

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

    func loadProduct() async {
        guard product == nil, AppStore.canMakePayments else { return }
        do {
            product = try await Product.products(for: [Self.productID]).first
        } catch {
            logger.info("Ürün yüklenemedi: \(error.localizedDescription)")
        }
    }

    func buy() async -> PurchaseResult {
        guard let product else { return .failed }
        do {
            switch try await product.purchase() {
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

    /// Hak verildiyse true döner. Doğrulanamayan işlem kapatılmaz.
    @discardableResult
    private func deliver(_ result: VerificationResult<Transaction>) async -> Bool {
        guard case .verified(let transaction) = result, transaction.productID == Self.productID else {
            logger.error("Doğrulanamayan ya da bilinmeyen işlem")
            return false
        }
        let id = String(transaction.id)
        let isRefunded = transaction.revocationDate != nil
        if isRefunded { credits.revoke(id) } else { credits.grant(id) }
        await transaction.finish()
        return !isRefunded
    }
}
