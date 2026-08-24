# ART BIBLE — Sanat Yönetimi

> Kaynak: Project Bible v1.0, bölüm 7.2-7.3, 10, 11, 12, 18.

## 1. Final art ilkeleri

- Fotogerçekçi olmaya çalışılmaz; **yüksek detaylı ama okunabilir 2D painterly/illustrative endüstriyel** stil.
- **Neon yalnız bilgi taşıyan öğelerde:** aktif enerji, güvenlik LED'i, panel diagnostik. Tüm sahne neonla doldurulmaz.
- Her odada **bir baskın landmark**: dev türbin, cam toplantı odası, rack duvarı, robot hücresi, elevator core.
- Karakter silüeti arka plandan **daima** ayrılmalı; gerekirse düşük yoğunluklu rim-light.
- **Collision geometry görselle bire bir olmak zorunda değildir.** Gameplay path sade, arka plan karmaşık olabilir.
- Foreground occlusion oyuncuyu en fazla 0.5-1.5 saniye örtebilir; puzzle/kapı yaklaşımında görünürlük korunur.

> **DEĞİŞMEZ KURAL** — Görselden collision türetilmez. Collision ve room graph ayrı authored data'dır
> (`data/rooms/*.tres`). Bu kural Faz 5'te gerçek asset'ler geldiğinde de geçerlidir; art değişimi
> regression suite'i bozmamalıdır.

## 2. Ekran kompozisyonu

1920×1080 referansında:

| Parametre | Hedef |
| --- | --- |
| Karakter yüksekliği | Ekranın **%8-11**'i (≈ 86-120 px) |
| Kamera lead | Hareket yönüne **%8-12** (tam merkez kilit yok) |
| Büyük oda zoom | Hafif açılır |
| Pano yaklaşımı | Authored framing ile odak panoya kayar |

## 3. Beş parallax katmanı

| # | Katman | Kamera oranı | İçerik |
| --- | --- | --- | --- |
| 1 | Far Background | 0.20-0.30 | Şehir silüeti, uzak fabrika hacmi, kuleler, dış ışık |
| 2 | Background Architecture | 0.45-0.60 | Erişilemeyen koridorlar, ofis camları, uzak makineler, kablo köprüleri |
| 3 | **Gameplay Layer** | **1.00** | Collision, oyuncu, panolar, kapılar, asansörler, etkileşim objeleri |
| 4 | Foreground Architecture | 1.08-1.18 | Borular, kolonlar, kablo demetleri, korkuluk parçaları |
| 5 | Atmosphere / VFX | — | Sis, toz, buhar, ışık huzmesi, kıvılcım — okunabilirliği örtemez |

## 4. Bölge sanat kimliği

| Bölge | Palet | Prop dili | Level tasarım etkisi |
| --- | --- | --- | --- |
| Ofis / Yönetim | Soğuk beyaz + kirli yeşil | Cam bölme, open office, printer, toplantı odası, vending, pano duvarı | Daha yatay; tutorial |
| Üretim | Petrol + amber | Conveyor, robot kol, forklift, güvenlik kafesi, crane rayı | Büyük boşluklar ve loop |
| Server / Soğutma | Cyan + emergency red | Rack, raised floor, HVAC, cable tray, UPS | Dar koridor, dikey servis |
| Ar-Ge / Lab | Kirli beyaz + turkuaz | Cam test hücresi, diagnostics, clean bench, prototype rig | Gizli bölmeler |
| Ana Enerji | Koyu grafit + yüksek amber | HV busbar, transformer, turbine, huge cable trunks | Monumental final hacmi |

## 5. Işık state'leri

Işık state'i **oyun state'idir**, dekor değil. `WorldState` sistem durumunu yayınlar, görsel katman dinler.

| State | Dünya | Pano / prop | Ses |
| --- | --- | --- | --- |
| `BLACKOUT` | Ambient minimum; emergency amber/red; kafa lambası önemli | Offline LED, küçük flicker | Düşük HVAC / metal ambience |
| `PARTIAL` | Odanın %30-50 practical light'ı | Monitor ve güvenlik LED'leri açılır | Fan / relay katmanı eklenir |
| `RESTORED` | Normal çalışma ışığı + kontrollü cyan teknik kaynak | Makine animasyonu tam | Müzik stem + makine ambience |
| `FAULT` | Kısa beyaz-magenta flash; local smoke | Arc, fuse trip, alarm LED | Breaker pop + bass transient |

