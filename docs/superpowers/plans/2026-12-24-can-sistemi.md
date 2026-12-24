# Can sistemi uygulama planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Amaç:** Oyuncu can satın alabilsin ve biten oyuna 1, 2, 4 canla en fazla üç kez devam edebilsin.

**Tasarım:** [2026-12-24-can-sistemi-design.md](../specs/2026-12-24-can-sistemi-design.md)

**Genel kurallar:** iOS 18.0, harici bağımlılık yok, fiyat koda yazılmaz, StoreKit'e yalnızca `PurchaseService` dokunur.
`deneme.swift`, `fastlane/`, `tanitim/`, `Gemfile*`, `docs/design/logos/`, `docs/design/takim-temalari.html` commit'e girmez.

## Görev 1: Can defteri ve satın alma

`Services/ContinueCredits.swift` → `Services/LifeLedger.swift`, `Services/PurchaseService.swift`, `BlockNova.storekit`

- `typealias LifePayment = [String: Int]`: işlem numarası → ödemeden sonra o işlemden kullanılmış can sayısı
- `LifeLedger`: `available`, `grant(_:lives:)`, `revoke(_:)`, `payment(for:) -> LifePayment?`, `settle(_:)`, `merge(_:)`, `observeCloudChanges()`
- `enum LifePack: String, CaseIterable { case single, five }` ve `lives`
- `LifePurchasing`: `price(of:quantity:)`, `loadProducts()`, `buy(_:quantity:)`, `listen()`
- [ ] Testler: defter, birleşme, adetli ve 5'li satın alma

## Görev 2: 1-2-4 kuralı ve oyun sonu kartı

`ContinueRules.swift`, `GameSession.swift`, `GameSaveStore.swift`, `GameScene.swift`, `GameScreenModel.swift`, `ContinueOffer.swift`, `GameOverOverlayView.swift`

- `ContinueRules.cost(afterContinues:) -> Int?`
- `GameSession.continueCost: Int?`, `continueCount`, `lastPayment`, `continueGame(paying: LifePayment) -> Bool`
- [ ] Testler: maliyet, sınır, kayıt, eksik kadar alma

## Görev 3: Ana ekran sayacı ve can ekranı

`UI/Home/HomeView.swift`, `UI/Home/LivesStoreView.swift` (yeni), `App/AppRouter.swift`, `App/RootView.swift`

- [ ] Yedi temada ve küçük ekranda simülatörde bak

## Görev 4: Belgeler ve TestFlight

- [ ] ARCHITECTURE, README, TEST_CHECKLIST, gizlilik metni
- [ ] App Store Connect: "1 can" metni, "5 can" ürünü, Yenilikler metni
- [ ] Bütün testler, 1.2.0 (9), TestFlight. İncelemeye gönderilmez.
