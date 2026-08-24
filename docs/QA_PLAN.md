# QA PLAN — Test Stratejisi, Kalite Kapıları ve Faz Kabul Kriterleri

> Kaynak: Project Bible v1.0, bölüm 15 + 16.

## 1. Tek giriş noktası

```bash
./tests/run_tests.sh                # tüm suite'ler
./tests/run_tests.sh traversal      # tek suite
godot --headless --path . --quit-after 2    # boot / parse smoke
```

Exit code: **`0 = PASS`, `1 = FAIL`.** CI ve Stop hook bu kodu kullanır.

| Suite | Dosya | Kapsam |
| --- | --- | --- |
| `boot` | `tests/smoke/test_boot.gd` | Autoload'lar yüklendi, boot sahnesi açılıyor, input map tam |
| `scene_integrity` | `tests/smoke/test_scene_integrity.gd` | Her `.tscn` / `.gd` / `.tres` parse + instantiate ediliyor |
| `room_graph` | `tests/smoke/test_room_graph.gd` | Softlock: reachability, gate sırası, panel-arkasında-kapı kuralı |
| `traversal` | `tests/smoke/test_traversal.gd` | 5 odanın tamamı: walk + climb + door + elevator, scripted input ile |
| `save` | `tests/save/test_save_manager.gd` | Round-trip, atomic write, versiyon, migration |
| `progression` | `tests/progression/test_progression.gd` | XP, level, unlock, story gate, ending eligibility |
| `puzzle` | `tests/puzzle/test_puzzle_service_gate.gd` | Validator PASS olmadan puzzle runtime'a ulaşamaz |

## 2. Zorunlu kalite kapıları

1. **Puzzle:** yeni/değişen tile, generator veya solver kuralı → `/verify-puzzle` çalışmadan merge yok.
   Validator olmadan hiçbir puzzle feature "done" değildir.
2. **Softlock:** `LevelDefinition` değişti → room graph reachability testi zorunlu.
3. **Save:** şema değişti → migration testi + round-trip testi zorunlu.
4. Her faz sonunda: headless boot smoke + tüm test suite.
5. **Bir test FAIL ise "tamamlandı" denmez.** Kök neden bulunur, düzeltilir, test yeniden çalışır.

## 3. Puzzle test corpus (Faz 2)

- Her difficulty için min **2.000 seeded puzzle / CI batch**; toplam **≥ 10.000**.
- Her puzzle: `solvable`, `starts_not_solved`, `starts_not_short`, `targets_reachable`,
  `minimum_actions within band`.
- Pairwise special tile: diode+relay, relay+capacitor, fuse+ground, load_limit+branch, sabotage+relay.
- Authored boss puzzle'lar golden fixture olarak ayrı saklanır.
- Serialization round-trip: save/load sonrası graph hash aynı.
- **Kabul: fail = 0.**

## 4. World softlock testleri

- Room graph'ta `start → exit` yolu, gate completion şartlarıyla **state-space üzerinde** doğrulanır.
- **Bir required panel, kendisinin açtığı kapının arkasında olamaz.**
- Character shortcut'ı hiçbir zaman tek zorunlu rota olamaz; tüm kampanya Asya ile tamamlanabilir.
- Save her checkpoint'te yüklenip objective/gate/panel state consistency kontrol edilir.
- Dialogue/cutscene skip, input state'ini kilitli bırakmamalı.

## 5. Definition of Done — her seviye

| Kategori | DoD |
| --- | --- |
| Traversal | Spawn → ana hedef → exit rotası tamam; collision snag ve softlock yok |
| Puzzle | Validator pass; hedef zorluk bandı; ipucu doğru; reset deterministik |
| Narrative | Giriş beat, ≥1 çevresel bilgi, level end beat; replay flag duplicate yok |
| Art | Bölge landmark, foreground/background ayrımı, blackout/restored state; placeholder yok |
| Audio | Room ambience, panel event, world reactivation, footstep surface |
| Save | Checkpoint yükleme state'i bire bir |
| Performance | Hedef çözünürlükte stabil frame budget; particle/light overdraw kontrol |
| Accessibility | Text scale, reduced flash, reduced camera shake, remap; renk tek bilgi kanalı değil |

