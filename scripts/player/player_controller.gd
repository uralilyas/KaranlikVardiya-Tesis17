class_name PlayerController
extends CharacterBody2D

## Asya Yalin'in hareket ve etkilesim denetleyicisi.
##
## Hareket agresif bir aksiyon platformeri gibi degil; agirlikli, hizli cevap veren ve hassas
## konumlanmaya izin veren bir teknisyen hareketidir (docs/TECH_ARCHITECTURE.md §5).
##
## DEGISMEZ: `Input` singleton'i burada okunmaz; girdi `PlayerInput` arayuzunden gelir.
## DEGISMEZ: collision ve etkileşim alanlari gorsel asset'ten bagimsizdir; `VisualRoot`
## agactan silinse bile bu sinif calisir.

signal repair_started(panel_id: StringName)
signal repair_finished(panel_id: StringName)
signal elevator_ride_started(elevator_id: StringName)
signal elevator_ride_finished(elevator_id: StringName)
signal player_state_changed(from_id: StringName, to_id: StringName)

const STATE_IDLE: StringName = &"idle"
const STATE_WALK: StringName = &"walk"
const STATE_FAST_WALK: StringName = &"fast_walk"
const STATE_CLIMB: StringName = &"climb"
const STATE_ELEVATOR_RIDE: StringName = &"elevator_ride"
const STATE_INTERACT: StringName = &"interact"
const STATE_REPAIR_PANEL: StringName = &"repair_panel"
const STATE_DISABLED: StringName = &"disabled"

const WORLD_COLLISION_LAYER := 1

@export_group("Locomotion")
@export var walk_speed: float = 165.0
@export var fast_walk_speed: float = 245.0
@export var acceleration_time: float = 0.12
@export var deceleration_time: float = 0.10
@export var climb_speed: float = 100.0
@export var gravity_scale: float = 1.0
@export var max_fall_speed: float = 1200.0

@export_group("Interaction")
## Pano onunde kucuk konum duzeltmesi suresi. Teleport degildir.
@export var interact_snap_time: float = 0.16
@export var inspect_duration: float = 0.35
@export var repair_duration: float = 0.9
@export var elevator_ride_duration: float = 1.1

var input: PlayerInput = null
var state_machine: PlayerStateMachine = null
var facing: int = 1

var _gravity: float = 1800.0
var _climb_areas: Array[Area2D] = []
## Merdivenin ucunda inip/cikip tekrar tutunma dongusunu engelleyen mandal.
## Dikey girdi birakilinca acilir: "biraktigin merdivene basili tutarak tekrar tutunamazsin".
var _climb_latched: bool = false

@onready var interaction_detector: InteractionDetector = $InteractionDetector
@onready var climb_detector: Area2D = $ClimbDetector
@onready var camera_target: Marker2D = $CameraTarget


func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/2d/default_gravity", 1800.0))
	if input == null:
		input = DeviceInput.new()
	_build_state_machine()
	climb_detector.area_entered.connect(_on_climb_area_entered)
	climb_detector.area_exited.connect(_on_climb_area_exited)


func _build_state_machine() -> void:
	state_machine = PlayerStateMachine.new()
	state_machine.register(preload("res://scripts/player/states/idle_state.gd").new())
	state_machine.register(preload("res://scripts/player/states/walk_state.gd").new())
	state_machine.register(preload("res://scripts/player/states/fast_walk_state.gd").new())
	state_machine.register(preload("res://scripts/player/states/climb_state.gd").new())
	state_machine.register(preload("res://scripts/player/states/elevator_ride_state.gd").new())
	state_machine.register(preload("res://scripts/player/states/interact_state.gd").new())
	state_machine.register(preload("res://scripts/player/states/repair_panel_state.gd").new())
	state_machine.register(preload("res://scripts/player/states/disabled_state.gd").new())
	for state_id in [
		STATE_IDLE, STATE_WALK, STATE_FAST_WALK, STATE_CLIMB,
		STATE_ELEVATOR_RIDE, STATE_INTERACT, STATE_REPAIR_PANEL, STATE_DISABLED,
	]:
		state_machine.get_state(state_id).setup(self, state_machine)
	state_machine.state_changed.connect(_on_state_changed)
	state_machine.transition_to(STATE_IDLE)


