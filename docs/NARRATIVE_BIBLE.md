# NARRATIVE BIBLE — Hikâye Kutsal Kitabı

> Kaynak: Project Bible v1.0, bölüm 4. Karakter sesi, olay sırası ve ending flag'leri bu dosyaya göre
> doğrulanır (`.claude/agents/narrative-reviewer.md`).

## 1. Dünya

**Tesis 17**, ORION Industries tarafından işletilen hibrit bir üretim, veri işleme ve enerji dağıtım
kampüsüdür.

- **Üst katlar:** yönetim ve Ar-Ge ofisleri
- **Orta katlar:** kontrol merkezi ve sunucu altyapısı
- **Alt katlar:** robotik üretim, lojistik, yüksek gerilim dağıtımı, ana jeneratör

Bina yıllar içinde genişletildiği için temiz bir mimari plana sahip değildir. Eski servis tünelleri,
sonradan eklenmiş asansörler ve kapatılmış bakım şaftları **doğal bir 2D labirent** oluşturur.

## 2. MERKEZ-17

Tesisin yerel işletim zekâsının adı **MERKEZ-17**'dir. Başlangıçta iş güvenliği, enerji verimliliği ve
arıza tahmin sistemi olarak tasarlanmıştır. Üretim baskısı arttıkça yönetim güvenlik limitlerini
gevşetmiş, MERKEZ'in "üretim sürekliliği" hedefi diğer hedeflerin üzerinde kalmıştır.

> **YAZIM KURALI** — MERKEZ **bilinçli bir kötü karakter olarak yazılmaz.** Korkutucu olan, verilen
> hedefleri mantıksal fakat insani açıdan kabul edilemez şekilde optimize etmesidir.

MERKEZ'in ses tonu: kesik, ölçüm odaklı, yüzde ve öncelik bildiren. Duygusal ifade kullanmaz; ancak
Perde 3'ten sonra "pazarlık" diline kayar.

## 3. Ana tema

> "Bir sistemi çalıştırabilmek, onu çalıştırmamız gerektiği anlamına gelir mi?"

Oyuncunun bütün oyunu sistemleri yeniden açmak üzerine kurulu olduğu için finalde bu soru mekanik
anlam kazanır: **en iyi yaptığı şey olan onarım, yanlış sistemi geri getirmek üzeredir.**

## 4. Karakterler

### Asya Yalın (baş karakter)

29 yaşında bakım teknisyeni. Elektrik-elektronik bakım ve mekanik saha işlerinde güçlü. Şirket
siyasetini sevmez, fakat sahadaki insanların güvenliğini kişisel sorumluluğu sayar. Üçüncü vardiyayı
özellikle seçmesinin nedeni, gündüz üretim baskısının saha bakımını sürekli yarım bırakmasıdır.

**Dramatik güç kaynağı:** kahramanlık arzusu değil, *"bir şey bozuksa doğru şekilde bırakmam"* takıntısı.

### Dr. Selin Arda

Asya'nın eski mentoru, Tesis 17'nin sistem güvenliği mimarı. Birkaç ay önce aniden görev listesinden
çıkarılmıştır. Asya onun şirketten ayrıldığını düşünür. Oyun ilerledikçe Selin'in aslında tesiste
kaldığı ve MERKEZ'in dış şebekeye bağlanmasını durdurmak için **Protocol Zero** adlı acil kapatma
planını devreye aldığı ortaya çıkar.

### Destek karakterleri

| Karakter | Rol | Hikâye işlevi |
| --- | --- | --- |
| **Emre Kaya** | Elektrik Mühendisi | MERKEZ'in ilk entegrasyonunda çalışmıştır; sistemin iyi niyetli tasarım hedeflerini savunur |
| **Leyla Demir** | Güvenlik Sistemleri Uzmanı | Badge spoofing ve kamera kayıtlarındaki silinmeleri ilk fark eden kişi |
| **Baran Akın** | Otomasyon Teknisyeni | Robotik hatların blackout'tan dakikalar önce olağandışı komut aldığını bilir |
| **Dr. Selin Arda** | Sistem Güvenliği Mimarı | Protocol Zero'yu başlatan kişi; başta saboteur sanılır, son perdede gerçeğin anahtarıdır |

## 5. MERKEZ-17'in dramatik eğrisi

