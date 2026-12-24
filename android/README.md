# Block Nova Android

Kotlin + Jetpack Compose. En düşük Android 8.0 (API 26). Bu klasörü Android Studio'da aç.

| Yer | Sorumluluk |
|---|---|
| `game/` | Oyun kuralları, kayıt biçimi. Saf Kotlin; Android sınıfı kullanmak derleme hatası verir |
| `app/engine` | Küçük sahne ağacı (düğüm, eylem, çizim). SpriteKit kurallarını izler: y yukarı artar, boylar dp |
| `app/services` | Ses, titreşim, ayarlar |
| `app/ui` | Tema, efektler, oyun sahnesi, ekranlar |

- Hamle, animasyondan **önce** `GameSession.place` içinde baştan sona çözülür; sahne yalnızca sonucu canlandırır.
- Puan, şekil ya da dağıtım kuralı değişirse iOS'takiyle (`BlockNova/Game`) birlikte değişmeli. Düello kurallarını `contracts/duel/v1` örnekleri denetler.
- Sesler kopyalanmaz, `BlockNova/Resources/Sounds` klasöründen alınır.
- `BlockShapeType` adları ve `GameSaveStore` / `HighScoreStore` anahtarları değişmez: oyuncuların kayıtları bunlara bağlı.
- İmza anahtarı repoya eklenmez.

```bash
./gradlew :game:test :app:testDebugUnitTest :app:assembleDebug
```

Henüz yok: liderlik tablosu, canla devam etme, düello, meydan okuma.