## 6. Karakter animasyon seti (minimum)

- **Idle A/B:** normal nefes + düşük ihtimalli çevreye bakış
- **Walk:** 8-12 kare; ayak teması event track ile step SFX tetikler
- **Fast Walk:** 8-12 kare; panik koşusu değil, hızlı saha yürüyüşü
- **Climb:** min 8 kare loop (rung ile eşleşmeli)
- **Crawl / service shaft:** min 8 kare
- **Repair Panel:** enter pose + loop + exit pose
- **Terminal:** el/ekran etkileşimi
- **Elevator stance:** mikro denge animasyonu
- **Dialogue reactions:** head turn / hand gesture (additive pose)
- **Shock / short circuit:** kısa non-lethal stun

## 7. Ses tasarımı

### Adaptive soundtrack

Müzik sürekli yüksek yoğunlukta çalmaz. Her bölge 3-4 stem: `ambient drone`, `pulse`, `tonal texture`,
`tension`. Oda karanlıkken yalnız ambient; ilk pano sonrası tonal layer; tüm sistemler aktifken ritmik
pulse. Kısa devrede müzik 150-250 ms duck olur, ardından fault layer eklenir.

### Event sesleri

| Event | Ses tasarımı | Varyasyon |
| --- | --- | --- |
| Tile rotate | Mekanik click + küçük relay tick | 4-6 sample, pitch ±3% |
| Enerji bağlantısı | Kısa tonal zap | Distance/depth'e göre pitch yükselir |
| Hedef sistem aktif | Motor relay + tonal confirmation | Kapı/chiller/server/motor ayrı kimlik |
| Short circuit | Arc crack + breaker pop + low thump | Şiddet branch riskine göre |
| Kapı / asansör | Servo + metal mekanik | Bölgeye göre materyal farkı |
| Footstep | Metal, kauçuk, beton, raised floor | Surface tag üzerinden |

### Haptic

Mobil/iOS hedefinde ayrı sistem: tile oturma hafif, relay çift pulse, hedef aktivasyonu yumuşak orta,
kısa devre sert tek/çift, boss phase tamamlanması uzun ama seyrek.

> Haptic hiçbir zaman oyuncunun hatasını açıklayan **tek kanal** olmamalıdır.

## 8. UI/UX

### HUD

- **Sol üst:** karakter portresi; sağlık/enerji **yalnız mekanik gerçekten gerektiriyorsa**. Gereksiz RPG barı eklenmez.
- **Sol:** aktif ana görev + tek satır teknik alt hedef.
- **Sağ üst:** keşfedilmiş odalardan oluşan minimap; bilinmeyen alan siyah/boş.
- **Alt:** araç slotları yalnız açılmış gadget varsa.
- **Etkileşim prompt'u:** objeye yakınken kısa — `E — Pano Onar`, `E — Terminal`, `E — Asansör`.

### Pano UI

Pano ekranı dünyadan kopmuş bir mobil puzzle gibi görünmemelidir. Arka planda odanın hafif blur'lu
hâli kalır; Asya panonun yanında repair animasyonunda görünür veya UI paneli ekranın %65-75'ini
kaplar. Energy propagation **gerçek graph state'inden** çizilir. `TEST ET` yalnız ileri zorlukta;
temel modda bağlantı canlı hesaplanır.

### Anlatı ekranı

Terminal logları tam ekran belge sayfası olmamalı. 3-6 satırlık kritik metin overlay olarak verilir;
uzun kayıt Arşiv menüsüne eklenir. Ses kayıtları oyuncu yürürken çalabilir. Kritik replik sırasında
input tamamen kilitlenmez; yalnız kapı geçişi gibi riskli etkileşimler sınırlanır.

## 9. Placeholder politikası (Faz 1-4)

Faz 1'de tüm görseller `scripts/util/placeholder_visual.gd` üzerinden runtime'da çizilen
primitive'lerdir. Renk kodları **bilgi taşır**, dekor değildir:

| Renk | Anlam |
| --- | --- |
| Koyu grafit | Solid / collision |
| Amber `#f0a53c` | Etkileşilebilir servis öğesi (pano, kaldıraç) |
| Cyan `#3cc8f0` | Dikey bağlantı (merdiven, asansör) |
| Yeşil `#5ad07a` | Açık / restored geçiş |
| Kırmızı `#d0503c` | Kilitli / offline |

Faz 5'te bu katman gerçek asset'lerle değiştirilir; **hiçbir collision/gameplay verisi değişmez.**
