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

| Dosya | Sorumluluk |
| --- | --- |
| `scripts/puzzle/tiles/relay_rule.gd` | Röle: kontrol düğümü beslenmeden güç kontağı kapanmaz |
| `scripts/puzzle/tiles/capacitor_rule.gd` | Kondansatör: şarj gecikmesi; dolmadan downstream vermez |
| `scripts/puzzle/tiles/fuse_rule.gd` | Sigorta: ground/overload'da atar, resetlenebilir |
| `scripts/puzzle/circuit_simulation.gd` | Çok adımlı propagasyon (röle/kondansatör iterasyonu) |
| `scripts/puzzle/puzzle_topology_builder.gd` | Çözülmüş graph/tree üretimi (generator'ın 1. adımı) |
| `scenes/puzzle/PanelScreen.tscn` + `scripts/puzzle/panel_screen.gd` | Pano UI'sı |
| `scripts/puzzle/panel_session.gd` | Oyuncu etkileşimi, hamle sayacı, reset, kusursuz onarım takibi |
| `tests/puzzle/test_circuit_rules.gd` | Eleman kuralları ve pairwise kombinasyonlar |
| `tests/puzzle/test_puzzle_corpus.gd` | Seeded corpus (≥10.000, fail = 0) |
| `data/puzzles/golden/*.tres` | Authored golden fixture'lar |

## Değişecek dosyalar

| Dosya | Değişiklik | Kırılan API |
| --- | --- | --- |
| `circuit_solver.gd` | `SUPPORTED_TYPES`'a RELAY/FUSE/CAPACITOR; tek geçiş → iterasyonlu simülasyon | `solve()` imzası korunur; `CircuitSolveState` alan kazanır |
| `puzzle_generator.gd` | Stub → gerçek üretim; `is_implemented = true` | Yok (sözleşme aynı) |
| `puzzle_validator.gd` | `dependency_depth` gerçek röle/kondansatör zincirinden hesaplanır | Yok |
| `difficulty_scorer.gd` | Ağırlıklar corpus verisiyle kalibre edilir | Yok |
| `repair_panel.gd` | Varsayılan mod `CIRCUIT_PUZZLE`; onarım puzzle çözülünce tamamlanır | `DIRECT_REPAIR` yalnız test/tutorial için kalır |
| `repair_panel_state.gd` | Sabit süre → pano oturumu bitene kadar | Yok |

## Uygulama sırası (her adımdan sonra test)

1. **Simülasyon çekirdeği** — `circuit_simulation.gd`, röle/kondansatör/sigorta kuralları.
   Kapı: `test_circuit_rules.gd` pairwise testleri PASS.
2. **Validator genişletme** — yeni elemanlarla `starts_in_short_circuit` ve çözülebilirlik.
   Kapı: mevcut `test_puzzle_service_gate.gd` hâlâ PASS + yeni negatif fixture'lar.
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
