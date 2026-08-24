---
name: level-review
description: Bir LevelDefinition'ı softlock, gate bağımlılığı, oda grameri ve narrative beat tutarlılığı açısından incele. Yeni veya değişen level/room graph sonrası kullan.
---

# /level-review — Softlock ve pacing denetimi

> Sözleşme: `docs/LEVEL_DESIGN.md` §4 + `docs/QA_PLAN.md` §4.

## 1. Otomatik kapı

```bash
./tests/run_tests.sh room_graph
./tests/run_tests.sh traversal
```

İkisi de PASS değilse level "done" değildir. Aşağıdaki manuel denetim bunun **yerine geçmez**.

## 2. Softlock checklist

| # | Kural | Nasıl kontrol edilir |
| --- | --- | --- |
| 1 | `start_room` → `exit_room` yolu gate sırasıyla çözülebilir | `room_graph` state-space araması |
| 2 | **Required panel, kendi açtığı kapının arkasında değil** | Her `required_panel_id` için: panonun bulunduğu oda, o pananın açtığı gate'siz erişilebilir mi? |
| 3 | Karakter shortcut'ı tek zorunlu rota değil | Her `CLIMB`/`DOOR` bağlantısında `character_only` işaretli olan bir alternatifi var mı? |
| 4 | Geri dönüş yolu kapanıyorsa okunabilir sinyal var | Tek yönlü (`bidirectional = false`) bağlantıların listesi ve gerekçesi |
| 5 | Checkpoint her gate'ten önce erişilebilir | Checkpoint listesi vs gate listesi |

## 3. Oda grameri denetimi

Level'daki oda tipi dağılımı `docs/LEVEL_DESIGN.md` §2'ye uyuyor mu?

- En az 1 `PANEL_ROOM` (ana çözüm)
- En az 1 `SAFE_MAINTENANCE` (checkpoint + anlatı nefesi)
- `MACHINE_ROOM` onarımın fiziksel ödülünü gösteriyor mu?
- `OVERLOOK` bir sonraki hedefi gerçekten gösteriyor mu?
- Ardışık iki oda aynı tip + aynı landmark ise → tekrar riski, not düş.

## 4. Pacing

- Level hedef süresi 10-15 dk (ilk oynayış). Oda sayısı × ortalama geçiş + puzzle tahmini ile karşılaştır.
- Anlatı: giriş beat + ≥1 çevresel bilgi + level end beat var mı?
- Oyuncu hareket etmeden 30 sn'den uzun anlatı tüketmeye zorlanıyor mu? (Zorlanmamalı.)
- Yeni mekanik `docs/CONTENT_MATRIX.md`'deki tanıtım sırasına uyuyor mu?

## 5. Rapor

```
LEVEL: <id>
odalar: <n> (<tip dağılımı>)
gate zinciri: <sıra>
room_graph : PASS/FAIL
traversal  : PASS/FAIL
softlock checklist: 1..5 → OK/İHLAL
oda grameri: OK / notlar
pacing: OK / notlar
SONUÇ: PASS / DÜZELTME GEREKLİ
```
