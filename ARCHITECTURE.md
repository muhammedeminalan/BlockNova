# BlockNova Mimarisi

SwiftUI ekranlar + SpriteKit oyun sahnesi. Swift 6, en düşük iOS 18, harici bağımlılık yok.

## Temel kural

Hamle, animasyondan **önce** baştan sona çözülür. `GameSession.place` tahtayı, puanı, tepsiyi ve
oyun sonunu hesaplar, kaydeder ve bir `MoveOutcome` döndürür. Sahne bu sonucu yalnızca canlandırır.
Animasyon süresi oyunun durumunu etkileyemez.

## Katmanlar

| Katman | Yer | Sorumluluk |
|---|---|---|
| Uygulama | `App/` | Giriş noktası, ekran geçişi (`AppRouter`) |
| Oyun kuralları | `Game/` | Tahta, şekiller, puan, parça seçimi, oturum. UIKit/SpriteKit kullanmaz |
| Servisler | `Services/` | Kayıt, rekor (iCloud), Game Center, satın alma, ses, titreşim, ayarlar |
| Sahne | `UI/Scenes`, `UI/Nodes` | Dokunma → hamle, hamle sonucu → animasyon |
| Tema | `UI/Theme` | Yedi tema: renkler, yazılar, blok, maskot ve arka plan çizimleri |
| Efektler | `UI/Effects` | Kırılma, parçacık ve kombo yazıları; her temanın kendi dosyası var |
| Ekranlar | `UI/Home`, `UI/Game`, `UI/Settings`, `UI/Loading`, `UI/Friends`, `UI/Duel` | SwiftUI |

## Akış

1. `AppRouter.showGame()` bir `GameScreenModel` kurar: `GameSession` + `GameScene`.
2. Oyuncu parçayı bırakır → `GameScene`, `session.place(slot:at:)` çağırır.
3. Geçerliyse `MoveOutcome` canlandırılır; SwiftUI skoru `GameSession`'dan doğrudan okur.
4. Oyun biterse sahne `onGameOver` ile `GameScreenModel`'e haber verir.

## Parça dağıtımı

- Üç parçanın hepsinin bir sırayla yerleşebildiği aramayla kanıtlanır; kanıtlanamayan set dağıtılmaz.
- Zorluk ilk 35 dağıtımda yükselir, sonra dalgalanır. Tahta %38 dolunca çizgi kırabilen setler öne çıkar.
- Tahta az doluysa bazen onu tam boşaltacak parçalar aranır ve verilir.
- Sıklıkları değiştirince ortalama oyun süresi hızla değişir; kısa oyun, eski rekorları ulaşılmaz yapar.

## Canlar ve devam etme (uygulama içi satın alma)

Tek kişilik oyun bitince oyuncu canla devam edebilir: aynı oyunda sırayla 1, 2 ve 4 can, en fazla üç kez (`ContinueRules`). Can ana ekrandan ya da oyun sonu kartından alınır. Oyun mantığı StoreKit'i bilmez; StoreKit'e yalnızca `PurchaseService` dokunur.

- Biten oyunun kaydı, oyuncu *Tekrar oyna* ya da *Ana menü* diyene kadar saklanır (`GameSession.canContinue`).
- Devam edince en dolu 3 satır puan vermeden boşalır, yeni parçalar gelir.
- `LifeLedger` canları Apple işlem numarasıyla tutar, cihazda ve iCloud'da saklar. Birleştirirken büyük sayı kazanır; sayıları küçülten bir kod ekleme.
- Sıra değişmez: can deftere yazılır → işlem kapatılır (`finish()`) → bedel oyun kaydına yazılır → canlar düşülür. Böylece uygulama hangi adımda kapanırsa kapansın can ne kaybolur ne ikilenir.
- `HighScoreStore.ranked` Game Center'a gider, `best` ekranda görünür. Devam edilen oyunun skoru `ranked`'a asla yazılmaz.
- Ödemeyi denemek için uygulamayı Xcode'dan çalıştır; şema yerel `BlockNova.storekit` mağazasını kullanır, para çekilmez.

## Arkadaşlarla oyun

