class_name LevelDefinition
extends Resource

## Bir level'in tam authored tanimi: odalar, baglantilar, hedefler, anlati beat'leri.

@export var id: StringName = &""
@export var display_name: String = ""
@export var region: String = ""
@export var campaign_level: int = 0

@export_group("Graph")
@export var rooms: Array[RoomEntry] = []
@export var connections: Array[RoomConnection] = []
@export var start_room_id: StringName = &""
@export var exit_room_id: StringName = &""

@export_group("Objectives")
@export var required_panel_ids: Array[StringName] = []
@export var narrative_beats: Array[StringName] = []
@export var score_par_seconds: int = 900


func get_room_entry(room_id: StringName) -> RoomEntry:
	for entry in rooms:
		if entry != null and entry.get_id() == room_id:
			return entry
	return null


func get_room(room_id: StringName) -> RoomDefinition:
	var entry := get_room_entry(room_id)
	return entry.room if entry != null else null


func room_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry in rooms:
		if entry != null and entry.room != null:
			ids.append(entry.room.id)
	return ids


## Bir odanin dunya koordinatlarindaki sinirlari.
func room_world_bounds(room_id: StringName) -> Rect2:
	var entry := get_room_entry(room_id)
	return entry.world_bounds() if entry != null else Rect2()


## Oyuncunun level baslangicindaki dunya konumu.
func start_world_position() -> Vector2:
	var entry := get_room_entry(start_room_id)
	if entry == null or entry.room == null:
		return Vector2.ZERO
	return entry.world_offset + entry.room.spawn_point


## Bir gate atomunun hangi odalarda saglanabildigini bildirir.
func rooms_providing(atom: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for entry in rooms:
		if entry == null or entry.room == null:
			continue
		if entry.room.provides.has(atom):
			out.append(entry.room.id)
	return out
