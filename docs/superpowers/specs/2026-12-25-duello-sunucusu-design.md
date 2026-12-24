# Düello sunucusu: teknik ve mimari analiz

Tarih: 2026-12-25 · Durum: 1. aşamanın Go kuralları `blocknova-server` reposunda; işaretlenmemiş kararlar öneridir

## Özet

Android'de 1v1 düello için Go ile küçük bir servis yazılır. Tek süreç, tek sunucu, veritabanı yok.

- **Sunucu hakemdir.** Telefon hamleyi gönderir, puanı sunucu hesaplar, sonucu sunucu ilan eder.
- **Oyuncu gecikme hissetmez.** Telefon hamleyi kendi ekranında hemen oynatır, cevabı beklemez.
- **Bağlantı:** TLS üzerinden WebSocket, JSON mesajlar.
- **Eşleşme:** 6 haneli kod ya da bağlantıyla arkadaş daveti.
- **Yayın:** Docker imajı → GitHub Actions → tek VPS. Önde Caddy durur.

Google Play Games'te bunun hazır karşılığı yok: Google gerçek zamanlı çok oyunculu API'yi
31 Mart 2020'de kapattı. Android için ayrı bir servis şart.

### "Hata payı yok" ne demek?

Sıfır arıza sözü verilemez; tek sunucu bir gün kapanabilir. Verilebilecek sözler şunlardır ve ölçülür:

| Söz | Nasıl sağlanır | Ölçü |
|---|---|---|
| İki telefon asla çelişen sonuç göstermez | Sonucu yalnızca sunucu ilan eder | Uçtan uca test, her sürümde |
| Üç dildeki kurallar birbirinden kaymaz | Ortak test dosyaları + her hamlede sağlama | `rule_mismatch_total` = 0 |
| Kısa kopma maçı bozmaz | Numaralı hamle, yeniden bağlanma, tekrar gönderme | Kopma testleri |
| Bir maçtaki hata diğerlerini düşürmez | Her oda ayrı, panik odada kalır | `room_panic_total` = 0 |
| Sunucu çökse de tek kişilik oyun etkilenmez | Oyun hiçbir adımda sunucuyu beklemez | Uçak modunda test |

## Bugünkü durum

**iOS'taki düello eşler arasıdır.** İki telefon aynı kodu çalıştırır, tohumu birlikte üretir ve skorunu
kendi bildirir (`DuelMatch`). Bunun kabul edilmiş iki sınırı var:

- Değiştirilmiş bir uygulama sahte skor gönderebilir.
- Bağlantı koparsa kimin koptuğu bilinemez, bu yüzden maç sayılmaz.

Hakem sunucu ikisini de çözer. Yalnızca mesaj aktaran bir sunucu kopanı bilir, ama sahte skoru engelleyemez.

**Android'de eksik olanlar** (kodda görüldü):

| Eksik | Yer |
|---|---|
| İnternet izni yok, yalnızca `VIBRATE` var | `AndroidManifest.xml` |
| Hamle kalmayınca tahtayı temizleyen kural yok | `GameSession.kt` |
| Kayıtsız ve rekorsuz oturum açılamıyor | `GameSession.kt` |
| Parça kaynağı değiştirilemiyor, `ShapeDispenser`'a bağlı | `GameSession.kt` |
| Düello ekranı, ağ katmanı, Arkadaşlar sayfası | Yeni yazılacak |
| Play imza anahtarı | Davet bağlantısı bunu bekler (bkz. Davet) |

## Kararlar

### Seçenekler

| | A. Aktarıcı | **B. Hakem sunucu (öneri)** | C. Hazır sistem (Nakama, Firebase) |
|---|---|---|---|
| Sunucunun işi | Mesajı karşıya iletir | Hamleyi doğrular, puanlar | Eşleşme ve oda hazır gelir |
| Sahte skor | Mümkün | Geçersiz hamle reddedilir | Kuralı yine biz yazarız |
| Kopmada kazanan | Belli, ama skoru telefon söyler | Belli | Belli |
| Go'daki kural kodu | Yok | Yalnızca düello kuralları | B ile aynı |
| Bakım | En az | Az | Nakama ayrıca veritabanı ister; Firebase bizi Google'a bağlar |

