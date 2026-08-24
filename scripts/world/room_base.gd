class_name RoomBase
extends Node2D

## Tek bir odanin runtime temsili.
##
## Collision, tirmanma alanlari ve etkileşim ogeleri TAMAMEN `RoomDefinition` verisinden
## uretilir. `VisualRoot` yalnizca gorseldir ve agactan silinse bile oda calisir
## (.claude/rules/asset-policy.md).

signal player_entered(room_id: StringName)
signal player_exited(room_id: StringName)

const INTERACTABLE_SCENES: Dictionary = {
	InteractablePlacement.Kind.DOOR: preload("res://scenes/interactables/Door.tscn"),
	InteractablePlacement.Kind.ELEVATOR: preload("res://scenes/interactables/Elevator.tscn"),
	InteractablePlacement.Kind.LEVER: preload("res://scenes/interactables/Lever.tscn"),
	InteractablePlacement.Kind.REPAIR_PANEL: preload("res://scenes/interactables/RepairPanel.tscn"),
	InteractablePlacement.Kind.CHECKPOINT: preload("res://scenes/interactables/Checkpoint.tscn"),
	InteractablePlacement.Kind.TERMINAL: preload("res://scenes/interactables/Terminal.tscn"),
}

@export var definition: RoomDefinition = null

@onready var _collision: StaticBody2D = $Collision
@onready var _climb_areas: Node2D = $ClimbAreas
@onready var _bounds: Area2D = $RoomBounds
@onready var _visual_root: Node2D = $VisualRoot
@onready var _interactable_root: Node2D = $Interactables


func _ready() -> void:
	if definition == null:
		push_error("RoomBase: RoomDefinition atanmamis (%s)" % name)
		return
	name = "Room_%s" % String(definition.id)
	_build_collision()
	_build_climb_areas()
	_build_bounds()
	_build_interactables()
	_build_placeholder_visual()


func get_room_id() -> StringName:
	return definition.id if definition != null else &""


func get_interactable(interact_id: StringName) -> Interactable:
	for child in _interactable_root.get_children():
		var interactable := child as Interactable
		if interactable != null and interactable.interact_id == interact_id:
			return interactable
	return null


func get_interactables() -> Array[Interactable]:
	var out: Array[Interactable] = []
	for child in _interactable_root.get_children():
		var interactable := child as Interactable
		if interactable != null:
			out.append(interactable)
	return out


func world_bounds() -> Rect2:
	if definition == null:
		return Rect2()
	return Rect2(global_position, definition.size)


# --- insa ---------------------------------------------------------------

func _build_collision() -> void:
	_collision.collision_layer = 1
	_collision.collision_mask = 0
	for rect in definition.solid_rects:
		_collision.add_child(_make_rect_shape(rect))


func _build_climb_areas() -> void:
	for rect in definition.climb_rects:
		var area := Area2D.new()
		area.name = "ClimbArea"
		# "climbable" katmani (layer 5). Kimseyi taramaz; oyuncu onu tarar.
		area.collision_layer = 16
		area.collision_mask = 0
		area.monitoring = false
		area.monitorable = true
		area.add_child(_make_rect_shape(rect))
		_climb_areas.add_child(area)


func _build_bounds() -> void:
	# Oda sinirlari oyuncunun GOVDESINI izler: layer 4, mask = oyuncu katmani (2).
	_bounds.collision_layer = 8
	_bounds.collision_mask = 2
	_bounds.monitoring = true
	_bounds.add_child(_make_rect_shape(Rect2(Vector2.ZERO, definition.size)))
	_bounds.body_entered.connect(_on_bounds_body_entered)
	_bounds.body_exited.connect(_on_bounds_body_exited)


func _build_interactables() -> void:
	for placement in definition.interactables:
		if placement == null:
			continue
		if not INTERACTABLE_SCENES.has(placement.kind):
			push_error("RoomBase: bilinmeyen interactable kind %d" % placement.kind)
			continue
		var scene: PackedScene = INTERACTABLE_SCENES[placement.kind]
		var node := scene.instantiate()
		_configure_interactable(node, placement)
		node.position = placement.position
		_interactable_root.add_child(node)


func _configure_interactable(node: Node, placement: InteractablePlacement) -> void:
	var interactable := node as Interactable
	if interactable == null:
		return
	interactable.name = "%s_%s" % [
		InteractablePlacement.Kind.keys()[placement.kind].capitalize().replace(" ", ""),
		String(placement.interact_id),
	]
	interactable.interact_id = placement.interact_id
	interactable.prompt_text = placement.prompt_text
	interactable.gate_condition = placement.gate_condition
	interactable.apply_size(placement.size)

	match placement.kind:
		InteractablePlacement.Kind.DOOR:
			(interactable as Door).opened_flag_id = placement.flag_id
		InteractablePlacement.Kind.LEVER:
			(interactable as Lever).flag_id = placement.flag_id
		InteractablePlacement.Kind.REPAIR_PANEL:
			(interactable as RepairPanel).target_system_id = placement.target_system_id
		InteractablePlacement.Kind.ELEVATOR:
			var elevator := interactable as Elevator
			elevator.top_stop_offset = placement.vector_param
			elevator.system_id = placement.target_system_id
		InteractablePlacement.Kind.CHECKPOINT:
			(interactable as Checkpoint).room_id = definition.id
		InteractablePlacement.Kind.TERMINAL:
			(interactable as Terminal).narrative_entry_id = placement.narrative_entry_id


## Placeholder gorsel: yalnizca okunabilirlik icin. Gameplay buna bagimli DEGILDIR.
func _build_placeholder_visual() -> void:
	var solids := PlaceholderVisual.new()
	solids.name = "Solids"
	solids.rects = definition.solid_rects
	solids.fill_color = PlaceholderVisual.COLOR_SOLID
	_visual_root.add_child(solids)

	if not definition.climb_rects.is_empty():
		var climbs := PlaceholderVisual.new()
		climbs.name = "Climbables"
		climbs.rects = definition.climb_rects
		climbs.fill_color = PlaceholderVisual.COLOR_VERTICAL
		_visual_root.add_child(climbs)


func _make_rect_shape(rect: Rect2) -> CollisionShape2D:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var node := CollisionShape2D.new()
	node.shape = shape
	node.position = rect.position + rect.size * 0.5
	return node


func _on_bounds_body_entered(body: Node2D) -> void:
	if body is PlayerController:
		GameState.discover_room(definition.id)
		player_entered.emit(definition.id)


func _on_bounds_body_exited(body: Node2D) -> void:
	if body is PlayerController:
		player_exited.emit(definition.id)
