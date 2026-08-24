class_name CameraRig
extends Camera2D

## Sinematik 2D kamera.
##
## Oyuncuyu yatayda tam merkeze kilitlemez; hareket yonune lead verir (docs/ART_BIBLE.md §2).
## Aktif odanin sinirlarina clamp edilir; sinirlar RoomDefinition verisinden gelir.

## Hareket yonune verilen lead, viewport genisliginin orani olarak.
@export var lead_ratio: float = 0.10
@export var smoothing_time: float = 0.18
@export var vertical_offset: float = -40.0

var target: Node2D = null

var _room_bounds: Rect2 = Rect2()
var _has_bounds: bool = false
var _lead: float = 0.0


func _ready() -> void:
	position_smoothing_enabled = false


func set_target(new_target: Node2D) -> void:
	target = new_target
	if target != null:
		global_position = _desired_position(0.0)


func set_room_bounds(bounds: Rect2) -> void:
	_room_bounds = bounds
	_has_bounds = bounds.size.x > 0.0 and bounds.size.y > 0.0


func _physics_process(delta: float) -> void:
	if target == null:
		return
	var weight := 1.0 if smoothing_time <= 0.0 else clampf(delta / smoothing_time, 0.0, 1.0)
	global_position = global_position.lerp(_desired_position(delta), weight)


func _desired_position(delta: float) -> Vector2:
	var viewport_size := get_viewport_rect().size
	var facing := 0.0
	if target is PlayerController:
		var player := target as PlayerController
		if absf(player.velocity.x) > 1.0:
			facing = signf(player.velocity.x)
	var lead_target := facing * viewport_size.x * lead_ratio
	var lead_weight := 1.0 if delta <= 0.0 else clampf(delta / maxf(smoothing_time, 0.001), 0.0, 1.0)
	_lead = lerpf(_lead, lead_target, lead_weight)

	var desired := target.global_position + Vector2(_lead, vertical_offset)
	if not _has_bounds:
		return desired

	var half := viewport_size * 0.5 / maxf(zoom.x, 0.001)
	var min_x := _room_bounds.position.x + half.x
	var max_x := _room_bounds.end.x - half.x
	var min_y := _room_bounds.position.y + half.y
	var max_y := _room_bounds.end.y - half.y
	# Oda viewport'tan darsa merkeze sabitlenir.
	desired.x = clampf(desired.x, min_x, max_x) if min_x <= max_x else _room_bounds.get_center().x
	desired.y = clampf(desired.y, min_y, max_y) if min_y <= max_y else _room_bounds.get_center().y
	return desired
