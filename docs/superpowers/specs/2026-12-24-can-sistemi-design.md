# Can sistemi tasarımı

Tarih: 2026-12-24 · Durum: **onaylandı (2026-12-24)** · Sürüm: 1.2.0

[Devam et hakkı tasarımının](2026-12-24-devam-et-hakki-design.md) yerine geçer. Orada yazan şu kurallar aynen sürer:
uzatılan skor yalnızca kişisel rekora yazılır, en dolu 3 satır boşalır, yalnızca tek kişilik oyunda vardır,
biten oyun oyuncu karar verene kadar saklanır, fiyat koda yazılmaz.

## Kural

Bir oyun en fazla 3 kez uzatılır. Her devam öncekinin iki katı can ister.

| Aynı oyunda | Gereken can |
|---|---|
| 1. devam | 1 |
| 2. devam | 2 |
| 3. devam | 4 |

Yeni oyunda sayım baştan başlar. Fiyat değil can sayısı katlanır; yoksa önceden can alan oyuncu artıştan kaçardı.

## Ürünler

| Ürün | Kimlik | Can | Fiyat |
|---|---|---|---|
| 1 can | `com.novablock.continue` | 1 | 19,99 TL |
| 5 can | `com.novablock.lives5` | 5 | 79,99 TL |

İkisi de tüketilebilir, yalnızca Türkiye'de satılır. Oyun sonunda eksik canlar tek ödemede, "1 can" ürününden
adetle alınır (`Product.PurchaseOption.quantity`). Bunun için ayrı ürün açılmaz.

## Oyuncu ne görür?

**Ana ekran:** Sağ üstte kalp, can sayısı ve artı. Dokununca can ekranı açılır: kaç canı olduğu, kural, iki satın alma
düğmesi. Ürünler yüklenmediyse ve can yoksa sayaç görünmez.

**Oyun bitti kartı:**

| Durum | Düğme | Altında |
|---|---|---|
| Can yetiyor | Devam et · 2 can | 5 canın var |
| Can yetmiyor | Devam et · ₺39,98 | 2 can gerekir (canı varsa: 2 can gerekir, 1 canın var) |
| Ödeme sürüyor | Bekleme göstergesi | |
| Ebeveyn onayı bekleniyor | Onay bekleniyor | |
| 3 devam kullanıldı ya da ürün yok ve can yetmiyor | Düğme yok | |

Ödenen tutar yalnızca eksik canlar içindir. Liderlik notu her zaman görünür.

## Can defteri

`LifeLedger` her Apple işlemi için üç şey tutar: kaç can verdi, kaçı kullanıldı, iade edildi mi.
Kalan can, iade edilmemiş işlemlerin kullanılmamış canlarının toplamıdır.

İki cihazın defteri işlem işlem birleşir: `verilen` ve `kullanılan` için büyük olan, `iade` için biri yeterlidir. Bu yüzden:

- Aynı işlem iki kez gelirse can bir kez sayılır.
- Bakiye hiç eksiye düşmez; yeni alınan can eski bir borca gitmez.
- İade yalnızca o işlemin kullanılmamış canlarını siler.
- Birleştirme sırası sonucu değiştirmez.

Defter `UserDefaults`'ta ve iCloud'da (`NSUbiquitousKeyValueStore`) aynı anahtarla durur. Uygulama silinip kurulursa
canlar iCloud'dan döner.

**Bilinen sınırlar:** iCloud kapalıysa uygulamayı silen oyuncu canlarını kaybeder. İki cihaz çevrimdışıyken aynı canı
kullanırsa can bir kez düşer; hata oyuncu lehinedir.

## Ödeme sırası

1. Can deftere yazılır, sonra işlem kapatılır (`finish()`).
2. Devam ederken hangi işlemden kaç can kullanılacağı hesaplanır (`LifePayment`) ve oyun kaydına yazılır.
3. Aynı ödeme deftere işlenir. İşlemek tekrarlanabilir; uygulama 2 ile 3 arasında kapanırsa açılışta bir kez daha işlenir.

## Eski kayıtlar

1.1.0'ın kayıtları okunur. Yalnızca TestFlight'a çıkan 1.2.0 (8)'in hakları ve uzatılmış oyunu taşınmaz.

## Testler

- Can sayısı 1, 2, 4; dördüncü devam yok; yeni oyunda baştan.
- Defter: tekrar gelen işlem, iade, iki cihazın birleşmesi, yeniden açılış.
- Kart: can yeterse satın alma açılmaz; yetmezse yalnızca eksik kadar alınır.
- Kapanma, onay bekleme, ödeme sırasında ekrandan ayrılma.
- Yerel mağaza: tekli, adetli ve 5'li satın alma.
- TestFlight'ta elle: iki ürün, silip yeniden kurunca canların dönmesi.