Meydan okuma ve davetli düello Game Center üzerinden gider. Oda kodlu düello kendi sunucumuzu kullanır, Game Center girişi istemez. Oyun mantığı ikisini de bilmez; GameKit ve WebSocket yalnızca `Services/` içindedir.

**Meydan okuma (iOS 26+)**
- Kurallar tek kişilikle aynıdır, ama her deneme boş tahtayla başlar ve yarım kalan oyuna dokunmaz (`GameMode.challenge`).
- Skor ayrı, gizli bir tabloya gider. Açılıştaki rekor eşitlemesi bu tabloya yazmaz; yazsaydı deneme hakkı harcardı.

**Game Center düellosu (iOS 18+)**
- `DuelMatch` maçın tamamıdır: el sıkışma → 3-2-1 → 2 dakika → sonuç → tekrar. Zamanı `tick()` ilerletir.
- Ev sahibi yoktur. İki telefonun gönderdiği rastgele sayılar birleşip parça sırasının tohumu olur (`SharedPieceSequence`).
- `DuelTransport` rakibe giden yoldur: gerçekte `GameKitDuelTransport`, testte `LoopbackDuelTransport`.
- Hamle kalmayınca tahta boşalır ve ceza düşer. Düello skoru rekora, liderliğe ve kayda yazılmaz.
- Rakip çıkarsa kalan kazanır; bağlantı 10 saniyeden uzun koparsa maç sayılmaz.
- Game Center olmadan denemek için: Scheme > Run > Environment Variables > `DUEL_DEMO` = 1. Sahte rakip yayın sürümünde yoktur.

**Oda kodlu düello (iPhone ve Android)**

