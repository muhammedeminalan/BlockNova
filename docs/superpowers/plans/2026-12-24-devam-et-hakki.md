# "Devam et" hakkı uygulama planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Amaç:** Tek kişilik oyunda hamle kalmayınca oyuncu, tek seferlik bir ödemeyle aynı oyuna bir kez devam edebilsin.

**Yapı:** Kurallar `GameSession`'da, ödeme `Services/` içinde kalır. `GameScreenModel` ikisini bağlar ve kartın
durumunu üretir. Ödeme servisi bir protokolün arkasındadır; testte sahtesi kullanılır.

**Teknoloji:** Swift 6 (varsayılan `MainActor`), SwiftUI, SpriteKit, StoreKit 2, Swift Testing, StoreKitTest.

**Tasarım:** [2026-12-24-devam-et-hakki-design.md](../specs/2026-12-24-devam-et-hakki-design.md)

## Genel kurallar

- En düşük iOS 18.0, harici bağımlılık yok.
- Ürün kimliği `com.novablock.continue`. Fiyat koda yazılmaz.
- Uzatılmış skor `BlockBlast_HighScore` anahtarına ve Game Center'a asla gitmez.
- Önce hak yazılır, sonra `finish()` çağrılır, en son hak kullanılır.
- `deneme.swift`, `fastlane/`, `tanitim/`, `Gemfile*` commit'e girmez.
- Her görev: önce başarısız test, sonra kod, sonra bütün testler, sonra commit.

## Görev 1: Skor ayrımı

**Dosyalar:** `Services/HighScoreStore.swift`, `Services/GameCenterService.swift`, test `BlockNovaTests/ContinueTests.swift`

**Üretir:** `HighScoreStore.ranked: Int`, `best: Int` (ikisinin büyüğü), `record(_ score: Int, isContinued: Bool = false)`

- [ ] Test: uzatılmış skor `best`'i büyütür, `ranked`'ı ve eski anahtarı değiştirmez, yeniden açılınca korunur
- [ ] Kod: `BlockNova_ContinuedBest` anahtarı, iki anahtar için aynı iCloud birleştirmesi
- [ ] `GameCenterService.syncBestScore` `ranked` kullanır

## Görev 2: Devam kuralı ve saklanan oyun

**Dosyalar:** `Game/Logic/ContinueRules.swift` (yeni), `Game/Session/GameSession.swift`, `Services/GameSaveStore.swift`

**Üretir:** `ContinueRules.rowsToClear(on:) -> [Int]`, `SavedGame.continuedWith: String?`,
`GameSession(allowsContinue: Bool = false)`, `canContinue`, `isContinued`, `continuedWith`,
`continueGame(with creditID: String) -> Bool`, `discardSave()`

- [ ] Test: en dolu 3 satır; eşitlikte alttaki
- [ ] Test: oyun bitince kayıt kalır ve yeniden açılınca devam edilebilir; `allowsContinue` kapalıysa silinir
- [ ] Test: devam edince 3 satır boşalır, skor ve kombo aynıdır, hamle vardır, ikinci kez edilemez
- [ ] Test: devam edilmiş oyun bitince kayıt silinir, skoru `ranked`'a yazılmaz (kayıttan açılınca da)
- [ ] Test: 1.1.0 kaydı `continuedWith` olmadan okunur

## Görev 3: Hak defteri ve ödeme servisi

**Dosyalar:** `Services/ContinueCredits.swift`, `Services/PurchaseService.swift`, `BlockNova.storekit` (yeni),
`Services/AppServices.swift`, `App/RootView.swift`, Xcode şeması

**Üretir:** `ContinueCredits.available`, `next: String?`, `grant(_:)`, `revoke(_:)`, `markUsed(_:)`;
`protocol ContinuePurchasing { price: String?; listen() async; loadProduct() async; buy() async -> PurchaseResult }`;
`enum PurchaseResult { bought, pending, cancelled, failed }`

- [ ] Test: aynı işlem tek hak doğurur; kullanılan hak geri gelmez; iade yalnızca kullanılmamış hakkı siler
- [ ] Test (StoreKitTest): satın alma hak yazar ve işlemi kapatır; ebeveyn onayı bekler, onaylanınca hak yazılır; hata

## Görev 4: Oyun sonu kartı

**Dosyalar:** `UI/Game/GameScreenModel.swift`, `UI/Scenes/GameScene.swift`, `UI/Game/GameOverOverlayView.swift`,
`UI/Game/GameContainerView.swift`, `UI/Theme/ThemeControls.swift`

**Üretir:** `enum ContinueOffer { buy(price:), credit(count:), purchasing, awaitingApproval }`,
`GameScreenModel.continueOffer`, `purchaseFailed`, `continueGame() async`, `returnHome()`

- [ ] Test: her ödeme sonucu için kartın durumu; iptal ve hatada oyun ve hak değişmez
- [ ] Test: devam edilen oyunun ikinci bitişi gönderilmez, yeniden açılınca da
- [ ] Test: ödeme sürerken ekrandan çıkılırsa hak harcanmaz; onay beklerken *Ana menü* kaydı saklar
- [ ] Test: kayıt yazılıp hak işaretlenmeden kapanırsa hak ikinci kez kullanılamaz
- [ ] Yedi temada kartın görüntüsü

## Görev 5: Belgeler

- [ ] `privacy-policy.md`, `ARCHITECTURE.md`, `README.md`, `TEST_CHECKLIST.md`

## Görev 6: Bütünü dene

- [ ] Bütün testler, Release derlemesi, simülatörde gerçek StoreKit penceresiyle satın alma ve iptal

App Store Connect ürün kaydı, Sandbox denemesi ve sürüm bu planın dışındadır; ayrı onay ister.
