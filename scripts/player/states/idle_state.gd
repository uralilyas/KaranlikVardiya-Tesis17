extends PlayerState

## Duran, nefes alan Asya. Tum locomotion gecislerinin merkezi.


func _init() -> void:
	id = PlayerController.STATE_IDLE


func is_locomotion() -> bool:
	return true


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.apply_horizontal_movement(delta, 0.0, player.walk_speed)
	player.move_and_slide()

	if LocomotionTransitions.try_climb(player, machine) or LocomotionTransitions.try_interact(player):
		return

	var axis := player.input.get_move_axis()
	if not is_zero_approx(axis):
		machine.transition_to(
			PlayerController.STATE_FAST_WALK if player.input.is_run_held() else PlayerController.STATE_WALK
		)
