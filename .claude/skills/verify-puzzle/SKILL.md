---
name: verify-puzzle
description: Pano bulmaca sistemini toplu validator testinden geçir. Yeni/değişen tile, generator, scrambler veya solver kuralından sonra ZORUNLU — bu skill çalışmadan puzzle değişikliği merge edilmez.
---

# /verify-puzzle — Çözülebilirlik kalite kapısı

> `.claude/rules/puzzle-safety.md` bu skill'in sözleşmesidir. Çözümsüz puzzle **kritik bug**'dır.

## Ne zaman zorunlu

- Yeni tile tipi veya tile kuralı
- Generator / scrambler değişikliği
- Solver (enerji propagasyonu) değişikliği
- Validator veya difficulty scorer değişikliği
- Yeni authored boss pano
- `CircuitPuzzleDefinition` şema değişikliği

## Akış

### 1. Tek kapı ihlali var mı?

```bash
grep -rn "PuzzleGenerator\|CircuitPuzzleDefinition.new()" scripts/ scenes/ \
  --include=*.gd | grep -v "scripts/puzzle/"
```

`scripts/puzzle/` dışında sonuç varsa **dur**: biri `PuzzleService` kapısını atlıyor. Önce onu düzelt.

### 2. Seeded corpus

```bash
./tests/run_tests.sh puzzle
```

Faz 2 ve sonrası için tam corpus:

```bash
godot --headless --path . --fixed-fps 60 -s tests/test_runner.gd -- \
  --suite=puzzle --corpus=10000
```

Her puzzle için kontrol edilenler:

| Kontrol | Anlamı |
| --- | --- |
| `solvable` | En az bir valid solution var |
| `starts_not_solved` | Başlangıç otomatik win değil |
| `starts_not_short` | Başlangıçta kısa devre yok |
| `targets_reachable` | Tüm hedefler topolojik olarak ulaşılabilir |
| `minimum_actions within band` | Zorluk bandı doğru |

### 3. Pairwise special tile

diode+relay · relay+capacitor · fuse+ground · load_limit+branch · sabotage+relay

### 4. Golden fixtures

Authored boss pano'lar seed testinden **ayrı** doğrulanır (`data/puzzles/golden/`).

### 5. Round-trip

`CircuitPuzzleDefinition` save/load sonrası `graph_hash()` **aynı** olmalı.

## Kabul

**fail = 0.** Tek bir invalid puzzle bile kapıyı kapatır.

Rapor formatı:

```
corpus: <n> puzzle / <m> difficulty
solvable            : n/n
starts_not_solved   : n/n
starts_not_short    : n/n
targets_reachable   : n/n
action band         : n/n
pairwise            : PASS/FAIL (detay)
golden fixtures     : n/n
round-trip          : PASS/FAIL
SONUÇ               : PASS / FAIL
```

FAIL varsa: fail eden **seed'i yazdır**, minimal repro üret, kök nedeni bul. Testi gevşetme.
