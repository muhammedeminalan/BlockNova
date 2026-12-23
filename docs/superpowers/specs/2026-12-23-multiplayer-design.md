# Multiplayer tasarımı: Meydan Okuma + 1v1 Düello

Tarih: 2026-12-23 · Durum: **kod bitti (2026-12-24)**, gerçek Game Center denemesi bekliyor

## Amaç

Kendi sunucumuz olmadan, yalnızca Game Center (GameKit) ile iki mod:

1. **Meydan Okuma:** Arkadaşlar farklı zamanlarda oynar, en yüksek skor kazanır. iOS 26+.
2. **1v1 Düello:** İki arkadaş aynı anda, aynı parçalarla 2 dakika yarışır. iOS 18+.

**Kapsam dışı (ilk sürüm):** rastgele rakip, 2'den fazla oyuncu, parti kodu, sohbet, düello istatistiği
ve sıralaması, rakibe saldırı, Android, hile koruması için sunucu.

## Verilen kararlar

| Konu | Karar | Neden |
|---|---|---|
| Düello süresi | 120 saniye, yüksek skor kazanır | Kısa, herkes aynı anda bitirir |
| Parçalar | İki oyuncuya aynı sıra | Tek kişilik dağıtıcı üç parçayı tahtaya göre seçip sığdığını kanıtlar; aynı tohumla bile farklı parça verir. Ortak sırada bu garanti olamaz, bir sonraki satır bu yüzden var |
| Hamle kalmazsa | Tahta temizlenir, 250 puan düşer (en az 0), seri sıfırlanır, tahta boşaltma ödülü verilmez, oyun sürer | Kimse 2 dakikayı bekleyerek geçirmez |
| Eşleşme | Yalnızca davet (`inviteOnly`) | Oyuncu azken rastgele havuz boş kalır |
| Rakip kendi çıkarsa | Kalan kazanır | Çıkış mesajı açıkça gelir |
| Bağlantı koparsa | 10 sn beklenir, dönmezse **maç sayılmaz** | Kimin interneti gitti bilinemez; iki telefon da "kazandın" derdi |
| Düello skoru | Rekora, liderliğe ve kayda yazılmaz | Kuralları farklı |
| Meydan okuma skoru | Kişisel rekora ve ana liderliğe de sayılır | Kuralları tek kişilikle aynı |

Süre ve ceza tek yerde sabittir (`DuelRules`); denemeden sonra değiştirilebilir.

## Oyuncu ne görür?

Ana ekrana **Arkadaşlar** düğmesi gelir. Açılan sayfada iki kart olur:

- **1v1 Düello** → Apple'ın davet ekranı → 3-2-1 → maç → sonuç → *Tekrar oyna* / *Ana menü*
- **Meydan Okuma** (iOS 26 altında görünmez) → *Meydan oku* Apple'ın ekranını açar, *Sıramı oyna* yeni oyun başlatır
  (süren meydan okuma yoksa kapalıdır)

Düello ekranı mevcut oyun ekranıdır. Üstte rekor yerine kalan süre, rakibin adı, skoru ve
küçük tahtası bulunur. Üç temada da aynı yerleşim kullanılır; renk ve yazı `Theme`'den gelir.

Game Center'a giriş yoksa, liderlikteki mevcut uyarının aynısı çıkar.

## Mimari

Kural aynı kalır: oyun mantığı GameKit'i bilmez, GameKit'e dokunan kod `Services/` içindedir.

