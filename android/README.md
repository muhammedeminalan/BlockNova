# Block Nova Android

Kotlin + Jetpack Compose. En düşük Android 8.0 (API 26). Bu klasörü Android Studio'da aç.

| Yer | Sorumluluk |
|---|---|
| `game/` | Oyun kuralları, kayıt biçimi. Saf Kotlin; Android sınıfı kullanmak derleme hatası verir |
| `app/engine` | Küçük sahne ağacı (düğüm, eylem, çizim). SpriteKit kurallarını izler: y yukarı artar, boylar dp |
| `app/services` | Ses, titreşim, ayarlar, düello bağlantısı |
| `app/ui` | Tema, efektler, oyun sahnesi, ekranlar |

- Hamle, animasyondan **önce** `GameSession.place` içinde baştan sona çözülür; sahne yalnızca sonucu canlandırır.
- Puan, şekil ya da dağıtım kuralı değişirse iOS'takiyle (`BlockNova/Game`) birlikte değişmeli. Düello kurallarını `contracts/duel/v1` örnekleri denetler.
- Sesler kopyalanmaz, `BlockNova/Resources/Sounds` klasöründen alınır.
- `BlockShapeType` adları ve `GameSaveStore` / `HighScoreStore` / `DuelHistoryStore` anahtarları değişmez: oyuncuların kayıtları bunlara bağlı.
- İmza anahtarı repoya eklenmez.

```bash
./gradlew :game:test :app:testDebugUnitTest :app:assembleDebug
```

## Düelloyu dene

Yayın sürümü Render'daki sunucuya, deneme (debug) sürümü bilgisayarındakine bağlanır. Sunucu: `blocknova-server` reposu.
Render'ın ücretsiz sunucusu 15 dakika boş kalınca uyur; ilk bağlantı bir dakika sürebilir. Bilgisayarda denemek için:

1. Sunucu klasöründe `make run`. Ekrana telefon için kurulum komutunu yazar.
2. O komutu bu klasörde çalıştır. Emülatörde adres vermek gerekmez: `./gradlew :app:installDebug`
3. Bir telefonda **Düello → Oda kur**, ötekinde kodu gir. İkinci telefon yoksa sunucu klasöründe `make bot code=KOD`.

## Hangi dosya ne iş yapıyor?

`game/` içinde oyunun aklı, `app/` içinde görünen her şey vardır. `game/` ekranı bilmez.

**`game/`: kurallar**

| Dosya | İşi |
|---|---|
| `GameSession.kt` | Bir oyunun tamamı. **`place`** hamleyi baştan sona çözer |
| `GameBoard.kt` | 8×8 tahta: sığıyor mu, hangi çizgi doldu? |
| `BoardMask.kt` | Tahtanın 64 bitlik hızlı hali; parça ararken kullanılır |
| `BlockShape.kt`, `GridPoint.kt` | Parça şekilleri ve hücre adresi |
| `ScoreRules.kt` | Puanlar ve kombo çarpanı |
| `PieceSource.kt` | Parçalar nereden gelir? Düelloda sunucunun listesinden |
| `ShapeDispenser.kt` | Tek kişilik oyunda parça seçer |
| `StuckRule.kt` | Hamle kalmayınca: oyun biter ya da (düelloda) tahta boşalır |
| `Storage.kt` | Yarım oyunun ve rekorun kaydı |
| `duel/DuelMatch.kt` | **Düellonun akışı:** oda, geri sayım, kopma, geri dönme, sonuç |
| `duel/DuelMessages.kt` | Sunucuyla konuşulan JSON mesajları |
| `duel/DuelHistory.kt` | Son 500 düellonun kaydı. Yalnızca telefonda durur |

**`app/`: ekranlar ve telefon**

| Dosya | İşi |
|---|---|
| `MainActivity.kt` | Başlangıç noktası; hangi ekranın açık olduğuna karar verir |
| `engine/` | Küçük çizim motoru: `Node` (nesne), `Action` (hareket), `Drawing`, `SceneView` (Compose'a bağlar) |
| `services/DuelSocket.kt` | Sunucuya WebSocket bağlantısı |
| `services/` diğerleri | `Settings` (ayar ve ad), `SoundPlayer`, `Feedback` (ses ve titreşim) |
| `ui/home`, `ui/settings` | Ana ekran ve ayarlar |
| `ui/game/GameScene.kt` | Tahta sahnesi: sürüklemeyi hamleye çevirir. Tek kişilik oyun ve düello ortak kullanır |
| `ui/game/` diğerleri | `GameScreen` (skor, bitiş kartı), `GameScreenModel` (durum), `BoardNode` (tahta çizimi), `SceneMetrics` (ölçüler) |
| `ui/duel/DuelLobbyScreen.kt` | Ad, *Oda kur*, *Koda katıl* ve bekleme ekranı |
| `ui/duel/DuelScreen.kt` | Maç ekranı: iki skor, süre, geri sayım, sonuç |
| `ui/duel/DuelHistoryScreen.kt` | Geçmiş düellolar: toplamlar, maç listesi, silme |
| `ui/duel/DuelScreenModel.kt` | `DuelMatch` ile ekranlar arasındaki köprü |
| `ui/theme`, `ui/effects` | Yedi temanın renkleri, blokları ve patlama efektleri |
| `src/debug/AndroidManifest.xml` | Deneme sürümü bilgisayardaki sunucuya şifresiz bağlanabilsin diye |

**Düelloda bir hamlenin yolu**

```text
parmak → GameScene → GameSession.place      (ekranda hemen oynar)
                   → DuelMatch.moveMade → DuelSocket → sunucu
sunucu → DuelSocket → DuelMatch.receive → DuelScreenModel → DuelScreen
```

Henüz yok: liderlik tablosu, canla devam etme, meydan okuma.