Sunucu hakemdir: parçaları o dağıtır, puanı kendisi de hesaplar, kazananı yalnızca o söyler. Ayrı repodadır: [blocknova-server](https://github.com/muhammedeminalan/blocknova-server), mesajların listesi orada `docs/protokol.md` içindedir.

| Dosya | İşi | Android karşılığı |
|---|---|---|
| `Game/Duel/Room/RoomMatch.swift` | Maçın akışı: oda → 3-2-1 → oyun → sonuç, kopunca geri dönüş | `DuelMatch.kt` |
| `Game/Duel/Room/RoomMessages.swift` | Sunucuyla konuşulan JSON mesajları | `DuelMessages.kt` |
| `Game/Duel/Room/RoomConnection.swift` | Bağlantının arayüzü; testte sahtesi kullanılır | `DuelMatch.kt` |
| `Game/Duel/Room/ServerPieces.swift` | Sunucunun gönderdiği parça listesi | `PieceSource.kt` |
| `Game/Duel/Room/RoomCode.swift` | Oda kodunun biçimi | `DuelMatch.kt` |
| `Services/RoomSocket.swift` | Gerçek WebSocket bağlantısı ve sunucunun adresi | `DuelSocket.kt` |
| `UI/Duel/Room/RoomDuelModel.swift` | Giriş ekranı mı açık, odada mıyız? | `DuelScreenModel.kt` |
| `UI/Duel/Room/RoomLobbyView.swift` | Ad, oda kur, koda katıl, bekleme | `DuelLobbyScreen.kt` |
| `UI/Duel/Room/RoomMatchView.swift` | Oyun ve sonuç ekranı | `DuelScreen.kt` |
| `UI/Duel/DuelCards.swift` | İki düellonun ortak kart parçaları | – |

- Hamle ekranda hemen görünür, sunucuya numarasıyla gider. Onaylanmayan hamleler saklanır, kopup dönünce yeniden gönderilir.
- Uygulama arka plandayken "orada mısın?" sorusu cevaplanmaz; maç, oyuncu ekrana dönünce başlar.
- Ücretsiz sunucu boşta uyur. İlk bağlantı bu yüzden 90 saniyeye kadar denenir.
- Kural ya da mesaj değişirse iOS, Android ve sunucu birlikte değişir (`contracts/duel/v1`).

**Düello geçmişi**

- `Services/DuelHistoryStore.swift` son 500 maçı telefonda saklar (`UserDefaults`), `UI/Duel/DuelHistoryView.swift` gösterir. Sunucuya hiçbir şey yazılmaz.
- İki düello da aynı listeye girer: `DuelMatch` ve `RoomMatch` her turun sonucunu `onFinish` ile bir kez bildirir.
- Oyunun ortasında çıkmak yenilgi yazılır. Sayılmayan maç ve sonucu öğrenilemeyen maç yazılmaz.

## Temalar ve sesler

- Tema yalnızca görünüm ve sestir; kuralları, puanı ve kaydı etkilemez. Oyun ortasında değişebilir.
- Çizimler kodla yapılır ve `TileTextures` içinde bir kez dokuya çevrilir.
- Ses dosyalarının adı `<tema>-<efekt>.wav` ve `<tema>-music.wav` biçimindedir. Eksik dosyayı `ThemeTests` yakalar.
- Aslan, Kartal, Kanarya ve Fırtına `+Fan` dosyalarında, `FanScenery` ve `MascotArt` içinde çizilir. Çizimler ve sesler özgündür; kulüp adı, arması, sloganı ya da marşı eklenmez.
- Uygulama simgesi temayı izler (`Services/AppIcon.swift`). Yeni simge, projedeki `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` ayarına da yazılır.
- Oyuncu kendi müziğini dinliyorsa oyun müziği susar.

## Neyi nerede değiştirmeliyim?

| İhtiyaç | Yer |
|---|---|
| Puanlar | `Game/Logic/ScoreRules.swift` |
| Parça sıklığı ve zorluk | `Game/Logic/ShapeDispenser.swift` |
| Parça araması | `Game/Logic/BoardMask.swift` |
| Devam edince boşalan satırlar | `Game/Logic/ContinueRules.swift` |
| Yeni şekil | `Game/Models/BlockShape.swift` + `Theme.colorIndex(for:)` |
| Düello süresi, ceza, bekleme süreleri | `Game/Duel/DuelRules.swift` |
| Game Center kayıtları | `Tools/setup_game_center.py` |
| Tema renkleri, yazı tipi | `UI/Theme/Theme.swift`, `Theme+Fan.swift` |
| Blok ve tahta görünümü | `UI/Theme/TileArt.swift` |
| Kırılma efekti | `UI/Effects/ClearEffects+<Tema>.swift` |
| Sesler ve müzik | `Tools/generate_sounds.py`, sonra `python3 Tools/generate_sounds.py` |
| Uygulama simgeleri | `Tools/generate_icons.swift`; çalıştırma komutu dosyanın başında |
| Sürükleme hissi | `GameScene.dragGain`, `GameScene.liftDuration` |
| Ölçüler | `UI/Scenes/SceneMetrics.swift` |

## Bozulmaması gerekenler

- `BlockShapeType` isimleri ve `GameSaveStore` / `HighScoreStore` / `DuelHistoryStore` anahtarları: oyuncuların kayıtları bunlara bağlı.
- `GameSaveStore`, 1.0.4 ve öncesinin renk kodlu kayıtlarını da okur.
- Düello parça sırası, mesajları ya da puan kuralları değişirse `DuelRules.version` artırılmalı; yoksa eski ve yeni sürüm uyumsuz oynar.
- Devam edilen skor `BlockBlast_HighScore` anahtarına yazılmaz: başka cihazdaki eski sürüm bu anahtarı Game Center'a gönderir.
- Düello kuralları üç dilde yazılıdır: Swift, Kotlin (`android/game`) ve Go (ayrı repo, `blocknova-server`). `contracts/duel/v1` üçünü aynı tutar.
  Yayınlanmış örnekler değişmez; kural bilerek değişirse `DuelRules.version` artar ve `v2` klasörü açılır.
- `ContinueCredits` kullanılmış işlem numaralarını silmez; silinirse Apple'ın yeniden gönderdiği işlem ikinci hak doğurur.
- Game Center kimlikleri değiştirilemez; kodda ve betikte aynı olmalıdır.
- Ses çalma ana iş parçacığında yapılmaz. Telefonda ilk ses 43 ms bekletiyor, bu da sürüklemeyi takıyordu.
- Oyun Game Center'ı ya da iCloud'u asla beklemez.

## Test

`BlockNovaTests` kuralları, kayıt taşımayı ve düzeltilmiş hataları kapsar. Xcode'da `Cmd+U`.
