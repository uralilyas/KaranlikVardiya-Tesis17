extends PlayerState

## Sok / level gecisi gibi girdi kilitli durumlar. Non-lethal: sure bitince kontrol geri gelir.


func _init() -> void:
	id = PlayerController.STATE_DISABLED


func is_locomotion() -> bool:
	return false


var _elapsed: float = 0.0
var _duration: float = 0.6
var _reason: StringName = &""


func enter(payload: Dictionary = {}) -> void:
	_elapsed = 0.0
	_duration = float(payload.get("duration", 0.6))
	_reason = payload.get("reason", &"shock")
	player.velocity = Vector2.ZERO
	AudioManager.play_event(StringName("player_disabled_%s" % _reason))


func physics_update(delta: float) -> void:
	_elapsed += delta
	player.apply_gravity(delta)
	player.apply_horizontal_movement(delta, 0.0, player.walk_speed)
	player.move_and_slide()
	# Sure 0 veya negatifse dis sistem serbest birakana kadar bekler (level gecisi).
	if _duration > 0.0 and _elapsed >= _duration:
		machine.transition_to(PlayerController.STATE_IDLE)
