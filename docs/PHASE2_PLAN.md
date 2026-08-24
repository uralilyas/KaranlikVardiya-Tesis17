# FAZ 2 — PUZZLE CORE: dosya bazlı implement planı

> Bu plan `.claude/skills/implement-slice/SKILL.md` Adım 2 formatındadır. Faz 2'ye başlayan
> oturum önce bunu okur, sonra uygular. Sözleşme: `docs/PUZZLE_SPEC.md`.

## Kapsam

Devre bulmacasını **oynanabilir** hâle getirmek: generator gerçek panolar üretir, solver
tüm temel eleman ailesini çözer, validator her panoyu oyuncuya gösterilmeden önce doğrular,
pano UI'sı dünya durumuna bağlanır.

**Bu dilim NE DEĞİL:** boss panoları (Faz 6), sabotaj/hareketli modüller (Faz 7),
karakter yetenekleri için teşhis katmanı (Faz 4+), pano sanat yönü (Faz 5).

## Faz 1'de kurulmuş olan (yeniden yazma)

| Dosya | Durum |
| --- | --- |
| `scripts/puzzle/circuit_tile.gd` | ✅ Tile modeli, rotasyon, diyot yönü, `state_signature()` |
| `scripts/puzzle/circuit_puzzle_definition.gd` | ✅ Grid, `topology_hash()`, `graph_hash()`, canonical çözüm |
| `scripts/puzzle/circuit_solver.gd` | ✅ wire/source/target/switch/diode/ground için gerçek propagasyon |
| `scripts/puzzle/puzzle_validation_result.gd` | ✅ Tam |
| `scripts/puzzle/puzzle_validator.gd` | ✅ Topoloji + güvenlik + sınırlı BFS |
| `scripts/puzzle/difficulty_scorer.gd` | ✅ Ağırlıklı formül + zorluk bandları (kalibre edilecek) |
| `scripts/puzzle/puzzle_service.gd` | ✅ **Tek kapı** — değiştirilmez, yalnız genişletilir |
| `tests/puzzle/test_puzzle_service_gate.gd` | ✅ Kapı + solver + validator + round-trip |

## Yeni dosyalar

