extends PlayerState

## Hizli saha yuruyusu — panik kosusu degil.


func _init() -> void:
	id = PlayerController.STATE_FAST_WALK


func is_locomotion() -> bool:
	return true


func physics_update(delta: float) -> void:
	var axis := player.input.get_move_axis()
	player.apply_gravity(delta)
	player.apply_horizontal_movement(delta, axis, player.fast_walk_speed)
	player.move_and_slide()

	if LocomotionTransitions.try_climb(player, machine) or LocomotionTransitions.try_interact(player):
		return

	if is_zero_approx(axis):
		machine.transition_to(PlayerController.STATE_IDLE)
	elif not player.input.is_run_held():
		machine.transition_to(PlayerController.STATE_WALK)