func _physics_process(delta: float) -> void:
	if _climb_latched and is_zero_approx(input.get_vertical_axis()):
		_climb_latched = false
	state_machine.physics_update(delta)
	input.poll(delta)


func _exit_tree() -> void:
	# State'ler player'a ve machine'e referans tutar; agactan cikarken donguyu kir.
	if state_machine != null:
		state_machine.clear()
		state_machine = null
	_climb_areas.clear()


func _on_state_changed(from_id: StringName, to_id: StringName) -> void:
	player_state_changed.emit(from_id, to_id)


# --- hareket yardimcilari (state'ler tarafindan kullanilir) --------------

func apply_gravity(delta: float) -> void:
	if is_on_floor():
		velocity.y = minf(velocity.y, 0.0)
		return
	velocity.y = minf(velocity.y + _gravity * gravity_scale * delta, max_fall_speed)


func apply_horizontal_movement(delta: float, axis: float, speed: float) -> void:
	var target_velocity := axis * speed
	var ramp_time := acceleration_time if not is_zero_approx(target_velocity) else deceleration_time
	var rate := speed / maxf(ramp_time, 0.001)
	velocity.x = move_toward(velocity.x, target_velocity, rate * delta)
	if not is_zero_approx(axis):
		facing = signi(int(signf(axis)))


## Tirmanirken dunya collision'i gecici olarak kapatilir: servis saftlari kat dosemesinden
## gecer. Yatay hareket kilitli oldugu icin oyuncu duvar icinde birakilamaz.
func set_world_collision_enabled(enabled: bool) -> void:
	set_collision_mask_value(WORLD_COLLISION_LAYER, enabled)


## Tirmanma alani algilandi mi? (mandaldan bagimsiz saf algi)
func can_climb() -> bool:
	return not _climb_areas.is_empty()


## Su anda tirmanmaya baslanabilir mi?
func is_climb_available() -> bool:
	return can_climb() and not _climb_latched


## Ortusen tirmanma alanlarinin dunya koordinatindaki dikey birlesimi: (ust_y, alt_y).
## Oyuncu bu araligin disina cikamaz; ucta israr ederse iner (dismount).
func get_climb_span() -> Vector2:
	var top := INF
	var bottom := -INF
	for area in _climb_areas:
		if not is_instance_valid(area):
			continue
		for child in area.get_children():
			var shape_node := child as CollisionShape2D
			if shape_node == null:
				continue
			var rectangle := shape_node.shape as RectangleShape2D
			if rectangle == null:
				continue
			var center := shape_node.global_position
			top = minf(top, center.y - rectangle.size.y * 0.5)
			bottom = maxf(bottom, center.y + rectangle.size.y * 0.5)
	if top == INF:
		return Vector2(global_position.y, global_position.y)
	return Vector2(top, bottom)


## Merdivenden inildiginde cagrilir: dikey girdi birakilana kadar tekrar tutunulmaz.
func latch_climb() -> void:
	_climb_latched = true


func get_state_id() -> StringName:
	return state_machine.get_current_id() if state_machine != null else &""


func is_busy() -> bool:
	return state_machine != null and state_machine.current != null and not state_machine.current.is_locomotion()


## Etkileşim state'lerinin bitiminde nereye donulecegini belirler.
func return_to_locomotion() -> void:
	state_machine.transition_to(STATE_IDLE)


func start_repair(panel_id: StringName, panel: Node) -> void:
	state_machine.transition_to(STATE_REPAIR_PANEL, {"panel_id": panel_id, "panel": panel})


func start_elevator_ride(elevator_id: StringName, target_position: Vector2) -> void:
	state_machine.transition_to(STATE_ELEVATOR_RIDE, {
		"elevator_id": elevator_id,
		"target_position": target_position,
	})


func start_inspect(source: Node) -> void:
	state_machine.transition_to(STATE_INTERACT, {"source": source})


func set_disabled(reason: StringName, duration: float) -> void:
	state_machine.transition_to(STATE_DISABLED, {"reason": reason, "duration": duration})


func _on_climb_area_entered(area: Area2D) -> void:
	if not _climb_areas.has(area):
		_climb_areas.append(area)


func _on_climb_area_exited(area: Area2D) -> void:
	_climb_areas.erase(area)
