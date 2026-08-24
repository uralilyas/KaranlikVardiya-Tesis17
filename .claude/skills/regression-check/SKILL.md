---
name: regression-check
description: Büyük bir değişiklikten sonra tam kalite kapısını çalıştır — git diff check, headless boot, tüm test suite'leri. Faz sonlarında ve commit öncesi kullan.
---

# /regression-check — Tam kalite kapısı

## Akış (sırayla, ilk FAIL'de dur ve kök nedene in)

### 1. Diff hijyeni

```bash
git status --short
git diff --check          # whitespace hatası / conflict marker
```

`.godot/`, `.import/`, export çıktısı veya kaydı olmayan asset staged ise **dur**
(`.claude/rules/asset-policy.md`).

### 2. Headless boot / parse smoke

```bash
godot --headless --path . --quit-after 2
```

Script parse error, eksik resource, kırık `.tscn` bağlantısı burada çıkar. Çıktıda `ERROR`/`SCRIPT ERROR`
satırı **olmamalı** — exit code 0 tek başına yeterli değildir, çıktıyı da oku.

### 3. Tüm test suite'leri

```bash
./tests/run_tests.sh
```

| Suite | Neyi korur |
| --- | --- |
| `boot` | Autoload + input map |
| `scene_integrity` | Her `.tscn`/`.gd`/`.tres` yükleniyor |
| `room_graph` | Softlock yok |
| `traversal` | Walk/climb/door/elevator + art bağımsızlığı |
| `save` | Round-trip, atomic write, migration |
| `progression` | XP, unlock, story gate |
| `puzzle` | Validator kapısı bypass edilemiyor |

### 4. Kural denetimi (hızlı grep'ler)

```bash
# Puzzle tek kapı ihlali
grep -rn "CircuitPuzzleDefinition.new()" scripts/ scenes/ --include=*.gd | grep -v scripts/puzzle/

# PlayerController içinde doğrudan Input kullanımı
grep -n "Input\." scripts/player/player_controller.gd

# .tscn içine gömülü script
grep -rln "\[sub_resource type=\"GDScript\"" scenes/
```

Üçü de boş dönmeli.

### 5. Rapor

```
git diff --check : OK/FAIL
headless boot    : OK/FAIL  (+ ERROR satırları)
suites           : <ad> PASS/FAIL ...
kural grep'leri  : OK/İHLAL
SONUÇ            : PASS / FAIL
```

**FAIL varsa tur bitmez.** Hata özetiyle devam et, kök nedeni bul, düzelt, baştan çalıştır.
