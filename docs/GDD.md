# GDD — Oyun Tasarım Belgesi

> Kaynak: Project Bible v1.0, bölüm 1, 3, 6. Bu dosya oyunun tasarım sözleşmesidir.

## 1. Ürün vizyonu

**Karanlık Vardiya: Tesis 17**, savaş yerine keşif, çevresel gözlem ve elektrik sistemlerini onarmaya
odaklanan sinematik bir 2D bulmaca-keşif oyunudur. Oyuncu, gece vardiyasında dev bir ofis-fabrika
kompleksinde mahsur kalan bakım teknisyeni **Asya Yalın**'ı yönetir.

Her bölümün ana hedefi yalnızca çıkışı bulmak değildir: karanlık binada doğru panoyu bulmak, elektrik
devresini çözmek ve onarım sonucunda **fiziksel dünyanın değiştiğini görmektir**.

Ürün kimliği üç bileşenden doğar:

1. Büyük ve baskın endüstriyel mimari içinde küçük, okunabilir bir karakter.
2. Doğrulanabilir (validator-garantili) pano bulmacaları.
3. Her onarımda gerçeğin başka bir parçasını açan kurumsal gerilim hikâyesi.

Oyun klasik platformer reflekslerine yaslanmaz. Hareket basit ve güvenilirdir; asıl zorluk **mekânsal
yön bulma** ve **sistem mantığını çözme** tarafındadır.

### Tek cümlelik pitch

Gece 02:17'de tamamen kapanan akıllı bir endüstriyel tesiste panoları bulup onar, katları yeniden
hayata döndür ve sana yardım ettiğini söyleyen sistemin aslında neden yeniden açılmak istediğini keşfet.

## 2. Hedef deneyim

- 10-15 dakikalık authored seviyeler; her seviyede keşif + en az bir ana pano + bir anlatı kırıntısı +
  fiziksel dünya değişimi.
- İlk kampanya hedefi **30 ana seviye, 5 bölüm, ~6-8 saat** ana hikâye.
- Karakterin ekranda küçük tutulduğu, mimarinin baskın olduğu 16:9 sinematik 2D kamera.
- Bulmacada hata öldürmez, **sonuç üretir**: sigorta atması, hat kesilmesi, reset gereksinimi, zaman kaybı.
- Tüm ana içerik tüm karakterlerle tamamlanabilir.
- Seviye atlama yeni karakter, araç ve zorluk modu açar; grind zorunlu değildir.

## 3. Beş tasarım sütunu

| # | Sütun | Anlamı |
| --- | --- | --- |
| 1 | **Dünya bulmacanın parçasıdır** | Çözüm pano ekranında üretilir, ödül dünyada gerçekleşir: asansör çalışır, fanlar döner, güvenlik kapısı açılır. |
| 2 | **Keşif aksiyondan önemlidir** | Hareket tatmin edici ama basittir. Oyuncu savaşmaz; koridor, şaft, ofis, makine hattı ve kilitli dönüş yollarını okuyarak rota kurar. |
| 3 | **Pano mantığı öğrenilebilir olmalıdır** | Her yeni devre elemanı önce güvenli bağlamda tanıtılır, sonra eski kurallarla birleştirilir. |
| 4 | **Hikâye tamir edilen sistemin içinde yaşar** | Loglar, oda durumları, ses kayıtları ve MERKEZ'in çelişkili yönlendirmeleri oynanışın içine gömülür. |
| 5 | **İlerleme yeni olasılık açar** | Seviye atlamak sayı artırmaz; yeni karakter, zorluk, diagnostik araç ve rota seçeneği açar. |

## 4. 60 saniyelik mikro döngü

1. Bir koridora gir: ışık, işaret, ses ve mimari landmark üzerinden bulunduğun alanı oku.
2. Bir kapı veya makinenin enerjisiz olduğunu fark et.
3. Yakındaki bakım hattını takip et (kablo tepsisi, amber servis ışığı, terminal kaydı).
4. Panoyu bul, güvenli etkileşim alanında **repair mode**'a geç.
5. Devreyi çöz: enerjiyi kaynaktan hedeflere ulaştır, kısa devre riskini yönet.
6. Kısa ama güçlü **world-reactivation sequence** izle.
7. Yeni rota açılır; hikâye bir kayıt, telsiz konuşması veya çevresel değişimle ilerler.

## 5. Seviye makro döngüsü

```
giriş/yönlendirme → ilk keşif kararı → ana pano (veya alt pano) → dünya değişimi
→ yeniden bağlanan rota → anlatı bulgusu → çıkış / boss hazırlığı → sonuç ekranı
```

İdeal süre: ilk oynayışta 10-15 dk, ustalaşmış tekrarda 4-8 dk.

## 6. XP ve ilerleme