| Dosya | Sorumluluk | Durum |
| --- | --- | --- |
| `scripts/puzzle/circuit_simulation.gd` | Çok adımlı propagasyon: röle kontrol fixpoint'i, kondansatör şarjı, sigorta nedenselliği, kararlılık | ✅ Adım 1 |
| `tests/puzzle/test_circuit_rules.gd` | Eleman kuralları ve pairwise kombinasyonlar | ✅ Adım 1 |
| `scripts/puzzle/puzzle_topology_builder.gd` | Çözülmüş graph/tree üretimi (generator'ın 1. adımı) | Adım 3 |
| `tests/puzzle/test_puzzle_corpus.gd` | Seeded corpus (≥10.000, fail = 0) | Adım 4 |
| `scenes/puzzle/PanelScreen.tscn` + `scripts/puzzle/panel_screen.gd` | Pano UI'sı | Adım 6 |
| `scripts/puzzle/panel_session.gd` | Oyuncu etkileşimi, hamle sayacı, reset, kusursuz onarım | Adım 6 |
| `data/puzzles/golden/*.tres` | Authored golden fixture'lar | Faz 6 |

### Plandan sapma — üç ayrı kural dosyası yerine tek simülasyon

Plan başlangıçta `tiles/relay_rule.gd`, `capacitor_rule.gd`, `fuse_rule.gd` öngörüyordu.
Uygulamada vazgeçildi: eleman semantiği (hangi yöne bağlanır, hangi yönden besler) zaten
`CircuitTile`'ın sorumluluğu ve yayılım mantığı elemanlar arasında iç içe — röle kontrolü
yayılım turunu, kondansatör tick'i, sigorta ise yeniden yayılımı etkiliyor. Üç dosyaya
bölmek gerçek bir sınır üretmez, yalnızca dolaylama eklerdi.

## Değişecek dosyalar

| Dosya | Değişiklik | Kırılan API |
| --- | --- | --- |
| `circuit_solver.gd` | ✅ `SUPPORTED_TYPES`'a RELAY/FUSE/CAPACITOR; ince cepheye dönüştü | `solve()` imzası korundu; `CircuitSolveState` alan kazandı |
| `puzzle_generator.gd` | Stub → gerçek üretim; `is_implemented = true` | Yok (sözleşme aynı) |
| `puzzle_validator.gd` | ✅ `unstable_simulation` + `starts_with_blown_fuse`; `dependency_depth` artık gerçek kademe sayısı | Yok |
| `difficulty_scorer.gd` | Ağırlıklar corpus verisiyle kalibre edilir | Yok |
| `repair_panel.gd` | Varsayılan mod `CIRCUIT_PUZZLE`; onarım puzzle çözülünce tamamlanır | `DIRECT_REPAIR` yalnız test/tutorial için kalır |
| `repair_panel_state.gd` | Sabit süre → pano oturumu bitene kadar | Yok |

## Uygulama sırası (her adımdan sonra test)

1. ✅ **Simülasyon çekirdeği** — `circuit_simulation.gd`, röle/kondansatör/sigorta kuralları.
   Kapı: `test_circuit_rules.gd` 38 kontrol PASS; pairwise `diode+relay`, `relay+capacitor`,
   `fuse+ground` kapsandı. `load_limit+branch` ve `sabotage+relay` tile'ları henüz yok.
2. ✅ **Validator genişletme** — `unstable_simulation` ve `starts_with_blown_fuse` red sebepleri;
   `dependency_depth` artık gerçek kademe sayısı (simülasyon adımı).
   Kapı: `test_puzzle_service_gate.gd` 55 kontrol PASS.
3. **Topology builder** — çözülmüş graph üretimi (kaynak → hedefler ağacı + dallanma).
   Kapı: üretilen her topoloji için canonical çözüm gerçekten çözüyor.
4. **Generator + scramble** — state scramble; **topology'ye dokunmaz**.
   Kapı: `--corpus=2000` fail = 0.
5. **Zorluk kalibrasyonu** — corpus skorlarının bandlara oturması.
   Kapı: her difficulty için `minimum_actions` bandı içinde.
6. **Pano UI + oturum** — energy propagation gerçek graph state'inden çizilir.
   Kapı: `traversal` suite'i `CIRCUIT_PUZZLE` modunda da PASS.
7. **Tam corpus** — `--corpus=10000`, tüm difficulty'ler.
   Kapı: **fail = 0.** Faz 2 kabul kriteri budur.

## Adım 1-2'de öğrenilenler

- **Model monoton çıktı.** Enerjilenme yayılım içinde, şarj tick'ler arasında, sigorta atması
  ise tek yönlü artıyor. Dolayısıyla salınım üretilemiyor; `unstable` yalnız **bütçe aşımıyla**
  tetikleniyor (zincirli kondansatörle test edildi). Negatif geri besleme yapan bir eleman
  (normalde kapalı röle) eklenirse bu değişir — o zaman salınım testi şart olur.
- **Sigorta yönsüz kalabildi.** "Hangi dal korunuyor?" sorusu yön alanı eklemeden, nedensel
  testle çözüldü: sigortayı aç, ground hâlâ enerjili mi? Değilse arıza akımını o taşıyordu.
  Seri sigortalarda deterministik tarama sırasında ilk bulunan atar.
- **`dependency_depth` birimi değişti**: mesafe değil, kademe. `DifficultyScorer` ağırlıkları
  buna göre yeniden kalibre edilmeli (Adım 5).
- **Savunma yolları da test edilmeli.** Validator, enum dışı tile tipinde `TileType.keys()[999]`
  ile çöküyordu — tam da bilinmeyen tile'ı reddetmesi gereken yerde. Çökme, çalışan suite'i
  sessizce kesip yine "PASS" gösteriyordu; `TestCase.finish()` sentineli bu sınıfı kapattı.

## Riskler ve azaltmalar

| Risk | Azaltma |
| --- | --- |
| Röle/kondansatör iterasyonu sonsuz döngüye girer | Simülasyona sabit iterasyon bütçesi; bütçe dolarsa **invalid** (tahmin yok) |
| BFS arama uzayı patlar (büyük grid) | `search_budget` zaten var; dolduğunda `minimum_actions_exact = false` — validator yine de canonical çözümle çözülebilirliği garanti eder |
| Generator çözülebilir ama sıkıcı panolar üretir | `DifficultyScorer` bandı + `minimum_actions` alt sınırı; band dışı seed discard |
| Scrambler topology'yi bozar | Scramble yalnız `orientation` / `switch_closed` yazar; `topology_hash()` scramble öncesi/sonrası **eşit** olmalı — teste bağlanır |
| Pano UI dünyadan koparsa (sütun 1 ihlali) | Her hedef bir `WorldSystemDefinition`'a bağlı; hedefsiz pano validator'dan geçmez |

## Kabul kriteri (docs/QA_PLAN.md §3)

- Her difficulty için ≥2.000 seeded puzzle, toplam ≥10.000, **fail = 0**
- Kontroller: `solvable`, `starts_not_solved`, `starts_not_short`, `targets_reachable`,
  `minimum_actions within band`
- Pairwise: diode+relay, relay+capacitor, fuse+ground, load_limit+branch, sabotage+relay
- Golden fixture'lar ayrı doğrulanır
- Round-trip: save/load sonrası `graph_hash()` aynı
