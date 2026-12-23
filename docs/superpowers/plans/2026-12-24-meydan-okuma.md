# Meydan Okuma uygulama planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Amaç:** Arkadaşların Game Center üzerinden skor yarıştırdığı mod. iOS 26+, sunucu yok.

**Yapı:** `GameMode` oyunun türünü taşır. Meydan okuma oturumu kayıt deposu almaz, bu yüzden tek kişilik kayda
dokunamaz. Skoru `GameCenterService` doğru tablolara gönderir. Apple ekranları ve bağlantı `ChallengeService`'tedir.

**Tasarım:** [multiplayer tasarımı](../specs/2026-12-23-multiplayer-design.md)

bir kopyada derlendi; 34 test geçti (28 eski + 6 yeni). Gerçek Game Center ile denenmedi.

## Sabit kurallar

- En düşük iOS 18.0, Swift 6, harici bağımlılık yok. iOS 26 kodu `#available` arkasında kalır.
- `com.novablock.highscore`, `GameSaveStore` ve `HighScoreStore` anahtarları değişmez.
- Açılış eşitlemesi meydan okuma tablosuna asla skor göndermez.

| Kimlik (sonradan değiştirilemez) | Tür |
|---|---|
| `com.novablock.challenge` | Gizli liderlik tablosu |
| `com.novablock.challenge.endless` | Meydan okuma |
| `com.novablock.activity.challenge` | Etkinlik |

## Görev 1: Kod (tamam, dal: `feature/meydan-okuma`)

- [x] `git fetch && git switch -c feature/meydan-okuma origin/main`
      Çakışırsa dosyaları elle uyarla, testleri değiştirme.
- [x] Bütün testleri çalıştır (beklenen: 34 geçer) ve Release derle.
- [x] Simülatörde bak: üç temada ana ekran ve Arkadaşlar sayfası; tek kişilik oyunu yarıda bırakıp geri dönme.
- [x] Commit: `feat: Game Center meydan okuması`

| Dosya | Değişiklik |
|---|---|
| `Game/Session/GameMode.swift` (yeni) | `.solo`, `.challenge` |
| `Game/Session/GameSession.swift` | `saves` isteğe bağlı |
| `Services/GameCenterService.swift` | `ScoreSubmitting`, `leaderboardIDs(for:)`, `onSignIn` |
| `Services/ChallengeService.swift` (yeni) | Apple ekranı, etkin meydan okuma sorgusu, bağlantı dinleyicisi |
| `Services/AppServices.swift` | Servisleri bağlar, testte sahte skor alıcısı kabul eder |
| `UI/Game/GameScreenModel.swift` | `mode`, `leave()`; her deneme en çok bir kez gönderilir |
| `App/AppRouter.swift`, `App/RootView.swift` | Mod seçimi, yükleme bitene kadar bekleyen bağlantı, sayfa |
| `UI/Friends/FriendsView.swift` (yeni), `UI/Home/HomeView.swift` | Sayfa ve düğme |
| `UI/Game/GameOverOverlayView.swift`, `GameContainerView.swift` | *Yeni deneme* yazısı |
| `BlockNovaTests/ChallengeTests.swift` (yeni) | 6 test |

## Görev 2: Game Center ayarları

- [x] Türkçe metinler ve iki adet 3840 × 2160 görsel (`docs/game-center/`).
- [x] `Tools/setup_game_center.py`: tabloyu, meydan okumayı ve etkinliği oluşturur. `--create` olmadan yalnızca gösterir.
- [ ] **Kullanıcı onayından sonra** `python3 Tools/setup_game_center.py --create`.

## Görev 3: iPhone'da deneme (iOS 26+, iki Apple hesabı)

- [ ] Meydan oku → arkadaş seç → iki telefonda oyna → sıralama doğru mu?
- [ ] Rekorun altındaki skor da deneme olarak sayılıyor mu?
- [ ] Oyunu yarıda bırakınca skor gidiyor mu?
- [ ] Uygulamayı kapatıp açınca deneme hakkı harcanmıyor, değil mi?
- [ ] Games uygulamasında *Oyna*: oyun açıkken ve tamamen kapalıyken doğru oyunu açıyor mu?
- [x] `ARCHITECTURE.md` ve `TEST_CHECKLIST.md` güncelle, commit et.