**B öneriliyor.** Kurallar küçük ve rastgelelik içermez: 8x8 tahta, puan, seri, ceza. En karmaşık parça olan
tek kişilik dağıtıcı (`ShapeDispenser`) düelloda kullanılmadığı için Go'ya taşınmaz.

### Karar tablosu

| # | Konu | Öneri | Neden |
|---|---|---|---|
| 1 | Kim kiminle oynar? | **Karar (2026-12-25):** önce Android ↔ Android; protokol iOS'a hazır | iOS canlıda ve çalışıyor. Çapraz oyun 6. aşama |
| 2 | Eşleşme | **Karar (2026-12-25):** oda kodu. Kodu giren doğrudan odaya girer, ayrı bir "kabul et" adımı yoktur | Basit; oyuncu azken rastgele havuz boş kalır |
| 3 | 10 sn'den uzun kopan | **Kaybeder** | Artık kimin koptuğu biliniyor. iOS'ta maç sayılmıyor |
| 4 | İkisi birden koparsa | Maç sayılmaz | Sorun büyük olasılıkla sunucuda |
| 5 | Hesap | Yok. Oyuncu bir takma ad yazar | Saklanacak veri doğmaz |
| 6 | Veritabanı, Redis | **Karar (2026-12-25):** ilk sürümde yok, hiçbir şey kaydedilmez. Maç geçmişi, oda mantığı denendikten sonra konuşulur | Kalıcı hiçbir şey yok |
| 7 | Kod yeri | **Karar (2026-12-25):** ayrı repo, `blocknova-server`. Herkese açık olması öneriliyor | Sunucu kendi başına yayınlanır. GitHub'ın "yayından önce onay" özelliği ücretsiz planda yalnızca açık repolarda var |
| 8 | Açıklamalar | **Karar (2026-12-25):** sunucunun bütün kodu, README ve mimari belgeleri Türkçe ve ayrıntılı açıklanır | Kod okununca anlaşılsın |

**Kapsam dışı:** rastgele rakip, sıralama, istatistik, sohbet, 2'den fazla oyuncu, anlık bildirim,
meydan okuma. Sıralama ya da arkadaş listesi istendiği gün PostgreSQL eklenir; bugünden hazırlık yapılmaz.

## Mimari

```mermaid
flowchart LR
  A[Android A] -- WSS --> C[Caddy<br>TLS]
  B[Android B] -- WSS --> C
  C --> S
  subgraph S["duel-server, tek Go süreci"]
    W[ws<br>bağlantı] --> L[lobby<br>kod → oda]
    W --> R[room<br>oda başına 1 goroutine]
    L --> R
    R --> K[rules<br>saf kural kodu]
  end
  S -- "metrics, iç ağ" --> M[İzleme]
```

| Paket | Sorumluluk | Bilmediği |
|---|---|---|
| `internal/rules` | Tahta, şekil, puan, parça sırası, oturum | Ağ, saat, JSON |
| `internal/room` | Bir maçın durum makinesi | WebSocket |
| `internal/lobby` | Kod üretme, odayı bulma, süresi dolanı silme | Oyun kuralı |
| `internal/ws` | Bağlantı, mesaj çözme, sınırlar | Oyun kuralı |
| `cmd/duel-server` | Ayarları okur, parçaları birleştirir, düzgün kapanır | |
| `cmd/duelbot` | Sahte oyuncu: duman testi ve yük testi | |

Dış bağımlılık iki tane: `github.com/coder/websocket` ve `prometheus/client_golang`.
Gerisi standart kütüphane (`net/http`, `log/slog`).

### Eşzamanlılık

**Bir odanın durumuna yalnızca o odanın goroutine'i dokunur.** Odada kilit yoktur, yarış da olamaz.