## 6. Faz kabul kriterleri

| Faz | Çıktı | Kabul kriteri | Tahmin |
| --- | --- | --- | --- |
| **Faz 0** — Repo/doküman bootstrap | Godot proje, CLAUDE.md/docs/.claude, Git | Headless proje açılıyor; clean git; docs present | 0.5-1 gün |
| **Faz 1** — Player + Room Shell | CharacterBody2D, camera, room graph, door/lift, placeholder art | 5 odalı test level softlock olmadan geziliyor | 1-2 gün |
| **Faz 2** — Puzzle Core | CircuitDefinition, solver, validator, base tiles, panel UI | 10.000 seeded validation corpus **fail = 0** | 2-4 gün |
| **Faz 3** — World Reactivation | Panel → door/lift/light/machine state; save/load | Save sonrası restored state'ler doğru | 2-3 gün |
| **Faz 4** — Narrative Slice | Opening, MERKEZ, 3 log, Emre rescue, results | Lv 1-6 story flag'leri deterministik | 3-5 gün |
| **Faz 5** — Art/Animation Slice | Asya anim set, office+factory art, parallax, light | Placeholder rectangle görünümü yok | 1-2 hafta |
| **Faz 6** — Chapter 1 Vertical Slice | Lv 1-6, boss, XP, Emre, Teknik | 45-75 dk slice; crash/softlock = 0 | 1-2 hafta |
| **Faz 7** — Bölüm 2-4 | Yeni mekanik, karakter, ortam | Her bölüm ayrı regression suite | 4-7 hafta |
| **Faz 8** — Final + Sonlar | Lv 25-30, evidence gate, 3 son | Ending eligibility testleri; NG+ unlock | 2-3 hafta |
| **Faz 9** — Polish/QA | Audio, VFX, accessibility, performance | Target device checklist | 2-4 hafta |

> **TAHMİN UYARISI** — Süreler tek geliştirici + Claude Code planı için kaba aralıktır, taahhüt
> değildir. Art asset üretimi toplam süreyi en çok etkileyen değişkendir.

## 7. Faz 0 + Faz 1 kabul listesi (bu oturum)

| # | Kriter | Doğrulayan |
| --- | --- | --- |
| 1 | Godot projesi headless açılıyor | `godot --headless --quit-after 2` |
| 2 | Parser/script/resource error yok | `scene_integrity` suite |
| 3 | Player test level içinde hareket edebiliyor | `traversal` suite |
| 4 | Walk çalışıyor | `traversal` — R01 → R02 |
| 5 | Climb çalışıyor | `traversal` — R02 → R03 |
| 6 | Door interaction çalışıyor | `traversal` — R03 → R04 (kilitli → kaldıraç → açık) |
| 7 | Elevator interaction çalışıyor | `traversal` — R04 → R05 |
| 8 | Beş oda softlock olmadan gezilebiliyor | `room_graph` + `traversal` |
| 9 | Scene bağlantıları geçerli | `scene_integrity` |
| 10 | Gameplay final art asset'lerine bağımlı değil | `traversal` (VisualRoot kaldırılmış hâlde de PASS) |

Kriter 10 pasif iddia değildir: `test_traversal.gd` içindeki `art_independence` adımı çalışma
anında tüm `VisualRoot` node'larını **siler** ve traversal'ın hâlâ tamamlandığını kanıtlar.

## 8. Regression ritüeli

Her büyük değişiklik sonrası (`/regression-check`):

1. `git diff --check`
2. `godot --headless --path . --quit-after 2` (parse/boot)
3. `./tests/run_tests.sh`
4. FAIL varsa tur bitmez; hata özeti ile devam edilir.
