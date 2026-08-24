class_name LocomotionTransitions
extends RefCounted

## Tum locomotion state'lerinin paylastigi gecis kurallari.
## Tek yerde durur ki idle/walk/fast_walk arasinda davranis ayrismasin.


## Merdiven/saft uzerindeyken dikey girdi tirmanmayi baslatir.
static func try_climb(player: PlayerController, machine: PlayerStateMachine) -> bool:
	if not player.is_climb_available():
		return false
	if is_zero_approx(player.input.get_vertical_axis()):
		return false
	machine.transition_to(PlayerController.STATE_CLIMB)
	return true


## Etkileşim tusu: menzildeki en uygun interactable'i tetikler.
## Interactable'in kendisi oyuncuyu hangi state'e sokacagina karar verir.
static func try_interact(player: PlayerController) -> bool:
	if not player.input.is_interact_just_pressed():
		return false
	var target := player.interaction_detector.get_current_target()
	if target == null:
		return false
	target.interact(player)
	return true
