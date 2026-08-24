# TECH ARCHITECTURE — Godot Teknik Mimarisi

> Kaynak: Project Bible v1.0, bölüm 13. Hedef motor: **Godot 4.3**.

## 1. Motor kararları

| Karar | Değer | Gerekçe |
| --- | --- | --- |
| Godot sürümü | 4.3 stable | Belgede hedeflenen 4.x; headless CI'da doğrulandı |
| Renderer | `gl_compatibility` | Geniş donanım desteği + cloud/headless uyumu |
| Base çözünürlük | 1920×1080, `canvas_items` stretch, `expand` aspect | Sinematik 16:9 |
| Karakter | `CharacterBody2D` | Kod kontrollü hassas hareket |
| Animasyon | `AnimationPlayer` + `AnimationTree` (Faz 5) | Gelişmiş geçişler |
| Save yolu | `user://` | Release'de yazılabilir tek doğru hedef |
| Dosya formatı | text-based `.tscn` / `.tres` | Diff'lenebilir, review edilebilir |

## 2. Repository yapısı

```
KaranlikVardiya-Tesis17/
├─ project.godot
├─ CLAUDE.md · README.md · .gitignore · icon.svg
├─ docs/           GDD, NARRATIVE_BIBLE, ART_BIBLE, LEVEL_DESIGN,
│                  PUZZLE_SPEC, TECH_ARCHITECTURE, CONTENT_MATRIX, QA_PLAN
├─ .claude/        rules/ · skills/ · agents/ · settings.json
├─ assets/         characters/ environments/ ui/ vfx/ audio/ fonts/ + manifest.md
├─ data/           characters/ difficulty/ puzzles/ levels/ rooms/ narrative/ world/
├─ scenes/         boot/ player/ world/ rooms/ interactables/ puzzle/ ui/ vfx/
├─ scripts/        autoload/ player/ world/ puzzle/ progression/ narrative/ util/
├─ tests/          framework/ smoke/ puzzle/ save/ progression/ + test_runner.gd
└─ tools/          install_godot.sh
```

**Katman kuralı:** veri `.tres` içinde, davranış `.gd` içinde, kompozisyon `.tscn` içinde durur.
Bir `.tscn` script gövdesi içermez; yalnız `scripts/` altındaki bir script'e bağlanır.

## 3. Autoload'lar

| Autoload | Sorumluluk | Sahip **olmaması** gereken |
| --- | --- | --- |
| `GameState` | Run state, current level, selected character, difficulty, world state | UI rendering / puzzle çözümü |
| `SaveManager` | Versioned save, migration, atomic `user://` yazma/okuma | Gameplay logic |
| `ProgressionManager` | XP, level, unlocks, first-completion rewards | World scene traversal |
| `NarrativeManager` | Flag, evidence, dialogue queue, ending eligibility | Audio playback implementation |
| `AudioManager` | Bus / stem / event playback | Quest logic |
| `SceneRouter` | Menu / level / result transition | Save schema |

Autoload'lar birbirini **aşağı doğru** çağırır; `GameState` diğerlerinin iç yapısını bilmez, sinyal yayar.

## 4. Veri odaklı Resource'lar

| Resource | Alanlar |
| --- | --- |
| `CharacterDefinition` | `id`, `display_name`, `unlock_level`, `story_gate`, `ability_id`, `animation_set` |
| `DifficultyDefinition` | `hint_policy`, `special_tile_pools`, `world_modifiers`, `checkpoint_policy` |
| `LevelDefinition` | `rooms`, `connections`, `start_room`, `exit_room`, `objectives`, `narrative_beats`, `required_panel_ids`, `score_par` |
| `RoomDefinition` | `id`, `room_type`, `bounds`, `solid_rects`, `climb_rects`, `spawn_points`, `anchors` |
| `CircuitPuzzleDefinition` | `dimensions`, `topology`, `tiles`, `sources`, `targets`, `safety_constraints`, `authored_or_seeded` |
| `NarrativeEntry` | `speaker_id`, `text_tr`, `audio_id`, `trigger`, `evidence_id` |
| `WorldSystemDefinition` | `id`, `display_name`, `system_kind`, `initial_state`, `powered_by_panel_id` |

## 5. Player mimarisi

```
Player.tscn
CharacterBody2D                      (scripts/player/player_controller.gd)
├─ CollisionShape2D                  authored capsule — art'tan bağımsız
├─ VisualRoot (Node2D)               (scripts/util/placeholder_visual.gd — Faz 5'te sprite)
│  ├─ Body (Polygon2D placeholder)
│  ├─ HeadLamp (PointLight2D)
│  ├─ RepairSparkAnchor (Marker2D)
│  └─ ToolAnchor (Marker2D)
├─ InteractionDetector (Area2D)      (scripts/player/interaction_detector.gd)
├─ ClimbDetector (Area2D)
├─ Audio ├ FootstepPlayer ┘ FoleyPlayer
└─ CameraTarget (Marker2D)
```

### State machine

```
PLAYER
├─ LOCOMOTION ─ Idle · Walk · FastWalk · Climb · Crawl · ElevatorRide
├─ INTERACTION ─ Inspect · Terminal · RepairPanel · UseTool
├─ CINEMATIC ─ DialogueLock · ScriptedMove
└─ DISABLED ─ Shock · LevelTransition
```

