class_name RoomDefinition
extends Resource

## Bir odanin authored gameplay verisi.
##
## DEGISMEZ: `solid_rects` ve `climb_rects` collision'in TEK kaynagidir. Gorselden
## turetilmez, cikarilmaz, tahmin edilmez (.claude/rules/asset-policy.md).

## docs/LEVEL_DESIGN.md §2 oda grameri.
enum RoomType {
	TRANSIT_CORRIDOR,
	PANEL_ROOM,
	OVERLOOK,
	VERTICAL_SHAFT,
	MACHINE_ROOM,
	SAFE_MAINTENANCE,
	HIDDEN_SERVICE,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var room_type: RoomType = RoomType.TRANSIT_CORRIDOR
@export var region: String = ""
@export var size: Vector2 = Vector2(1600.0, 720.0)

@export_group("Collision (authored)")
@export var solid_rects: Array[Rect2] = []
@export var climb_rects: Array[Rect2] = []

@export_group("Gameplay")
## Oyuncunun bu odada dogdugu oda-yerel konum.
@export var spawn_point: Vector2 = Vector2(200.0, 600.0)
@export var interactables: Array[InteractablePlacement] = []
## Bu odada elde edilebilen gate atomlari, orn. "flag:lever_shaft_c".
## Softlock testi erisilebilirlik yayilimini bunun uzerinden hesaplar.
@export var provides: Array[String] = []


func local_bounds() -> Rect2:
	return Rect2(Vector2.ZERO, size)
