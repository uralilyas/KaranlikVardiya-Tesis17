# PUZZLE SPEC — Elektrik Panosu Bulmaca Sistemi

> Kaynak: Project Bible v1.0, bölüm 8 + 16.1. Bu belge Faz 2'nin sözleşmesidir.
> **Durum:** interface ve stub'lar Faz 1'de kuruldu (`scripts/puzzle/`); gerçek solver Faz 2'dedir.

## 1. Tasarım hedefi

Pano, oyunun **mesleki fantezisidir**: oyuncu bir bakım teknisyeni gibi kaynağı, yükü, yönü ve güvenlik
elemanlarını okur. Fakat gerçek elektrik mühendisliği simülasyonu **yapılmaz**; tüm kavramlar görsel
olarak anlaşılır ve birkaç saniyede öğrenilebilir oyun kurallarına indirgenir.

## 2. Parça ailesi

| Eleman | Etkileşim | Kural |
| --- | --- | --- |
| Kablo `I` / `L` / `T` / `X` | Rotasyon | Temel bağlantı geometrisi |
| **Anahtar** (Switch) | Aç/Kapat + rotasyon | Hat fiziksel olarak kapalı değilse enerji geçmez |
| **Diyot** | Yönlü iletim | Enerji yalnız ok yönünde akar |
| **Röle** | Kontrol hattı + güç hattı | Kontrol düğümü beslenmeden güç kontağı kapanmaz |
| **Sigorta** | Tek hata koruması | Ground/overload durumunda atar; oyuncu hatayı düzeltip resetler |
| **Kondansatör** | Şarj gecikmesi | Beslenince dolar; dolmadan downstream enerji vermez |
| **Yük düğümü** | Hedef | Kapı, chiller, server, motor, busbar gibi dünya sistemi |
| **Ground / kısa devre** | Tehlike | Enerji ulaşırsa sigorta/board state reaksiyonu |
| **Yük limiti** | İleri seviye | Belirli branch kapasitesini aşmak overload üretir |

### Tanıtım sırası (kampanya)

| Eleman | İlk seviye |
| --- | --- |
| Kablo rotasyonu, 1 kaynak → 2 hedef | 1 |
| Dallanma / geri dönüş | 2 |
| Ardışık pano bağımlılığı | 3 |
| Switch | 5 |
| Diyot | 7 |
| Kapı rotalama | 9 |
| İki kaynak / yük paylaşımı | 11 |
| Röle | 13 |
| Kondansatör | 14 |
| Sigorta | 19 |
| Yük limiti | 20 |
| Decoy hatlar | 21 |
| Tek yön akım + otomatik yeniden yönlendirme | 22 |
| Hareketli/sabotajlı modüller | 26 |

## 3. Çözülebilirlik garantisi — zorunlu kalite kapısı

> **EN KRİTİK TEKNİK ŞART** — Bir pano oyuncuya görünmeden önce otomatik validator tarafından
> doğrulanır. `generate → scramble → validate → score difficulty → expose` zinciri **tek API**
> üzerinden çalışır: `PuzzleService`.

1. **Generator** çözülmüş bir graph/tree veya authored graph tanımı üretir.
2. Her tile'ın **canonical solution** bilgisi saklanır (orientation / switch state / diode direction /
   relay dependency).
3. **Scrambler yalnızca state'i değiştirir**; topology'yi çözümü yok edecek şekilde bozmaz.
4. **CircuitSolver** oyuncunun mevcut state'ini **gerçek enerji propagasyonu** ile çözer.
5. **PuzzleValidator** şunları kontrol eder:
   - en az bir valid solution var,
   - başlangıç state'i otomatik win değil,
   - başlangıç state'i kısa devre değil,
   - hedefler ulaşılabilir.
6. **DifficultyScorer** minimum çözüm rotasyonu, branch sayısı, special tile kombinasyonu ve
   dependency depth üzerinden skor üretir.