- Oda, tek bir kanaldan olay okur: hamle, bağlandı, koptu, çıktı, süre doldu.
- Her bağlantıda iki goroutine vardır: biri okur, biri yazar.
- Yazma kuyruğu sınırlıdır (32 mesaj). Dolarsa **bağlantı kapatılır**; oda yavaş telefonu asla beklemez.
- Oda goroutine'i `recover` ile korunur. Panikte yalnızca o maç iptal olur, hamle dökümü log'a yazılır.
- `lobby` haritası tek kilit kullanır ve kilit tutarken kanala yazmaz; kilitlenme böyle önlenir.
- Odanın kapanması tek yerden olur (`context` iptali). Testler geride goroutine kalmadığını denetler.

### Maçın durumları

```mermaid
stateDiagram-v2
  [*] --> Bekliyor: oda kuruldu
  Bekliyor --> GeriSayim: iki oyuncu da bağlı ve yoklamaya cevap verdi
  Bekliyor --> Kapandi: 10 dk doldu
  GeriSayim --> Oyun: 3 sn
  GeriSayim --> Kapandi: çıkış
  Oyun --> Bitiyor: 120 sn
  Oyun --> Bitti: çıkış ya da 10 sn kopma
  Bitiyor --> Bitti: iki done ya da 10 sn
  Bitti --> GeriSayim: ikisi de tekrar istedi
  Bitti --> Kapandi: 60 sn doldu
```

**Bekleme odası, kuran oyuncu kopsa da yaşar.** Kodu WhatsApp'tan gönderen oyuncu uygulamadan çıkar ve
Android bağlantıyı kesebilir. Oda bu yüzden silinirse davetlerin çoğu daha gönderilirken ölür. Oyuncu
geri gelince odasına yeniden bağlanır; arkadaşı erken geldiyse "Arkadaşın bekleniyor" görür. Android uygulamayı
tamamen kapatmış olabilir, bu yüzden telefon beklerken `token`'ı kaydeder. Davetli beklerken koparsa koltuğu 10 saniye
sonra boşalır. Geri sayımdaki kopma, oyundaki gibi 10 saniye affedilir.

### Süre

- Süreyi sunucu belirler ama iki telefonun saati eşitlenmez. `start` mesajını alan telefon 3 saniye sayar ve
  kendi saatiyle 120 saniye oynar. Mesaj birine 200 ms geç giderse o oyuncu 200 ms geç başlar ve geç bitirir;
  ikisinin süresi yine eşittir.
- Android'de saat `SystemClock.elapsedRealtime()` olmalı. `System.nanoTime()` ve `uptimeMillis()` telefon
  uyuyunca durur, oyuncuya fazladan süre verir.
- Süre bitince telefon `done` gönderir. Mesajlar sıralı geldiği için `done`'dan sonra hamle gelemez;
  iki `done` gelince sonuç hemen açıklanır.

## Protokol

> Uygulanan son hali sunucu reposundadır: `docs/protokol.md`. Tasarıma eklenenler: `check`/`ready` (maç başlamadan "orada mısın?"), `closed`, `left`.

`wss://<alan>/v1/duel`, metin çerçevesi, JSON. İki taraftan da bilinmeyen alanlar yok sayılır.

**Telefondan sunucuya**

| Mesaj | Alanlar | Not |
|---|---|---|
| `create` | `proto, rules, name` | Oda kurar |
| `join` | `proto, rules, name, code` | Odaya girer |
| `resume` | `proto, token` | Kopunca geri döner; eski bağlantının yerini **hemen** alır |
| `move` | `seq, slot, row, col, t, score, board` | `score` ve `board` telefonun kendi hesabıdır, sağlama içindir |
| `done` | `seq` | Süre bitti, son hamle buydu |
| `rematch`, `leave` | | |

**Sunucudan telefona**

| Mesaj | Alanlar | Not |
|---|---|---|
| `room` | `code, token, expiresIn` | `token` koltuğun anahtarıdır |
| `opponent` | `name, connected` | |
| `start` | `round, countdown, duration, pieces` | Bütün parça sırası baştan gelir |
| `ack` | `seq` | Bu numaraya kadar işlendi |
| `progress` | `score, board` | Rakibin durumu |
| `result` | `outcome, my, opponent, reason` | `won / lost / draw / void` |
| `error` | `code` | `room_not_found, room_full, upgrade_required, draining, rate_limited` |

Örnek: boş tahtanın sol üstüne yatay üçlü. 3 hücre × 5 = 15 puan.

