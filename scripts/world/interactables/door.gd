class_name Door
extends Interactable

## Kapi: acikken gecis serbest, kapaliyken fiziksel engel.
##
## Engel ayri bir StaticBody2D'dir ve gorselden bagimsizdir. Kapi acildiginda yalnizca
## collision devre disi kalir; gorsel katman istege bagli olarak takip eder.

signal opened()

const PROMPT_LOCKED := "Kilitli"

@export var starts_open: bool = false
## Kapi acildiginda set edilecek dunya flag'i (opsiyonel).
@export var opened_flag_id: StringName = &""

var _is_open: bool = false


func _ready() -> void:
	super()
	set_open(starts_open)
	GameState.world_state.flag_changed.connect(_on_world_changed.unbind(2))
	GameState.world_state.system_state_changed.connect(_on_world_changed.unbind(2))
	GameState.world_state.panel_repaired.connect(_on_world_changed.unbind(1))


func is_open() -> bool:
	return _is_open


func can_interact(_actor: Node) -> bool:
	return not _is_open


func current_prompt() -> String:
	return prompt_text if is_gate_open() else PROMPT_LOCKED


func interact(actor: Node) -> void:
	if _is_open:
		return
	if not is_gate_open():
		AudioManager.play_event(&"door_locked")
		interacted.emit(actor)
		return
	set_open(true)
	AudioManager.play_event(&"door_open")
	if not opened_flag_id.is_empty():
		GameState.world_state.set_flag(opened_flag_id, true)
	interacted.emit(actor)


## Kapinin etkileşim alani genis, fiziksel engeli dar tutulur: oyuncu kapiya yaklastiginda
## prompt gorunur ama gecisi yalnizca engel kapatir.
func apply_size(size: Vector2) -> void:
	super(Vector2(size.x * 3.0, size.y))
	# apply_size sahne agacina GIRMEDEN once cagrilir; @onready henuz atanmamistir.
	var blocker_shape_node := get_node_or_null(^"Blocker/CollisionShape2D") as CollisionShape2D
	if blocker_shape_node == null:
		push_error("Door: Blocker/CollisionShape2D bulunamadi (%s)" % interact_id)
		return
	var blocker_shape := RectangleShape2D.new()
	blocker_shape.size = size
	blocker_shape_node.shape = blocker_shape


func placeholder_color() -> Color:
	return PlaceholderVisual.COLOR_OPEN if _is_open else PlaceholderVisual.COLOR_LOCKED


func set_open(value: bool) -> void:
	_is_open = value
	var blocker_shape_node := get_node_or_null(^"Blocker/CollisionShape2D") as CollisionShape2D
	if blocker_shape_node != null:
		blocker_shape_node.set_deferred(&"disabled", value)
	if value:
		opened.emit()
	state_changed.emit()


## Kapiyi acan kosul dunya durumunda saglandiysa kapi kendiliginden "acilabilir" olur;
## fiziksel acilis yine oyuncunun etkileşimini bekler (docs/LEVEL_DESIGN.md §3).
func _on_world_changed() -> void:
	state_changed.emit()
