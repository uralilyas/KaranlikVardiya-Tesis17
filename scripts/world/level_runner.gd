class_name LevelRunner
extends Node2D

## Bir LevelDefinition'i sahneye kurar: odalar, oyuncu, kamera.
##
## Odalar RoomBase.tscn'den uretilir ve RoomDefinition ile yapilandirilir. Authored bir
## oda sahnesi gerekiyorsa RoomEntry.scene doldurulur (Faz 5+).

signal level_built(level_id: StringName)
signal active_room_changed(room_id: StringName)
signal level_exit_reached(level_id: StringName)

const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/RoomBase.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/Player.tscn")
const CAMERA_SCENE: PackedScene = preload("res://scenes/world/CameraRig.tscn")

@export var level_definition: LevelDefinition = null
## Testler oyuncuyu kendileri yerlestirmek isteyebilir.
@export var spawn_player: bool = true
## Headless testlerde kamera gereksizdir.
@export var spawn_camera: bool = true

var player: PlayerController = null
var camera: CameraRig = null
var active_room_id: StringName = &""

var _rooms: Dictionary = {}

@onready var _room_root: Node2D = $Rooms
@onready var _actor_root: Node2D = $Actors


func _ready() -> void:
	if level_definition == null:
		push_error("LevelRunner: LevelDefinition atanmamis")
		return
	build()


func build() -> void:
	GameState.start_level(level_definition.id)
	_build_rooms()
	if spawn_player:
		_spawn_player()
	if spawn_camera and player != null:
		_spawn_camera()
	level_built.emit(level_definition.id)


func get_room(room_id: StringName) -> RoomBase:
	return _rooms.get(room_id, null)


func get_rooms() -> Array[RoomBase]:
	var out: Array[RoomBase] = []
	for room_id in _rooms:
		out.append(_rooms[room_id])
	return out


## Level genelinde bir interactable'i id ile bulur.
func find_interactable(interact_id: StringName) -> Interactable:
	for room_id in _rooms:
		var found: Interactable = (_rooms[room_id] as RoomBase).get_interactable(interact_id)
		if found != null:
			return found
	return null


## Oyuncunun su an hangi odanin sinirlari icinde oldugunu geometriden hesaplar.
## Sinyal sirasindan bagimsiz oldugu icin testler bunu guvenle kullanabilir.
func room_at_position(world_position: Vector2) -> StringName:
	for entry in level_definition.rooms:
		if entry == null or entry.room == null:
			continue
		if entry.world_bounds().has_point(world_position):
			return entry.room.id
	return &""


func _build_rooms() -> void:
	for entry in level_definition.rooms:
		if entry == null or entry.room == null:
			push_error("LevelRunner: bos RoomEntry atlandi")
			continue
		var scene: PackedScene = entry.scene if entry.scene != null else ROOM_SCENE
		var room := scene.instantiate() as RoomBase
		if room == null:
			push_error("LevelRunner: oda sahnesi RoomBase degil: %s" % String(entry.room.id))
			continue
		room.definition = entry.room
		room.position = entry.world_offset
		_room_root.add_child(room)
		_rooms[entry.room.id] = room
		room.player_entered.connect(_on_room_player_entered)


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as PlayerController
	player.global_position = level_definition.start_world_position()
	_actor_root.add_child(player)
	active_room_id = level_definition.start_room_id


func _spawn_camera() -> void:
	camera = CAMERA_SCENE.instantiate() as CameraRig
	_actor_root.add_child(camera)
	camera.set_target(player)
	camera.set_room_bounds(level_definition.room_world_bounds(active_room_id))
	camera.make_current()


func _on_room_player_entered(room_id: StringName) -> void:
	if room_id == active_room_id:
		return
	active_room_id = room_id
	if camera != null:
		camera.set_room_bounds(level_definition.room_world_bounds(room_id))
	active_room_changed.emit(room_id)
	if room_id == level_definition.exit_room_id:
		level_exit_reached.emit(level_definition.id)
