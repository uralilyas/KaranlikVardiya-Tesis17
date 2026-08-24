extends Node

## Autoload: kosmakta olan oyunun durumu.
##
## Sahip oldugu: aktif level, secili karakter, zorluk, canli WorldState, checkpoint.
## Sahip OLMADIGI: UI rendering, puzzle cozumu, sahne gecisi (SceneRouter'in isi).

signal level_started(level_id: StringName)
signal level_completed(level_id: StringName)
signal checkpoint_saved(checkpoint: Dictionary)
signal room_discovered(room_id: StringName)

const DEFAULT_CHARACTER_ID: StringName = &"asya"
const DEFAULT_DIFFICULTY_ID: StringName = &"vardiya"

var current_level_id: StringName = &""
var selected_character_id: StringName = DEFAULT_CHARACTER_ID
var difficulty_id: StringName = DEFAULT_DIFFICULTY_ID

var world_state: WorldState = WorldState.new()

var _discovered_rooms: Array[StringName] = []
var _checkpoint: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func start_level(level_id: StringName) -> void:
	current_level_id = level_id
	world_state.reset()
	_discovered_rooms.clear()
	_checkpoint.clear()
	level_started.emit(level_id)


func complete_level(level_id: StringName) -> void:
	level_completed.emit(level_id)


# --- room discovery (minimap + level review) -----------------------------

func discover_room(room_id: StringName) -> void:
	if _discovered_rooms.has(room_id):
		return
	_discovered_rooms.append(room_id)
	room_discovered.emit(room_id)


func is_room_discovered(room_id: StringName) -> bool:
	return _discovered_rooms.has(room_id)


func get_discovered_rooms() -> Array[StringName]:
	return _discovered_rooms.duplicate()


# --- checkpoint ----------------------------------------------------------

## Checkpoint dunya durumunun tam kopyasini tasir; yuklendiginde gate/panel
## tutarliligi bire bir geri gelir (docs/QA_PLAN.md §4).
func save_checkpoint(room_id: StringName, position: Vector2) -> void:
	_checkpoint = {
		"level_id": String(current_level_id),
		"room_id": String(room_id),
		"position_x": position.x,
		"position_y": position.y,
		"world": world_state.to_dictionary(),
		"discovered_rooms": _discovered_rooms.map(func(id: StringName) -> String: return String(id)),
	}
	checkpoint_saved.emit(_checkpoint.duplicate(true))


func has_checkpoint() -> bool:
	return not _checkpoint.is_empty()


func get_checkpoint() -> Dictionary:
	return _checkpoint.duplicate(true)


func restore_checkpoint() -> bool:
	if _checkpoint.is_empty():
		return false
	world_state.from_dictionary(_checkpoint.get("world", {}))
	_discovered_rooms.clear()
	for room_id in _checkpoint.get("discovered_rooms", []):
		_discovered_rooms.append(StringName(room_id))
	return true


func get_checkpoint_position() -> Vector2:
	if _checkpoint.is_empty():
		return Vector2.ZERO
	return Vector2(float(_checkpoint.get("position_x", 0.0)), float(_checkpoint.get("position_y", 0.0)))


# --- serialization -------------------------------------------------------

func to_dictionary() -> Dictionary:
	return {
		"current_level_id": String(current_level_id),
		"selected_character": String(selected_character_id),
		"difficulty": String(difficulty_id),
		"world": world_state.to_dictionary(),
		"discovered_rooms": _discovered_rooms.map(func(id: StringName) -> String: return String(id)),
		"checkpoint": _checkpoint.duplicate(true),
	}


func from_dictionary(data: Dictionary) -> void:
	current_level_id = StringName(data.get("current_level_id", ""))
	selected_character_id = StringName(data.get("selected_character", String(DEFAULT_CHARACTER_ID)))
	difficulty_id = StringName(data.get("difficulty", String(DEFAULT_DIFFICULTY_ID)))
	world_state.from_dictionary(data.get("world", {}))
	_discovered_rooms.clear()
	for room_id in data.get("discovered_rooms", []):
		_discovered_rooms.append(StringName(room_id))
	_checkpoint = (data.get("checkpoint", {}) as Dictionary).duplicate(true)


func reset() -> void:
	current_level_id = &""
	selected_character_id = DEFAULT_CHARACTER_ID
	difficulty_id = DEFAULT_DIFFICULTY_ID
	world_state.reset()
	_discovered_rooms.clear()
	_checkpoint.clear()
