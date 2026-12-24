# "Devam et" hakkı tasarımı

> Yerini [can sistemi tasarımı](2026-12-24-can-sistemi-design.md) aldı. Skor, kayıt ve boşalan satır kuralları hâlâ geçerlidir.

Tarih: 2026-12-24 · Durum: yapıldı, sonra can sistemine çevrildi · Temel: `origin/main` (1.1.0)

## Amaç

Tek kişilik oyunda hamle kalmayınca oyuncu, küçük bir ödemeyle aynı oyuna bir kez devam edebilir.
Kendi sunucumuz yoktur; ödeme yalnızca Apple'ın StoreKit 2'siyle yapılır.

**Kapsam dışı (ilk sürüm):** hak paketleri, jeton, reklam izleyip devam etme, tema satışı, hakların
cihazlar arasında taşınması, sunucuda fiş doğrulama.

## Verilen kararlar

| Konu | Karar | Neden |
|---|---|---|
| Uzatılan skor | Yalnızca kişisel rekora yazılır, Game Center'a gitmez | Oyuncu parasının karşılığını görür, sıralama satın alınamaz |
| Oyun başına sınır | 1 devam | Ödeme zinciri oluşmaz |
| Devam edince | En dolu 3 satır boşalır, 3 yeni parça gelir. Skor ve kombo korunur, boşalan satırlar puan vermez | Yalnızca yeni parça verilse dolu tahtada oyun birkaç hamlede yine biterdi |
| Nerede var | Yalnızca tek kişilik oyun | Meydan okuma ve düelloda parayla avantaj olmaz |
| Ürün | Tüketilebilir, tek hak: `com.novablock.continue` | Bakiye yönetimi gerekmez |
| Fiyat | App Store Connect'te belirlenir, koda yazılmaz | Her ülkede doğru para birimi görünür |

Boşalacak satır sayısı tek yerde sabittir (`ContinueRules`).

## Oyuncu ne görür?

"Oyun bitti" kartında, devam edilebiliyorsa en üstte şu düğme çıkar:

