extends PlayerState

## Merdiven / servis safti tirmanisi.
##
## Tirmanirken yatay hareket kilitlidir ve dunya collision'i kapalidir: saft kat dosemesinden
## gecer. Yatay kilit sayesinde oyuncu asla duvarin icinde birakilamaz.
##
## Oyuncu sutunun disina cikamaz; uca dayanip ayni yone basmaya devam ederse INER
## (dismount) ve mandal devreye girer. Bu olmadan, ucta "cik - dus - tekrar tutun"
## dongusu olusur ve oyuncu merdivenden hic ayrilamaz.

## Ucta sayilmak icin gereken yakinlik.
const EDGE_EPSILON := 1.0


func _init() -> void:
	id = PlayerController.STATE_CLIMB


func is_locomotion() -> bool:
	return true


func enter(_payload: Dictionary = {}) -> void:
	player.velocity = Vector2.ZERO
	player.set_world_collision_enabled(false)


func exit() -> void:
	player.set_world_collision_enabled(true)


func physics_update(_delta: float) -> void:
	if not player.can_climb():
		machine.transition_to(PlayerController.STATE_IDLE)
		return

	var vertical := player.input.get_vertical_axis()
	player.velocity = Vector2(0.0, -vertical * player.climb_speed)
	player.move_and_slide()

	var span := player.get_climb_span()
	var clamped_y := clampf(player.global_position.y, span.x, span.y)
	var was_clamped := not is_equal_approx(clamped_y, player.global_position.y)
	player.global_position.y = clamped_y

	# Sutunun ucundayken ayni yone basmaya devam etmek "in" demektir.
	var at_top := absf(clamped_y - span.x) <= EDGE_EPSILON
	var at_bottom := absf(clamped_y - span.y) <= EDGE_EPSILON
	if (at_top and vertical > 0.0) or (at_bottom and vertical < 0.0):
		if was_clamped:
			player.velocity = Vector2.ZERO
			player.latch_climb()
			machine.transition_to(PlayerController.STATE_IDLE)
			return

	LocomotionTransitions.try_interact(player)