| Dosya | Sorumluluk |
|---|---|
| `Game/Logic/PieceSource.swift` (yeni) | Parça kaynağı protokolü; `ShapeDispenser` buna uyar |
| `Game/Duel/SharedPieceSequence.swift` (yeni) | Tohumdan, tahtaya bakmadan aynı parça sırasını üretir |
| `Game/Logic/GameRules.swift` (yeni) | Hamle kalmayınca ne olacağı (`StuckRule`) |
| `Game/Duel/DuelRules.swift` (yeni) | Süre, ceza, bekleme süreleri, sürüm |
| `Game/Session/GameSession.swift` | Kayıt ve rekor isteğe bağlı olur, `StuckRule` alır |
| `Game/Duel/DuelMessage.swift` (yeni) | Telefonlar arası mesajlar ve doğrulama |
| `Game/Duel/DuelMatch.swift` (yeni) | Maç durum makinesi: el sıkışma, süre, sonuç |
| `Game/Duel/DuelTransport.swift` (yeni) | Gönder/al protokolü; testte bellek içi karşılığı kullanılır |
| `Services/GameKitDuelTransport.swift` (yeni) | `GKMatch` bağdaştırıcısı |
| `Services/MatchmakingService.swift` (yeni) | Davet ekranı, gelen davet, dinleyici kaydı |
| `Services/ChallengeService.swift` (yeni) | iOS 26 meydan okuma ekranları ve etkinlik bağlantısı |
| `Services/GameCenterService.swift` | Skoru doğru tablolara gönderir |
| `App/AppRouter.swift`, `RootView.swift` | Düello ekranı ve bekleyen davet |
| `UI/Friends/`, `UI/Duel/` (yeni) | Arkadaşlarla sayfası, düello göstergesi, geri sayım, sonuç |

## Meydan Okuma ayrıntıları

- **Ayrı, gizli liderlik tablosu** (`com.novablock.challenge`, klasik, *Best Score*). Mevcut tabloyu
  kullanamayız: uygulama açılışta eski rekoru yeniden gönderiyor ve her gönderim bir deneme hakkı harcar.
  Ana tablonun açılış eşitlemesi olduğu gibi kalır.
- **Her deneme boş tahtayla başlar.** Yarım kalan tek kişilik oyun meydan okumaya taşınamaz ve silinmez.
- Oyun sonundaki düğmede *Tekrar oyna* yerine *Yeni deneme* yazar.
- Skor oyun bitince, rekor olmasa bile gönderilir. Oyuncu yarıda çıkarsa o anki skor gönderilir.
- **Bilinen sınır:** Uygulama zorla kapatılırsa skor gönderilemez, deneme harcanmamış olur.
- Games uygulamasından *Oyna* denince etkinlik bağlantısı (`GKGameActivityListener`) doğrudan yeni
  meydan okuma oyununu açar. Uygulama kapalıyken gelen bağlantı, yükleme bitene kadar bekletilir.

## Düello akışı

1. İki telefon bağlanır (`expectedPlayerCount == 0`).
2. İkisi de `hello(version, round, nonce)` gönderir. Tohum = iki nonce'un XOR'u; ev sahibi seçilmez.
   Sürüm farklıysa "İkiniz de uygulamayı güncelleyin" denir.
3. Karşının `hello`'sunu alan `ready` gönderir. `ready` hem gönderilip hem alınınca 3-2-1 başlar.
4. Her hamlede `progress(score, board)` gider. Tahta 64 bitlik dolu/boş haritasıdır.
5. Süre bitince dokunma kapanır, `final(score)` gider. Sonuç iki `final`'e göre belirlenir; eşitse berabere.
   10 saniyede `final` gelmezse maç sayılmaz. Son `progress` ile karar verilmez: iki telefon farklı sonuç gösterebilirdi.
6. *Tekrar oyna*'ya iki taraf da basarsa aynı bağlantıda `round + 1` ile 2. adıma dönülür.

Ayrıca: `leave` mesajı bilerek çıkışı bildirir. Bütün mesajlar sıralı ve kayıpsız (`.reliable`) gider.
Süre `ContinuousClock` ile ölçülür; uygulama arka plandayken de işler.

**Gelen veri güvenilmezdir.** 1 KB'tan büyük, çözülemeyen, eski `round`'a ait veya negatif skorlu mesaj
atılır. Değiştirilmiş bir uygulama yine de sahte skor gönderebilir; sunucusuz modelin kabul edilen sınırıdır.

**Davet gelince:** Tek kişilik oyundaysa oyun zaten her hamlede kayıtlıdır, düelloya geçilir. Düellodaysa
yeni davet yok sayılır. Beklerken *Vazgeç* vardır; bağlantı 30 saniyede kurulmazsa neden yazılır ve *Ana menü* sunulur. Yeniden denemek yeni davet demektir.

## Yapım sırası

Her adım kendi başına derlenir, testleri geçer ve ayrı commit olur.