```json
{"type":"move","seq":1,"slot":0,"row":0,"col":0,"t":1840,"score":15,"board":"0000000000000007"}
```

**Bilerek verilen kararlar**

- **Parça sırası tohum olarak değil, liste olarak gider** (120 üçlü; biterse başa döner). Böylece Android'e
  rastgele sayı üreteci yazılmaz, parça sıklığı da uygulama güncellemeden değişebilir. Bedeli: değiştirilmiş
  bir uygulama ileriki parçaları görebilir. Tohum göndersek de görürdü. Rastgele rakip gelirse parçalar pencere pencere verilir.
- **Tahta 16 haneli onaltılık metindir.** 64 bitlik sayı, bazı JSON araçlarında 2^53'ten sonra bozulur;
  Kotlin'de `Long` işaretlidir. Bit sırası iki platformdaki `BoardMask` ile aynıdır: `satır * 8 + sütun`.
- **`token` adreste taşınmaz**, ilk mesajda gider. Adresler log'lara yazılır.

### Kopma ve geri dönme

1. Sunucu 5 saniyede bir ping atar, 5 saniyede pong gelmezse bağlantıyı ölü sayar. Telefon da aynısını yapar.
2. Telefon oynamaya devam eder, hamleleri kuyrukta tutar.
3. Bağlanınca `resume` gönderir. Sunucu son işlediği `seq`'i ve rakibin durumunu bildirir.
4. Telefon yalnızca sonrakileri gönderir. Sunucu gördüğü `seq`'i yok sayar, bu yüzden çift puan oluşmaz.
5. Sunucu kopmayı fark ettikten 10 saniye sonra koltuk düşer. En kötü durumda rakip 20 saniye bekler.

### Kural uyuşmazlığı

Sunucu her hamlede kendi hesabını telefonunkiyle karşılaştırır. Farklıysa maç **sayılmaz**, tam hamle
dökümü log'a yazılır ve alarm çalar. O döküm doğrudan yeni bir ortak test olur. Dürüst oyuncuya
"kaybettin" dememek için ceza verilmez; dürüst iki uygulamada bu hiç olmamalıdır.

### Sürümler

- `proto` mesaj biçimi, `rules` oyun kuralıdır. Play güncellemesi herkese aynı gün ulaşmaz; sunucu her zaman
  **şimdiki ve bir önceki** sürümü destekler.
- İki oyuncunun `rules` sürümü farklıysa eşleşme olmaz: "İkiniz de uygulamayı güncelleyin."
- Sıra: önce sunucu yayına çıkar, sonra uygulama. Tersi, yeni uygulamayı eski sunucuya bağlar.

## Kuralların üç dilde aynı kalması

En büyük risk budur: aynı kural Swift, Kotlin ve Go'da ayrı yazılı olacak.

`contracts/duel/v1/*.json` ortak test dosyalarıdır. İçlerinde oyunlar vardır: parçalar, hamleler ve her
hamleden sonra beklenen skor, tahta, seri, tepsi. Dosyaları canlıdaki **Swift kodu** üretir, üç dilin testi de aynı
dosyaları okur. Biri saparsa o platformun CI'ı kırmızı olur.

Asıl dosyalar BlockNova'dadır, sunucu reposunda **kopyası** durur. Sunucunun CI'ı kopyayı BlockNova'nın `main`
dalıyla karşılaştırır; bir harf bile farklıysa kırmızı olur. Yayınlanmış `v1` dosyaları değişmez, yeni kural `v2` klasörü açar.

Mutlaka bulunacak durumlar: satır-sütun kesişimi, çarpan sınırı (×8), serinin üçüncü boş hamlede bozulması,
tahta boşaltma ödülü, hamle kalmayınca −250, skorun sıfırın altına inmemesi, geçersiz hamle.

## Arıza tablosu

