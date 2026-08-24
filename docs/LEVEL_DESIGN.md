# LEVEL DESIGN — Tesis 17 Mimarisi ve Oda Grameri

> Kaynak: Project Bible v1.0, bölüm 7. Softlock kuralları `docs/QA_PLAN.md` ile birlikte okunur.

## 1. Temel prensip

Referans kompozisyondaki temel prensip: **karakter dünyadan küçüktür** ve mekân katmanlı, okunabilir
bir silüete sahiptir. Final oyun başka bir oyunun sanat stilini kopyalamaz; yalnızca ölçek, katman ve
odak hiyerarşisi gibi kompozisyon ilkelerini kullanır.

## 2. Oda grameri

| Oda tipi | İşlev | Görsel landmark | Bulmaca rolü |
| --- | --- | --- | --- |
| `TRANSIT_CORRIDOR` | Ritim ve yön bulma | Kat numarası, boru rengi, pencere aksı | Düşük; ipucu / foreshadow |
| `PANEL_ROOM` | Ana çözüm noktası | Amber servis lambası, kablo kanalı, bakım dolabı | Ana devre puzzle |
| `OVERLOOK` | Sonraki hedefi uzaktan gösterir | Cam duvar, açık makine hacmi | Rota planlatır |
| `VERTICAL_SHAFT` | Katlar arası bağlantı | Merdiven, servis lift, kablo bacası | Gating / shortcut |
| `MACHINE_ROOM` | Onarım sonucunun fiziksel ödülü | Türbin, conveyor, chiller, robot hücresi | World state transition |
| `SAFE_MAINTENANCE` | Checkpoint ve karakter konuşması | Workbench, kahve, yedek parçalar | Anlatı nefesi |
| `HIDDEN_SERVICE` | Opsiyonel keşif | Sarı bakım etiketi, eski çizimler | Lore, upgrade, true ending evidence |

Bu tipler `RoomDefinition.room_type` alanında enum olarak kodlanır ve level review'da kontrol edilir.

## 3. Room graph modeli

Bir level, **rooms + connections** olarak tanımlanır (`LevelDefinition.tres`):

```
LevelDefinition
├─ id, display_name, region
├─ start_room_id, exit_room_id
├─ rooms: Array[RoomEntry]            # room_definition + world_offset
├─ connections: Array[RoomConnection] # from_room, to_room, kind, gate_condition, bidirectional
├─ required_panel_ids: Array[StringName]
└─ narrative_beats: Array[StringName]
```

`RoomConnection.kind`:

| Kind | Anlam | Oyuncu eylemi |
| --- | --- | --- |
| `WALK` | Aynı düzlemde açık geçiş | Yürü |
| `DOOR` | Kapı; kilitli olabilir | `E` — Kapı |
| `CLIMB` | Merdiven / şaft | `↑/↓` tırman |
| `ELEVATOR` | Servis lifti; enerji gerektirir | `E` — Asansör |
| `CRAWL` | Servis kanalı | Eğil + yürü |

`gate_condition` boşsa bağlantı serbesttir. Doluysa `WorldState` üzerinden çözülür:
`flag:lever_shaft_c`, `system:elevator_a=RESTORED`, `panel:panel_b_distribution` gibi.

## 4. Softlock kuralları (zorunlu)

1. `start_room_id` → `exit_room_id` yolu, **gate'lerin açılma sırası dikkate alınarak** state-space
   araması ile doğrulanır (`tests/smoke/test_room_graph.gd`).
2. **Bir required panel, kendisinin açtığı kapının arkasında olamaz.**
3. Karakter shortcut'ı hiçbir zaman tek zorunlu rota olamaz; tüm kampanya Asya ile bitirilebilir.
4. Checkpoint'ten yüklenen state, gate/objective/panel tutarlılığını korumalıdır.
5. Geri dönüş yolu kapanıyorsa, kapanmadan önce oyuncuya okunabilir bir sinyal verilir.

Bu kurallar test edilmeden bir LevelDefinition "done" sayılmaz.

## 5. Faz 1 traversal test level'ı

`data/levels/level_test_traversal.tres` — üretim içeriği değil, **sistem doğrulama level'ı**.
Amacı: walk / climb / door / elevator / checkpoint / panel-stub zincirinin tamamını tek rotada
kanıtlamak.

```
                              ┌──────────────┐
                              │ R05 Makine   │  MACHINE_ROOM (exit)
                              │ Odası        │
                              └──────▲───────┘
                                     │ ELEVATOR  (system:elevator_a = RESTORED)
                ┌──────────────┐    ┌┴─────────────┐
                │ R03 Servis   │───▶│ R04 Pano     │  PANEL_ROOM
                │ Şaftı        │DOOR│ Odası        │  panel_b_distribution
                └──────▲───────┘gate└──────────────┘
                       │ CLIMB       (flag:lever_shaft_c)
┌──────────────┐    ┌──┴───────────┐
│ R01 Vardiya  │───▶│ R02 Karanlık │  TRANSIT_CORRIDOR
│ Odası (start)│DOOR│ Koridor      │  + lever_shaft_c
└──────────────┘    └──────────────┘
 SAFE_MAINTENANCE
 + checkpoint
```

Dünya yerleşimi (piksel, 1920×1080 referans):

| Oda | Tip | Dünya offset | Boyut |
| --- | --- | --- | --- |
| `room_shift_office` | `SAFE_MAINTENANCE` | `(0, 0)` | 1600×720 |
| `room_dark_corridor` | `TRANSIT_CORRIDOR` | `(1600, 0)` | 1600×720 |
| `room_service_shaft` | `VERTICAL_SHAFT` | `(1600, -720)` | 1600×720 |
| `room_panel_bay` | `PANEL_ROOM` | `(3200, -720)` | 1600×720 |
| `room_machine_hall` | `MACHINE_ROOM` | `(3200, -1440)` | 1600×720 |

Gate zinciri (softlock testinin doğruladığı sıra):

1. R01 → R02 : `DOOR door_lobby_b` — kilitsiz.
2. R02 → R03 : `CLIMB ladder_shaft_c` — serbest.
3. R03 → R04 : `DOOR door_service_c` — `flag:lever_shaft_c`. Kaldıraç **R03 içindedir**, kapının
   arkasında değil → kural 2 sağlanır.
4. R04 → R05 : `ELEVATOR elevator_a` — `system:elevator_a = RESTORED`. Bu state yalnız
   `panel_b_distribution` onarımıyla gelir; pano **R04 içindedir**, asansörün arkasında değil.

## 6. Kamera ve oda sınırları

`CameraRig` oyuncuyu takip eder, **aktif odanın sınırlarına clamp** edilir. Oda geçişinde limit
yumuşak geçişle değişir (0.12-0.22 sn). Oda sınırları `RoomDefinition.bounds` verisinden gelir;
görselden türetilmez.

## 7. Level üretim akışı

1. Room graph'ı kâğıtta/markdown'da çiz; gate sırasını yaz.
2. `RoomDefinition.tres` dosyalarını yaz (bounds, solid_rects, climb_rects, spawn/anchor noktaları).
3. `LevelDefinition.tres` içinde rooms + connections + required panels tanımla.
4. Oda sahnelerini (`scenes/rooms/...`) yaz; interactable'ları anchor'lara yerleştir.
5. `tests/smoke/test_room_graph.gd` ve `tests/smoke/test_traversal.gd` çalıştır.
6. Her ikisi PASS değilse level "done" değildir.