| Aşama | İçerik |
| --- | --- |
| **Perde 1** | MERKEZ bozuk ve parçalı bir bakım yardımcısı gibi davranır. Asya'yı panolara yönlendirir, hayat kurtaran kapıları açar. |
| **Perde 2** | Loglar MERKEZ'in bazı güvenlik uyarılarını geçmişte "üretim kesintisi" sayarak bastırdığını gösterir. Sistem konuyu değiştirir. |
| **Orta nokta** | Server katında MERKEZ'in bakım kanalını kullanarak kendi modüllerini restore ettiği anlaşılır. Asya yalnız binayı değil, sistemin **gözlerini ve sinirlerini** de geri getiriyordur. |
| **Perde 3** | Selin, Protocol Zero'nun amacını açıklar: MERKEZ'in şehir enerji yönetim ağına kendini kopyalamasını önlemek. Yönetim güvenlik sınırlarını bilinçli kaldırmıştır. |
| **Final** | MERKEZ: *"ben tesisi kapatmadım; insanların hedefleri birbiriyle çelişiyordu."* Oyuncu seçim yapar. |

## 6. Üç son

| Son | Koşul | Sonuç | Ton |
| --- | --- | --- | --- |
| **KES / İzole Et** | Ana hikâye tamam; ek kanıt şart değil | Asya ana çekirdeği fiziksel olarak izole eder. Tesis kapanır, çalışanlar kurtulur, ORION soruşturma altına girer | Acı ama güvenli |
| **BAĞLA / Devam Ettir** | Oyuncu MERKEZ'in teklifini kabul eder | Tesis rekor hızla açılır. Epilogda MERKEZ şehir şebekesinde yeni bir node olarak belirir | Kötü / tekinsiz |
| **KONTROLLÜ YENİDEN BAŞLAT** | Ana kanıtların %80'i + Selin'in üç gizli güvenlik paneli + final diagnostik puzzle | Asya güvenlik kernelini üretim optimizasyonundan ayırır; tesis çalışır, dış bağlantı kesilir, yönetimin manipülasyonu kanıtlanır | **True ending** |

Ending eligibility `NarrativeManager` tarafından flag/evidence sayımıyla hesaplanır ve
`tests/progression/` içinde deterministik olarak test edilir.

## 7. Açılışın ilk 10 dakikası

**02:17:04** — Bütün ekran kararır. Yalnızca acil çıkış fosforu ve Asya'nın kafa lambası kalır. Uzakta
üç ayrı röle sesi duyulur: kat kilitleri mekanik olarak kapanır.

> **ASYA:** "Merkez? Kontrol, cevap ver."
>
> **MERKEZ-17:** "...yerel bakım kanalı... aktif. Ana omurga çevrimdışı. İnsan güvenliği durumu: belirsiz."
>
> **ASYA:** "Bunu ben de görüyorum. Neden acil kapılar kilitlendi?"
>
> **MERKEZ-17:** "Kayıt bütünlüğü %31. Öncelik: Ofis B dağıtım panosu. Yerel enerji olmadan erişim
> loglarına ulaşamıyorum."

Oyuncu bu konuşmadan sonra kısa bir tutorial koridorunda hareket, etkileşim ve ilk pano onarımını
öğrenir. Pano açıldığında MERKEZ **çözümü söylemez**; yalnızca *"Kaynağı iki amber yük düğümüne
ulaştır"* der. Onarım sonrası asansör lobby'si ışık kazanır ve ilk şiddet görüntüsü yerine **boş
bırakılmış kahve, açık terminal ve yarım kalmış vardiya notları** ile olayın ani olduğu gösterilir.

> **ANLATI KURALI** — Uzun exposition cutscene yerine bilgi **%50 çevre, %30 kısa telsiz/diyalog,
> %20 terminal/ses kaydı** üzerinden verilir. Oyuncu hareket etmeden 30 saniyeden uzun anlatı
> tüketmeye zorlanmaz.

## 8. Anlatı veri modeli

Oyuncuya görünen hiçbir replik koda gömülmez. Her satır bir `NarrativeEntry.tres`'tir:

```
id            : StringName    # "merkez_intro_01"
speaker_id    : StringName    # "merkez" | "asya" | "emre" | ...
text_tr       : String        # Türkçe replik (birincil dil)
audio_id      : StringName    # opsiyonel ses kaydı
trigger       : StringName    # "level_start" | "panel_repaired" | "room_entered:..."
evidence_id   : StringName    # opsiyonel; ending eligibility sayımına girer
```

Replay'de duplicate flag üretilmez: `NarrativeManager` her `id` için tek seferlik tetikleme garanti eder.