| Olay | Ne olur | Oyuncu ne görür |
|---|---|---|
| 3 sn kopma | Hamleler sonra gider | Kısa "Bağlanıyor" |
| Wi-Fi'dan hücresele geçiş | `resume` eski bağlantının yerini alır | Aynı |
| Uygulama arka planda | Süre işler; bağlantı kopar ve 10 sn'de dönmezse kaybeder | "Bağlantın koptu" |
| Sonuç gelmeden kopma | Sonuç 60 sn saklanır, `resume` ile alınır | Dönerse sonuç; dönmezse "Bağlantın koptu", asla "kazandın" |
| Aynı hamle iki kez gelir | `seq` ile atılır | Hiçbir şey |
| Sunucu yayına alınıyor | Yeni oda açılmaz, süren maçlar biter | "Sunucu güncelleniyor, birazdan dene" |
| Sunucu çöker | Süren maçlar kaybolur, süreç yeniden başlar | "Maç sayılmadı" |
| VPS tamamen gider | Yeni makineye kurulum betiği | Düello kapalı, tek kişilik oyun çalışır |

## Güvenlik ve kötüye kullanım

- **Sınırlar:** mesaj en çok 1 KB. Bağlantı başına saniyede 10 mesaj; `resume` sonrası birikenler için 60'a kadar ani yük.
  Bir turda en çok 600 hamle. Toplam oda ve bağlantı sınırı ayardan gelir.
- **IP sınırı gevşek tutulur** (dakikada 60 kod denemesi). Mobil operatörler çok sayıda oyuncuyu tek IP'den
  çıkarır; sıkı sınır gerçek oyuncuyu engeller.
- **Kod tahmini:** karışan I, L, O, 0 ve 1 çıkınca 31 karakter kalır, 31^6 ≈ 887 milyon kod eder. 1000 oda beklerken tek IP'nin
  rastgele bir odaya denk gelmesi ortalama 10 gün sürer; oda ise 10 dakika yaşar.
- **Anahtarlar:** kod ve `token` `crypto/rand` ile üretilir. `token` 128 bittir.
- **Takma ad:** en çok 20 karakter, kontrol karakterleri temizlenir. Yalnızca davet edilen kişi görür.
- **Gerçek IP** Caddy'nin yazdığı `X-Forwarded-For`'dan okunur; Caddy dışarıdan gelen değeri varsayılan olarak yok sayar.
- **Log'a yazılmaz:** takma ad, `token`, oda kodu, IP. Caddy erişim log'u kapalıdır.
- **CI:** `govulncheck`, imaj taraması, Dependabot.

**Hâlâ mümkün olan hile:** oyunu bir programa oynatmak ve gelecek parçalara bakmak. Yalnızca arkadaşlar
oynadığı ve sıralama olmadığı için kabul edilir.

## Davet

1. Davet eden **Oda kur** der, ekranda 6 haneli kod çıkar. *Paylaş* ile gönderir ya da söyler.
2. Arkadaşı **Koda katıl** der ve kodu yazar. Son karakterle birlikte odaya girer; kod girmek kabul etmektir.
3. İki oyuncu da odadaysa 3-2-1 kendiliğinden başlar.

Kod büyük-küçük harfe duyarlı değildir. Yanlış, süresi dolmuş ve dolu oda için ayrı ayrı uyarı çıkar.

Bağlantı sonradan eklenir: `https://<alan>/d/ABC234` bağlantısı uygulama yoksa mağazaya,
varsa odaya götürür. Uygulamanın doğrudan açılması için `/.well-known/assetlinks.json` dosyasında Play'in
imza parmak izi gerekir. **Play anahtarı henüz yok**, bu yüzden kod yolu önce gelir ve hep çalışır.

## Docker ve yayın

```
blocknova-server/            ayrı repo
  README.md                  ne işe yarar, nasıl çalıştırılır, sözlük
  docs/                      mimari, kurallar, protokol, yayın
  cmd/duel-server/  cmd/duelbot/
  internal/rules/  room/  lobby/  ws/
  contracts/duel/v1/         BlockNova'daki dosyaların kopyası
  deploy/  compose.yaml  Caddyfile  deploy.sh  bootstrap.sh
  Dockerfile
  .github/workflows/  ci.yml  deploy.yml
```

**İmaj:** iki aşamalı. Go ile statik derlenir (`CGO_ENABLED=0`), kabuğu olmayan `distroless/static:nonroot`
üzerine konur. Taban imajlar digest ile sabitlenir. Sağlık denetimi için ikilinin kendisi `-healthcheck` ile çalışır.