- [x] **1. Meydan okuma:** oyun türü, isteğe bağlı kayıt, skor gönderimi, *Arkadaşlar* sayfası, bağlantı.
      Ayrıntı: [plan](../plans/2026-12-24-meydan-okuma.md)
- [ ] **2. App Store Connect:** görseller ve `Tools/setup_game_center.py` hazır; gönderme kullanıcı onayı bekliyor.
- [x] **3. Düello çekirdeği:** `PieceSource`, `GameRules`, isteğe bağlı rekor, ortak parça sırası, mesajlar, durum makinesi. Ekran ve GameKit yok.
- [x] **4. Düello ekranı:** gösterge, geri sayım, sonuç. Yalnızca DEBUG'da çalışan sahte rakiple simülatörde denenir.
- [x] **5. GameKit bağlantısı:** davet, gelen davet, kopma, tekrar maç.
- [ ] **6. Gerçek deneme:** iki iPhone, [`TEST_CHECKLIST.md`](../../../TEST_CHECKLIST.md) listesi.

Meydan okuma 2. adımdan sonra tek başına yayınlanabilir; düelloyu beklemez.

## Testler

**Otomatik**
- Aynı tohum iki farklı tahtada aynı parçaları verir. Sıra sabit bir örnekle karşılaştırılır; böylece
  güncelleme eski ve yeni sürüm arasında sırayı sessizce değiştiremez.
- Düello oturumu tek kişilik kaydı ve rekoru değiştirmez.
- Hamle kalmayınca tahta temizlenir, ceza uygulanır, skor eksiye düşmez.
- Bellek içi iki oyuncu: normal bitiş, beraberlik, çıkış, kopma, geri bağlanma, sürüm farkı, tekrar maç.
- Bozuk, büyük ve eski `round`'lu mesajlar atılır.
- Meydan okuma: rekor olmayan skor da gider; açılış eşitlemesi meydan okuma tablosuna dokunmaz.

**İki iPhone ile elle**
- Davet uygulama açıkken, arka plandayken ve kapalıyken kabul edilir.
- Wi-Fi ↔ hücresel maç, maç ortasında uçak modu, arka plana alma, telefon araması.
- iOS 18 cihazda meydan okuma görünmez, düello çalışır.

## App Store Connect tarafı

| İş | Kim |
|---|---|
| Kurulum betiği ve Türkçe metinler | Claude |
| 3840 × 2160 meydan okuma ve etkinlik görselleri | Claude, Nova temasından |
| Tablo, meydan okuma ve etkinliği App Store Connect'e göndermek | Betik, senin onayınla (kimlikler sonradan değiştirilemez) |
| İki iPhone, birbirine Game Center'da arkadaş iki Apple hesabı | Sen |
| Yeni sürümü ve Game Center öğelerini incelemeye göndermek | Sen |

## Yapım sırasında doğrulanacaklar

- Apple'ın bir sayfası tekrarlanabilir meydan okumanın *yenilenen* tablo istediğini söylüyor; başka yerler
  klasik tabloda deneme sayısı ve süre seçilebildiğini anlatıyor. App Store Connect klasik tabloyu kabul etmezse
  haftalık yenilenen tabloya geçilir.
- `inviteOnly` ekranı yakındaki cihazlar için yerel ağ izni metni istiyor mu, gerçek cihazda bakılacak.
- 250 puanlık ceza ve 120 saniye, gerçek maçlardan sonra ayarlanacak. Kombo çarpanı (en çok ×8) ve 1000 puanlık
  tahta boşaltma ödülü sonradan eklendi; 250 puan bunların yanında hafif kalabilir.

## Kaynaklar

- [Meydan okuma oluşturma](https://developer.apple.com/documentation/gamekit/creating-engaging-challenges-from-leaderboards)
- [Meydan okuma için tablo seçimi](https://developer.apple.com/documentation/gamekit/choosing-a-leaderboard-for-your-challenges)
- [Etkinlikler](https://developer.apple.com/documentation/gamekit/creating-activities-for-your-game)
- [Oyuncu bulma](https://developer.apple.com/documentation/gamekit/finding-multiple-players-for-a-game)
- [Gerçek zamanlı veri](https://developer.apple.com/documentation/gamekit/exchanging-data-between-players-in-real-time-games)
- [Meydan okuma alanları](https://developer.apple.com/help/app-store-connect/reference/challenges)