| Durum | Düğme |
|---|---|
| Hak yok, ürün yüklendi | **Devam et · ₺…** (fiyat App Store'dan gelir) |
| Kullanılmamış hak var | **Devam et** ve altında "1 hakkın var" |
| Ödeme sürüyor | Bekleme göstergesi; karttaki diğer düğmeler de kapalıdır |
| Ebeveyn onayı bekleniyor | "Onay bekleniyor"; diğer düğmeler açıktır |
| Ürün yüklenmedi ya da cihazda satın alma kapalı | Düğme yoktur, kart bugünkü gibidir |

Düğmenin altında her zaman şu yazar: **"Devam edilen oyun liderlik tablosuna girmez."** Oyuncu bunu ödemeden önce görür.

*Tekrar oyna* ve *Ana menü* bugünkü yerlerinde kalır. Ödeme iptal edilirse kart olduğu gibi durur.
Hata olursa kartta "Satın alma tamamlanamadı" yazar.

## Oyun sonu ve kayıt

Bugün oyun bitince kayıt hemen siliniyor. Yeni kural:

1. Hamle kalmadı ve bu oyunda devam kullanılmadı → oyun **saklanır**, kart açılır.
2. Hamle kalmadı ve devam zaten kullanıldı → kayıt bugünkü gibi silinir.
3. *Tekrar oyna* → kayıt silinir, yeni oyun başlar.
4. *Ana menü* → kayıt silinir. Tek istisna: ebeveyn onayı bekleniyorsa kayıt kalır.
5. Uygulama kapanır, düello daveti ya da meydan okuma araya girerse → kayıt kalır. *Oyna* denince aynı kart açılır.

`SavedGame`'e isteğe bağlı bir alan eklenir: `continuedWith` (kullanılan hakkın işlem numarası). Boşsa devam
kullanılmamıştır. 1.1.0'ın kayıtları bu alan olmadan da okunur.

## Skor

**Bugünkü sızıntı:** `GameSession` rekoru her hamlede yazar, `GameCenterService.syncBestScore` de girişte bu rekoru
tabloya gönderir. Yalnızca oyun sonu gönderimini kapatmak yetmez. Bu yüzden iki rekor ayrılır:

| Rekor | Ne yazılır | Nerede kullanılır |
|---|---|---|
| `ranked` | Devam edilmemiş oyunlar ve Game Center'dan gelen skor | Game Center eşitlemesi |
| `best` | `ranked` ile uzatılmış oyunların büyüğü | Ana ekran, oyun içi gösterge, "Yeni rekor" |

- `ranked`, mevcut `BlockBlast_HighScore` anahtarında kalır. Başka cihazdaki eski sürüm bu anahtarı tabloya
  gönderdiği için uzatılmış skor oraya **asla** yazılmaz.
- Uzatılmış skor yeni bir anahtara yazılır (`BlockNova_ContinuedBest`), cihazda ve iCloud'da saklanır.
- İlk oyun sonundaki skor bugünkü gibi hemen gönderilir. Devam edilen oyunun ikinci bitişi gönderilmez.
- Kart yeniden açılırsa ilk skor tekrar gönderilebilir. Tablo en iyi skoru tuttuğu için sonuç değişmez.

## Ödeme akışı

Kural: **önce hak cihaza yazılır, sonra işlem kapatılır (`finish()`), en son hak kullanılır.**

1. Oyuncu düğmeye basar, Apple'ın ödeme ekranı açılır.
2. Doğrulanmış işlem gelir → işlem numarası hak defterine "kullanılmadı" diye yazılır.
3. `finish()` çağrılır.
4. Oyun devam eder: kayıt `continuedWith` ile yazılır, defterdeki hak "kullanıldı" olur.

**Hak defteri** (`ContinueCredits`) işlem numaralarını ve durumlarını `UserDefaults`'ta tutar. Kullanılan numara
silinmez; aynı işlem yeniden gelirse ikinci hak doğmaz.

| Ne olursa | Sonuç |
|---|---|
| Uygulama 2. adımdan önce kapanır | İşlem kapanmamıştır, açılışta yeniden gelir ve hak yazılır |
| Uygulama 2 ile 4 arasında kapanır | Hak ve oyun kayıtlıdır, kart "1 hakkın var" ile açılır |
| Uygulama 4. adımın ortasında kapanır | Açılışta kayıttaki `continuedWith` deftere işlenir, hak iki kez kullanılamaz |
| Ebeveyn onayı sonradan gelir | Hak yazılır. Oyun duruyorsa ona, durmuyorsa sonraki oyun sonuna kullanılır. Oyun kendiliğinden başlamaz |
| Kullanılmamış hak iade edilir | Hak defterde iptal olur |
| Kullanılmış hak iade edilir | Oyun ve rekor değişmez |
| İşlem doğrulanamaz | Hak verilmez, işlem kapatılmaz |

Kullanılmamış hak varken satın alma sunulmaz. Dinleyici (`Transaction.updates`) uygulama açılır açılmaz başlar.
Ürün açılışta yüklenir, yüklenemediyse kart açılınca yeniden denenir.

**Bilinen sınır:** Uygulama silinirse kullanılmamış hak ve bekleyen oyun kaybolur. Tüketilebilir ürün olduğu için
"Satın alımları geri yükle" düğmesi yoktur. "Onay bekleniyor" bilgisi de yalnızca uygulama açıkken tutulur;
kapanıp açılınca kart yeniden satın alma sunar. İki istek de onaylanırsa ikinci hak sonraki oyuna kalır.

**Kayıttan açılış:** `GameSession.restore` de rekor yazar. `continuedWith` doluysa skor `ranked`'a değil, uzatılmış
rekora yazılır.

## Mimari

Kural aynı kalır: oyun mantığı StoreKit'i bilmez, StoreKit'e dokunan kod `Services/` içindedir.

| Dosya | Sorumluluk |
|---|---|
| `Game/Logic/ContinueRules.swift` (yeni) | Boşaltılacak satır sayısı ve seçimi |
| `Game/Session/GameSession.swift` | `canContinue`, `continueGame(with:)`; kaydın ne zaman silineceği |
| `Services/GameSaveStore.swift` | `continuedWith` alanı |
| `Services/HighScoreStore.swift` | `ranked` ve `best` ayrımı |
| `Services/GameCenterService.swift` | Eşitlemede `ranked` kullanır |
| `Services/ContinueCredits.swift` (yeni) | Hak defteri |
| `Services/PurchaseService.swift` (yeni) | Ürün, satın alma, dinleyici. Testte sahtesi kullanılsın diye protokol arkasındadır |
| `Services/AppServices.swift`, `App/RootView.swift` | Kurulum ve dinleyicinin başlatılması |
| `UI/Game/GameScreenModel.swift` | Kartın durumu; uzatılmış oyunun skorunu göndermez |
| `UI/Scenes/GameScene.swift` | Devam edince tahtayı ve tepsiyi oturumdan yeniden çizer |
| `UI/Game/GameOverOverlayView.swift` | Düğme, bekleme, hata ve liderlik notu |
| `BlockNova.storekit` (yeni) | Yerel deneme ürünü; yalnızca Xcode şemasında kullanılır |

En dolu satırlar eşitse alttaki satır seçilir; aynı tahta hep aynı sonucu verir. Yeni parçalar mevcut
`ShapeDispenser`'dan, boşaltılmış tahtaya göre istenir; dağıtıcı üçünün de sırayla sığdığını kanıtlar.

## Testler

**Otomatik**
- Oyun bitince kayıt kalır; devam kullanılmışsa silinir. 1.1.0 kaydı açılır.
- Devam edince 3 satır boşalır, skor ve kombo değişmez, en az bir hamle vardır, ikinci kez devam edilemez.
- Uzatılmış skor `best`'e yazılır; `ranked`'a, eski anahtara ve Game Center'a gitmez.
- Meydan okuma ve düelloda `canContinue` hep kapalıdır.
- Aynı işlem iki kez gelirse tek hak doğar. Kullanılmış hak geri gelmez. İade kullanılmamış hakkı siler.
- Ödeme akışının her adımında kapanma benzetilir: hak ne kaybolur ne ikilenir.
- Onay beklerken *Ana menü* oyunu saklar, diğer durumda siler.

**Simülatörde, yerel `.storekit` ile:** satın alma, iptal, hata, ebeveyn onayı, iade; yedi temada kartın görünümü.

**Gerçek cihazda, Sandbox hesabıyla:** satın alma, ödeme sırasında uygulamayı kapatma, uçak modu.

## App Store tarafı

| İş | Kim |
|---|---|
| Paid Apps sözleşmesi, banka ve vergi bilgileri | Sen |
| Fiyatı seçmek | Sen |
| Ürün kaydı, Türkçe ad ve açıklama, inceleme görüntüsü | Claude hazırlar, senin onayınla gönderilir (ürün kimliği sonradan değiştirilemez) |
| `privacy-policy.md`: ödemeyi Apple'ın yürüttüğü, uzatılmış rekorun da iCloud'da saklandığı | Claude; `main`'e girince yayınlanmış olur |
| Yeni sürümü ve ürünü birlikte incelemeye göndermek | Senin onayınla; build numarası 7'den büyük olmalı |

## Yapım sırası

Her adım kendi başına derlenir ve testleri geçer.

1. **Skor ayrımı:** `ranked` ve `best`.
2. **Oyun kuralı ve kayıt:** devam etme, saklanan oyun.
3. **Hak defteri ve ödeme servisi:** yerel `.storekit` ile.
4. **Oyun sonu kartı:** bütün durumlar, yedi tema.
5. **Belgeler ve App Store Connect:** gizlilik metni, ürün kaydı, Sandbox denemesi.

## Yapım sırasında doğrulanacaklar

- Ebeveyn onayı uygulama kapalıyken gelirse, açılışta dinleyiciye düştüğü Sandbox'ta görülecek. Apple'ın belgesi
  bunu açıkça yazmıyor. Ödenmiş hak kaybolmasın diye açılışta `Transaction.unfinished` de okunur; hak defteri
  aynı işlemi iki kez saymaz.
- Kullanılmamış hakkın iadesi Sandbox'ta denenecek. Apple'a göre iade `Transaction.all` içinde görünür; yerel test
  mağazası bunu göstermiyor.
- 3 satırın yeterli olup olmadığı denenerek ayarlanacak.

## Kaynaklar

- [finish()](https://developer.apple.com/documentation/storekit/transaction/finish())
- [Transaction.updates](https://developer.apple.com/documentation/storekit/transaction/updates)
- [Transaction.unfinished](https://developer.apple.com/documentation/storekit/transaction/unfinished)