**Compose:** iki servis, `caddy` ve `duel`.

- `duel` dışarıya port açmaz; `/metrics` ve `/healthz` Caddy'de yayınlanmaz.
- `read_only`, `cap_drop: ALL`, `no-new-privileges`, bellek sınırı, log döndürme.
- `stop_grace_period: 180s`. En uzun maç 3 + 120 + 10 = 133 saniye sürer.
- Caddy'de `stream_close_delay 5m`. Yoksa her ayar yenilemesi **bütün maçları koparır**.

**Düzgün kapanma** (`SIGTERM`), sıra önemlidir:

1. "Boşalıyor" bayrağı açılır: yeni oda ve tekrar maç reddedilir, bekleyen odalar bildirimle kapanır.
2. Süren maçlar beklenir. Bu sırada `resume` **çalışmaya devam eder**.
3. Son maç bitince `http.Server.Shutdown` çağrılır. En başta çağrılsaydı kapı kapanır ve kopan oyuncu dönemezdi.

**Yayın akışı**

```mermaid
flowchart LR
  T["Test<br>race, ortak dosyalar"] --> I[İmaj + tarama] --> G[GHCR]
  G --> S[Deneme ortamı<br>otomatik] --> D1[duelbot maçı]
  D1 --> O{Senin onayın} --> P[Canlı] --> D2[duelbot maçı]
  D2 -- başarısız --> E[Önceki digest'e dön]
```

- İmaj bir kez üretilir, deneme ortamında denenen **aynı digest** canlıya çıkar.
- Deneme ortamı aynı makinede ayrı bir kapsayıcıdır (`staging.<alan>`).
- GitHub makineye kısıtlı bir SSH anahtarıyla girer; anahtar yalnızca `deploy.sh <digest>` çalıştırabilir.
- **Repo herkese açık olursa** içinde hiçbir gizli bilgi bulunmaz. Yayın anahtarı yalnızca onaylı `production` ortamında durur, `pull_request_target` kullanılmaz.
- Yayın sırasında birkaç dakika yeni oda açılamaz. Az oyuncuyla kabul edilir; gece yapılır. Rahatsız ederse
  iki kapsayıcılı geçiş eklenir.

**Sunucu:** 2 vCPU ve 2-4 GB bellekli tek VPS yeter. Hetzner'in en ucuz modelleri (CX23 €5,99, CAX11 €6,49, KDV hariç)
25 Aralık 2026'da sitede "şu an yok" görünüyordu; satın alırken stok ve fiyata bak.
Ayrıca bir alan adı gerekir. Rakibin skorunun 50-100 ms geç gelmesi fark edilmez, bu yüzden Avrupa'daki makine uygundur.

**Neden Cloud Run gibi sunucusuz değil?** Odalar bellekte durur. İki oyuncu farklı kopyalara düşerse birbirini bulamaz;
bunu çözmek Redis gerektirir.

### Kapasite

Hesaptır, ölçüm değildir. Oyuncu 2 saniyede bir hamle yaparsa 1000 eşzamanlı maç = 2000 bağlantı ve saniyede
1000 hamle eder. Hamle başına iş, 64 hücrelik tahtada birkaç taramadır. Gerçek sınırı 4. aşamadaki yük testi gösterir.
Tek makine yetmezse oda koduna makine harfi eklenir ve Caddy koda göre yönlendirir; ortak bellek gerekmez.

## İzleme

| Ölçü | Alarm |
|---|---|
| `rule_mismatch_total`, `room_panic_total` | 1 bile olsa hemen |
| Dışarıdan `duelbot` maçı, 15 dakikada bir | Art arda 2 başarısız |
| `matches_total{outcome}`: sayılmayan maç oranı | 1 saatte %5'in üstü |
| Bellek, goroutine sayısı, açık oda | Oda azalırken goroutine azalmıyorsa |

Ölçüler Grafana Cloud'un ücretsiz katmanına, alarmlar e-postaya gider; katmanın sınırları 4. aşamada denetlenir.

