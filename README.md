# KARANLIK VARDİYA: TESİS 17

Godot 4.3 hedefli, sinematik 2D bulmaca-keşif oyunu.

> Gece 02:17'de tamamen kapanan akıllı bir endüstriyel tesiste panoları bulup onar, katları yeniden
> hayata döndür ve sana yardım ettiğini söyleyen sistemin aslında neden yeniden açılmak istediğini keşfet.

Oyuncu, ORION Industries'in Tesis 17 kampüsünde gece vardiyasında mahsur kalan bakım teknisyeni
**Asya Yalın**'ı yönetir. Savaş yoktur; keşif, rota planlama ve elektrik panosu bulmacaları vardır.

## Durum

| Faz | Kapsam | Durum |
| --- | --- | --- |
| Faz 0 | Repo + doküman + Godot bootstrap | ✅ Tamamlandı |
| Faz 1 | Player + Room Shell + 5 odalı traversal level | ✅ Tamamlandı |
| Faz 2 | Puzzle Core (generator / solver / validator) | 🚧 Interface + stub hazır |
| Faz 3+ | World reactivation, narrative, art, chapter slice | ⏳ Planlandı |

## Gereksinimler

- **Godot 4.3** (standart Linux/macOS/Windows build; headless test için aynı binary yeterli)
- Bash (test script'i için)

Cloud/CI ortamında kurulum:

```bash
./tools/install_godot.sh    # /opt/godot/godot + /usr/local/bin/godot
```

## Çalıştırma

```bash
# Editörde aç
godot --path .

# Oyunu doğrudan çalıştır
godot --path . scenes/boot/Boot.tscn

# Traversal test level'ını doğrudan aç
godot --path . scenes/world/LevelRunner.tscn
```

Kontroller: `A/D` veya `←/→` yürü · `W/S` veya `↑/↓` tırman · `Shift` hızlı yürü · `E` etkileşim
· `Esc` iptal · `M` harita.

## Test

```bash
./tests/run_tests.sh              # tüm suite'ler, exit code 0 = PASS
./tests/run_tests.sh traversal    # tek suite
```

Suite'ler: `boot`, `scene_integrity`, `room_graph`, `traversal`, `save`, `progression`, `puzzle`.

## Yapı

```
docs/      Project Bible'ın parçalanmış hâli (tasarım sözleşmesi)
.claude/   Claude Code rules / skills / agents / settings
assets/    Sanat, ses, font (placeholder dahil)
data/      .tres resource'lar (level, room, character, difficulty, world, puzzle)
scenes/    boot, player, world, rooms, interactables, puzzle, ui, vfx
scripts/   autoload, player, world, puzzle, progression, narrative, util
tests/     headless test runner + suite'ler
```

## Belgeler

- [`CLAUDE.md`](CLAUDE.md) — değişmez kurallar ve çalışma disiplini
- [`docs/GDD.md`](docs/GDD.md) — oyun tasarım belgesi
- [`docs/NARRATIVE_BIBLE.md`](docs/NARRATIVE_BIBLE.md) — hikâye kutsal kitabı
- [`docs/ART_BIBLE.md`](docs/ART_BIBLE.md) — sanat yönetimi
- [`docs/LEVEL_DESIGN.md`](docs/LEVEL_DESIGN.md) — oda grameri ve level mimarisi
- [`docs/PUZZLE_SPEC.md`](docs/PUZZLE_SPEC.md) — pano bulmaca sistemi ve çözülebilirlik garantisi
- [`docs/TECH_ARCHITECTURE.md`](docs/TECH_ARCHITECTURE.md) — Godot teknik mimarisi
- [`docs/CONTENT_MATRIX.md`](docs/CONTENT_MATRIX.md) — 30 seviyelik kampanya matrisi
- [`docs/QA_PLAN.md`](docs/QA_PLAN.md) — test stratejisi ve faz kabul kriterleri

Lisans/kaynak kaydı: [`assets/manifest.md`](assets/manifest.md).
