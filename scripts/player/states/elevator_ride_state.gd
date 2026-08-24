extends PlayerState

## Servis asansoru yolculugu. Girdi kilitli, hareket authored hedefe dogru yorumlanir.
## Teleport degildir: sure boyunca gorunur bir hareket olur.


func _init() -> void:
	id = PlayerController.STATE_ELEVATOR_RIDE


func is_locomotion() -> bool:
	return false


var _elapsed: float = 0.0
var _start_position: Vector2 = Vector2.ZERO
var _target_position: Vector2 = Vector2.ZERO
var _elevator_id: StringName = &""


func enter(payload: Dictionary = {}) -> void:
	_elapsed = 0.0
	_start_position = player.global_position
	_target_position = payload.get("target_position", player.global_position)
	_elevator_id = payload.get("elevator_id", &"")
	player.velocity = Vector2.ZERO
	player.set_world_collision_enabled(false)
	player.elevator_ride_started.emit(_elevator_id)
	AudioManager.play_event(&"elevator_start")


func exit() -> void:
	player.set_world_collision_enabled(true)


func physics_update(delta: float) -> void:
	_elapsed += delta
	var duration := maxf(player.elevator_ride_duration, 0.001)
	var t := clampf(_elapsed / duration, 0.0, 1.0)
	# Yumusak hizlanma/yavaslama: asansor sarsmaz.
	var eased := t * t * (3.0 - 2.0 * t)
	player.global_position = _start_position.lerp(_target_position, eased)

	if t >= 1.0:
		player.global_position = _target_position
		player.velocity = Vector2.ZERO
		player.elevator_ride_finished.emit(_elevator_id)
		AudioManager.play_event(&"elevator_arrive")
		machine.transition_to(PlayerController.STATE_IDLE)
