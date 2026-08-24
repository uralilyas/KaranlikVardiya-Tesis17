# Rule — Godot / GDScript Kod Stili

## Dil ayrımı (değişmez)

- **Kod sembolleri İngilizce:** sınıf, değişken, fonksiyon, dosya adı, sinyal, id, enum.
- **Oyuncuya görünen metin Türkçe** ve **koda gömülmez** → `data/narrative/*.tres` veya resource alanı
  (`prompt_text`, `display_name`).
- Yorumlar Türkçe olabilir; sembol adları asla.

## İsimlendirme

| Öğe | Kural | Örnek |
| --- | --- | --- |
| Dosya | `snake_case.gd` | `player_controller.gd` |
| `class_name` | `PascalCase`, dosya adıyla eşleşir | `class_name PlayerController` |
| Fonksiyon / değişken | `snake_case` | `func apply_gravity(delta: float)` |
| Private | `_` öneki | `_state_machine` |
| Sabit | `SCREAMING_SNAKE_CASE` | `const MAX_ATTEMPTS := 32` |
| Enum | `PascalCase` tip, `SCREAMING_SNAKE` değer | `enum SystemState { OFFLINE, RESTORED }` |
| Sinyal | **geçmiş zaman** | `panel_repaired`, `room_entered`, `system_state_changed` |
| Node | `PascalCase` | `InteractionDetector` |

## Tipleme

Statik tip **zorunlu**. İstisna yok.

```gdscript
func move(delta: float) -> void:
var speed: float = 165.0
var rooms: Array[RoomDefinition] = []
@onready var _visual: Node2D = $VisualRoot
```

Çıkarım operatörünü (`:=`) yalnız tip belirgin olduğunda kullan. `Variant` dönen fonksiyon yazma;
başarısızlığı `null` + tipli dönüşle veya ayrı bir result nesnesiyle ifade et.

## Data-driven zorunluluğu

- Magic number yok. Ayarlanabilir her sayı `@export` veya `.tres` alanıdır.
- Gameplay davranışı `.tscn` içine gömülmez; `.tscn` yalnız kompozisyondur.
- Collision ve room graph **authored data**'dır; görselden türetilmez.

```gdscript
# YANLIŞ
velocity.x = 165.0

# DOĞRU
@export var walk_speed: float = 165.0
velocity.x = walk_speed
```

## Dosya iskeleti sırası

```gdscript
class_name Foo
extends Node2D

## Sınıfın ne yaptığı (tek satır).

signal something_happened(value: int)

enum Mode { IDLE, ACTIVE }

const MAX_ITEMS := 8

@export var speed: float = 100.0

var _internal_state: int = 0

@onready var _child: Node2D = $Child

func _ready() -> void: ...
func _physics_process(delta: float) -> void: ...

# public API
func do_thing() -> void: ...

# private
func _helper() -> void: ...
```

## Node erişimi

- `@onready var x: T = $Path` — `get_node()` çağrısını her frame tekrarlama.
- Yukarı doğru sert bağımlılık (`get_parent().get_parent()`) yasak; sinyal veya `@export` referans kullan.
- Autoload'a doğrudan bağımlılık yalnız `GameState`, `SaveManager` gibi belgelenmiş servislerde.

## Sinyal ve gevşek bağ

Alt sistem yukarıya **sinyalle** konuşur, aşağıya **doğrudan çağrıyla**. `Interactable` oyuncunun tipini
bilmez; `actor: Node` alır.

## Yasaklar

- `Input` singleton'ını `PlayerController` içinde doğrudan okumak (→ `PlayerInput` arayüzü).
- Oyuncuya görünen Türkçe string'i koda gömmek.
- `.tscn` içine script gövdesi yazmak.
- Görselden collision türetmek.
- `await get_tree().create_timer(...)` ile gameplay senkronize etmek (fizik adımı kullan).