Uygulama: `scripts/player/player_state_machine.gd` + `scripts/player/states/*.gd`.
Her state `enter()`, `exit()`, `physics_update(delta)`, `handle_input()` sözleşmesine uyar.

### Hareket parametre hedefleri

| Parametre | Hedef | Not |
| --- | --- | --- |
| Walk speed | 145-175 px/s @1080p | Seviye ölçeği testle ayarlanır |
| Fast walk speed | ~245 px/s | Panik koşusu değil |
| Acceleration | 0.10-0.16 sn tam hıza | Input gecikmesi hissedilmemeli |
| Deceleration | 0.08-0.14 sn duruş | Asya kaymamalı |
| Climb speed | 90-115 px/s | Animasyon rung ile eşleşmeli |
| Interact snap | 0.12-0.20 sn | Küçük konum düzeltmesi; **teleport yok** |
| Camera smoothing | 0.12-0.22 sn | Kapı geçişinde authored target |

### Test edilebilir input

`PlayerController` girdiyi doğrudan `Input` singleton'ından okumaz; `PlayerInput` arayüzünden okur:

- `DeviceInput` — gerçek oyunda `Input` singleton'ını sarar.
- `ScriptedInput` — headless testlerde deterministik komut dizisi sürer.

Bu ayrım sayesinde traversal (walk/climb/door/elevator) **otomatik test edilebilir**.

## 6. World mimarisi

```
LevelRunner.tscn                     (scripts/world/level_runner.gd)
├─ Rooms (Node2D)                    LevelDefinition'dan runtime'da instantiate
│  └─ Room* (scripts/world/room_base.gd)
│     ├─ Collision (StaticBody2D)    RoomDefinition.solid_rects'ten üretilir
│     ├─ ClimbAreas (Area2D)         RoomDefinition.climb_rects'ten üretilir
│     ├─ RoomBounds (Area2D)         kamera clamp + oda keşif kaydı
│     ├─ Visual (Node2D)             placeholder — gameplay'i etkilemez
│     └─ Interactables (Node2D)      authored: Door / Elevator / Lever / Panel / Checkpoint
├─ Player (Player.tscn)
└─ CameraRig (scripts/world/camera_rig.gd)
```

`WorldState` (`scripts/world/world_state.gd`, `GameState` içinde yaşar):

- `flags: Dictionary[StringName, bool]` — kaldıraç, kapı, keşif
- `systems: Dictionary[StringName, SystemState]` — `OFFLINE / PARTIAL / RESTORED / FAULT`
- `repaired_panels: Array[StringName]`
- Sinyaller: `flag_changed`, `system_state_changed`, `panel_repaired`

Gate koşulu grameri (`RoomConnection.gate_condition`, `Door.gate_condition`):

```
""                              → serbest
"flag:lever_shaft_c"            → flag true olmalı
"system:elevator_a=RESTORED"    → sistem state'i eşleşmeli
"panel:panel_b_distribution"    → pano onarılmış olmalı
```

Tek parser: `WorldState.evaluate_condition(condition) -> bool`. Hem runtime hem softlock testi
**aynı** fonksiyonu kullanır; ikisi ayrışamaz.

## 7. Interactable sözleşmesi

`scripts/world/interactables/interactable.gd` (Area2D):

```gdscript
@export var interact_id: StringName
@export var prompt_text: String          # TR, oyuncuya görünür
func can_interact(actor: Node) -> bool
func interact(actor: Node) -> void
signal interacted(actor)
```

Somut tipler: `Door`, `Elevator`, `Lever`, `RepairPanel`, `Terminal`, `Checkpoint`.

## 8. Save şeması

```yaml
save_version: 1
profile:
  player_level: int
  xp: int
  selected_character: StringName
  unlocked_characters: Array[StringName]
  unlocked_difficulties: Array[StringName]
campaign:
  highest_level: int
  level_results: Dictionary
  evidence_ids: Array[StringName]
  story_flags: Dictionary
  ending_flags: Dictionary
world:
  flags: Dictionary
  systems: Dictionary
  repaired_panels: Array[StringName]
  checkpoint: Dictionary        # level_id, room_id, position
settings:
  audio: Dictionary
  accessibility: Dictionary
  controls: Dictionary
```

### Save güvenliği

`SaveManager` **atomic write** yapar: önce `user://save_slot_N.tmp`, serialize + verify başarılıysa
`rename()`. `save_version` zorunludur ve migration fonksiyonları test edilir
(`tests/save/test_save_migration.gd`).

## 9. Test altyapısı

```
tests/
├─ run_tests.sh              # tek giriş noktası; exit 0 = PASS
├─ test_runner.gd            # SceneTree main loop; --suite=<ad> filtreler
├─ framework/test_case.gd    # assert API + sonuç toplama
├─ smoke/                    # boot, scene_integrity, room_graph, traversal
├─ puzzle/                   # puzzle service gate, definition round-trip
├─ save/                     # round-trip, atomic write, migration
└─ progression/              # xp, unlock, story gate
```

Çalıştırma:

```bash
godot --headless --path . --fixed-fps 60 -s tests/test_runner.gd -- --suite=traversal
```

`--fixed-fps 60` gerçek zaman senkronunu kapatır; fizik adımları CPU hızında ilerler, böylece
traversal testi saniyeler içinde biter ve **deterministik** olur.