Oyuncu seviyesi 1-30. Aynı seviyeyi tekrar oynayarak sınırsız XP farm edilemez; tekrarlar skor ve
kişisel rekor içindir. Karakterlerin **hikâye kurtarma noktası ayrıca zorunlu unlock koşuludur**.

| Kaynak | XP | Tekrar farm? | Not |
| --- | --- | --- | --- |
| Ana seviye ilk tamamlama | 150 | Hayır | Ana ilerleme |
| Ana pano | 100 | Hayır | Seviye sonuç ekranında dahil |
| Opsiyonel bakım panosu | 40 | İlk kez | Keşfi ödüllendirir |
| Lore / ses kaydı keşfi | 20 | Hayır | Bölüm başına max 2-3 |
| Kusursuz pano | 30 | Hayır | İpucusuz, kısa devresiz, par hamle içinde |
| Teknik yan hedef | 30-60 | İlk kez | Yedek hat aktif, tüm loglar, alternatif rota |

### Oyuncu seviyesine göre açılımlar

| Lv | Açılım |
| --- | --- |
| 1 | Asya + Vardiya zorluğu + temel tarayıcı |
| 3 | Haritada keşfedilmiş servis kapılarının tip simgesi |
| 5 | Teknik zorluk ön izleme |
| 6 | **Emre** (hikâye şartı) |
| 8 | Yalıtım spreyi — opsiyonel world hazard bypass |
| 10 | Usta zorluğuna hazırlık görevleri |
| 12 | **Leyla** + Usta zorluğu |
| 15 | Termal lens |
| 18 | **Baran** + Mühendis zorluğu |
| 21 | Gelişmiş diagnostik log filtreleri |
| 24 | **Selin** + Karartma zorluğu |
| 27 | Protocol Zero challenge ön izlemesi |
| 30 | Protokol-0, NG+, bölüm seçimi, final skor tabloları |

## 7. Zorluk modları

| Mod | Açılma | Değişiklik | Amaç |
| --- | --- | --- | --- |
| **Vardiya** | Başlangıç | 3 sinyal tarama; timer yok; kısa devre sigortayı atar ve resetlenebilir; minimap tam | Hikâye / ilk oynayış |
| **Teknik** | Lv 6 | 2 tarama; daha çok switch/diyot; par hamle; optional time target | Normal puzzle |
| **Usta** | Lv 12 | 1 tarama; ground fault, relay, capacitor; minimap yalnız keşfedilen odalar | Derin mantık |
| **Mühendis** | Lv 18 | Tarama yalnız sorun bölgesini belirtir; dinamik sabotaj ve çok aşamalı pano | Yüksek beceri |
| **Karartma** | Lv 24 | Karanlıkta kısıtlı harita, kafa lambası bataryası, daha az checkpoint | Keşif + sistem baskısı |
| **Protokol-0** | Kampanya bitişi | 0 doğrudan hint, hard boss layout, level içinde manuel save yok; puzzle fail = oda reset | Postgame |

> **ADALET KURALI** — Zorluk hiçbir zaman çözümsüz puzzle, okunmayan görsel tuzak veya rastgele ölüm
> anlamına gelmez. Yüksek zorluk = daha fazla sistem kombinasyonu, daha az teşhis yardımı, daha
> karmaşık rota planlama.

## 8. Karakterler ve yetenekler

| Karakter | Açılma | Rol | Yetenek | Kural |
| --- | --- | --- | --- | --- |
| Asya Yalın | Başlangıç | Bakım Teknisyeni | Sinyal Tarayıcı (başlangıçta 2 şarj) | Dengeli; tüm kampanya yalnız Asya ile bitirilebilir |
| Emre Kaya | Lv 6 + Bölüm 1 boss | Elektrik Mühendisi | Yük Analizi: puzzle başına 1 kez aşırı yüke gidecek dalı 3 sn vurgular | Teşhis, çözüm değil |
| Leyla Demir | Lv 12 + Bölüm 2 boss | Güvenlik Sistemleri Uzmanı | Güvenlik Bypass: level başına 1 opsiyonel güvenlik kapısı | Yalnız opsiyonel rota |
| Baran Akın | Lv 18 + Bölüm 3 boss | Otomasyon Teknisyeni | Otomasyon Dondurma: hareketli pano elemanlarını 5 sn durdurur | Puzzle başına 1 kez |
| Dr. Selin Arda | Lv 24 + Bölüm 4 boss | Sistem Güvenliği Mimarı | Teşhis Katmanı: gizli servis bağlantılarını gösterir | Çözümü vermez |

> **KURAL** — Karakter shortcut'ı hiçbir zaman tek zorunlu rota olamaz.

## 9. Ticari konumlandırma

Premium veya düşük fiyatlı premium + isteğe bağlı kozmetik. **Çekirdek bulmacaya ödeme ile avantaj
verilmez.** İlk başarı hedefi servis oyunu değil; güçlü tek oyunculu kampanya ve yüksek kaliteli
vertical slice.
