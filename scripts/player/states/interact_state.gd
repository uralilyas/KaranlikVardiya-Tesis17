extends PlayerState

## Kisa etkileşim (Inspect / Terminal / kaldirac). Girdi kilitli, sabit sureli.


func _init() -> void:
	id = PlayerController.STATE_INTERACT


func is_locomotion() -> bool:
	return false


var _elapsed: float = 0.0
var _duration: float = 0.35


func enter(payload: Dictionary = {}) -> void:
	_elapsed = 0.0
	_duration = float(payload.get("duration", player.inspect_duration))
	player.velocity = Vector2.ZERO


func physics_update(delta: float) -> void:
	_elapsed += delta
	player.apply_gravity(delta)
	player.apply_horizontal_movement(delta, 0.0, player.walk_speed)
	player.move_and_slide()
	if _elapsed >= _duration:
		machine.transition_to(PlayerController.STATE_IDLE)
