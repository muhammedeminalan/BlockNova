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
| Servisler | `Services/` | Kayıt, rekor (iCloud), Game Center, ses, titreşim, ayarlar |
| Sahne | `UI/Scenes`, `UI/Nodes` | Dokunma → hamle, hamle sonucu → animasyon |
| Tema | `UI/Theme` | Yedi tema: renkler, yazılar, blok, maskot ve arka plan çizimleri |
| Efektler | `UI/Effects` | Kırılma, parçacık ve kombo yazıları; her temanın kendi dosyası var |
| Ekranlar | `UI/Home`, `UI/Game`, `UI/Settings`, `UI/Loading` | SwiftUI |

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
| Yeni şekil | `Game/Models/BlockShape.swift` + `Theme.colorIndex(for:)` |
| Tema renkleri, yazı tipi | `UI/Theme/Theme.swift`, `Theme+Fan.swift` |
| Blok ve tahta görünümü | `UI/Theme/TileArt.swift` |
| Kırılma efekti | `UI/Effects/ClearEffects+<Tema>.swift` |
| Sesler ve müzik | `Tools/generate_sounds.py`, sonra `python3 Tools/generate_sounds.py` |
| Uygulama simgeleri | `Tools/generate_icons.swift`; çalıştırma komutu dosyanın başında |
| Sürükleme hissi | `GameScene.dragGain`, `GameScene.liftDuration` |
| Ölçüler | `UI/Scenes/SceneMetrics.swift` |

## Bozulmaması gerekenler

- `BlockShapeType` isimleri ve `GameSaveStore` / `HighScoreStore` anahtarları: oyuncuların kayıtları bunlara bağlı.
- `GameSaveStore`, 1.0.4 ve öncesinin renk kodlu kayıtlarını da okur.
- Ses çalma ana iş parçacığında yapılmaz. Telefonda ilk ses 43 ms bekletiyor, bu da sürüklemeyi takıyordu.
- Oyun Game Center'ı ya da iCloud'u asla beklemez.

## Test

`BlockNovaTests` kuralları, kayıt taşımayı ve düzeltilmiş hataları kapsar. Xcode'da `Cmd+U`.