7. **Validator fail ederse seed discard edilir ve yeni puzzle üretilir.** Runtime'da "belki çözülür"
   yaklaşımı kullanılmaz.

### Tek kapı kuralı

```gdscript
# Runtime'ın puzzle almasının TEK yolu:
var puzzle := PuzzleService.request_puzzle(request)   # PuzzleRequest -> CircuitPuzzleDefinition | null
```

`PuzzleService` içeride şunu yapar ve **hiçbir çağıran bunu bypass edemez**:

```
for attempt in range(max_attempts):
    definition = generator.generate(request, seed + attempt)
    result     = validator.validate(definition)
    if result.valid:
        definition.difficulty_score = scorer.score(definition, result)
        return definition
return null       # ve yüksek sesle hata logla; sahne puzzle'sız açılmaz
```

## 4. Test API'si

```gdscript
class_name PuzzleValidationResult
var valid: bool
var reason: String
var solution_count: int
var minimum_actions: int
var dependency_depth: int
var starts_in_short_circuit: bool

func validate(definition: CircuitPuzzleDefinition) -> PuzzleValidationResult:
    # 1. topology checks
    # 2. solve / search
    # 3. safety checks
    # 4. difficulty scoring
```

## 5. Boss pano tasarımı

Boss pano **büyük grid demek değildir**. Boss, oyuncunun öğrendiği sistemlerin birbirine bağlı üç veya
dört fazda kullanılmasıdır.

Örnek zincir: soğutma kontrol rölesini besle → kondansatör bankasını doldur → ana breaker'ı aç →
son busbar yükünü dengede tut.

**Her faz dünyadaki makineyi değiştirir** ve pano UI'sı bunun fiziksel karşılığını gösterir.

## 6. Test corpus gereksinimi (Faz 2 kabul kriteri)

- Her difficulty için minimum **2.000 seeded puzzle / CI batch**; toplam **en az 10.000**.
- Her puzzle için: `solvable`, `starts_not_solved`, `starts_not_short`, `targets_reachable`,
  `minimum_actions within band`.
- **Pairwise special tile testleri:** diode+relay, relay+capacitor, fuse+ground, load_limit+branch,
  sabotage+relay.
- Authored boss puzzle'lar seed testinden ayrı **golden fixture** olarak saklanır.
- **Serialization round-trip:** `CircuitPuzzleDefinition` save/load sonrası graph hash aynı.

Kabul kriteri: **fail = 0**. Tek bir invalid puzzle bile Faz 2'yi bloke eder.

## 7. Faz 1'de kurulan iskele

| Dosya | Rol | Faz 1 durumu |
| --- | --- | --- |
| `scripts/puzzle/circuit_tile.gd` | Tile tipi, orientation, state | Enum + veri modeli hazır |
| `scripts/puzzle/circuit_puzzle_definition.gd` | Grid, tiles, sources, targets, safety | Resource hazır, `graph_hash()` çalışıyor |
| `scripts/puzzle/puzzle_validation_result.gd` | Validator çıktısı | Tam |
| `scripts/puzzle/circuit_solver.gd` | Enerji propagasyonu | **Stub** — Faz 2 |
| `scripts/puzzle/puzzle_validator.gd` | Kalite kapısı | Topology + safety kontrolleri var; solve Faz 2 |
| `scripts/puzzle/puzzle_generator.gd` | Üretim + scramble | **Stub** — Faz 2 |
| `scripts/puzzle/difficulty_scorer.gd` | Zorluk skoru | **Stub** — Faz 2 |
| `scripts/puzzle/puzzle_service.gd` | **Tek kapı** | Tam: validator PASS olmadan asla puzzle döndürmez |

Faz 1'in kanıtladığı şey: *stub bile olsa* geçersiz bir puzzle runtime'a **ulaşamaz**
(`tests/puzzle/test_puzzle_service_gate.gd`).