Log'lar JSON'dur. Her satırda rastgele bir oda numarası bulunur; oyuncunun gördüğü hata ekranında da yazar.
Yedek gerekmez, çünkü saklanan veri yok. Makine kaybolursa `bootstrap.sh` aynısını kurar; bu canlıya çıkmadan **denenir**.

## Testler

| Tür | Neyi kanıtlar |
|---|---|
| Ortak dosyalar | Üç dil aynı puanı verir |
| Oda testleri, `testing/synctest` | Bütün süreler, sahte saatle ve beklemeden |
| `-race` + goroutine sızıntısı | Yarış ve sızıntı yok |
| Fuzz: mesaj çözücü ve kurallar | Bozuk veri paniğe yol açmaz |
| İki gerçek WebSocket ile uçtan uca | `DuelTests.swift`'teki her senaryonun karşılığı |
| Ağ bozma (gecikme, kopma, yarım bağlantı) | `resume` hamle kaybetmez, iki kez saymaz |
| Yük: 1000 maç; dayanıklılık: 24 saat | Bellek sabit kalır |
| İki gerçek Android telefon | Arka plan, arama, Wi-Fi ↔ hücresel |

## Gizlilik ve mağaza

- `privacy-policy.md` bugün "veri bize gönderilmez" diyor. Sunucu açılmadan **önce** değişmeli: takma ad, hamleler ve
  IP maç boyunca bellekte işlenir, saklanmaz. `main`'deki metin canlıdaki metindir.
- Play Veri güvenliği formu düelloyla birlikte yeniden doldurulur. Google'ın yalnızca bellekte işlenen veriyle ilgili
  ifadeleri birbiriyle uyuşmuyor; form açıkken güncel metne bakılmalı.
- Sunucu yurt dışında olursa KVKK açısından yurt dışına aktarım sorusu doğar. Bunu bir uzmana sor.
- 13 Kasım 2023'ten sonra açılmış kişisel Play hesabı, yayından önce 12 kişiyle 14 gün kapalı test ister.

## Yapım sırası

Her aşama bitmeden sonrakine geçilmez. **Karar (2026-12-25):** Android denemesi yayın hattından öne alındı; sunucu bilgisayarda çalışırken denenir.
1 ve 2 bitti, 5'in ağ katmanı ve ekranları yerelde çalışıyor.

1. **Ortak kurallar:** Swift'ten test dosyaları; Go `rules`; Kotlin'de eksik düello kuralları.
   *Biter:* üç dilde bütün dosyalar geçer.
2. **Oda ve protokol:** `room`, `lobby`, `ws`, `duelbot`.
   *Biter:* iki bot bilgisayarda maçı bitirir; arıza tablosundaki her satırın testi var.
3. **Yayın hattı:** Docker, CI, VPS, alan adı, deneme ortamı.
   *Biter:* bir yayın ve bir geri dönüş gerçekten yapıldı.
4. **Sağlamlık:** izleme, alarm, yük ve 24 saat testi, sıfırdan kurulum denemesi.
   *Biter:* alarmlar bilerek tetiklendi ve geldi.
5. **Android:** ağ katmanı, Arkadaşlar, düello ekranı, gizlilik metni.
   *Biter:* iki gerçek telefonla kontrol listesi tamam.
6. **Çapraz oyun:** iOS bu sunucuya da bağlanır, GameKit daveti kalır. Android bitince ayrı tasarlanır.

## Kaynaklar

- [Play Games çok oyunculu API'nin kapanışı](https://support.google.com/googleplay/android-developer/answer/9469745)
- [coder/websocket](https://pkg.go.dev/github.com/coder/websocket) · [testing/synctest](https://pkg.go.dev/testing/synctest)
- [Caddy reverse_proxy](https://caddyserver.com/docs/caddyfile/directives/reverse_proxy)
- [Hetzner uygun fiyatlı modeller](https://www.hetzner.com/cloud/cost-optimized)
- [App Links doğrulaması](https://developer.android.com/training/app-links/configure-assetlinks)
- [Play kapalı test şartı](https://support.google.com/googleplay/android-developer/answer/14151465) · [Veri güvenliği formu](https://support.google.com/googleplay/android-developer/answer/10787469)
