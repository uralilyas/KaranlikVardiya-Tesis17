extends PlayerState

## Pano onarim state'i.
##
## Faz 1: onarim sabit sureli bir animasyon penceresidir ve bitiminde panoya "tamamlandi" der.
## Faz 2: bu pencere pano UI'sini acar; onarim ancak PuzzleService'ten gelen ve validator
## PASS vermis puzzle cozuldugunde tamamlanir.


func _init() -> void:
	id = PlayerController.STATE_REPAIR_PANEL


func is_locomotion() -> bool:
	return false


var _elapsed: float = 0.0
var _panel_id: StringName = &""
var _panel: Node = null


func enter(payload: Dictionary = {}) -> void:
	_elapsed = 0.0
	_panel_id = payload.get("panel_id", &"")
	_panel = payload.get("panel", null)
	player.velocity = Vector2.ZERO
	player.repair_started.emit(_panel_id)
	AudioManager.play_event(&"repair_enter")


func physics_update(delta: float) -> void:
	_elapsed += delta
	player.apply_gravity(delta)
	player.apply_horizontal_movement(delta, 0.0, player.walk_speed)
	player.move_and_slide()

	if _elapsed < player.repair_duration:
		return

	player.repair_finished.emit(_panel_id)
	if is_instance_valid(_panel) and _panel.has_method("on_repair_completed"):
		_panel.call("on_repair_completed", player)
	machine.transition_to(PlayerController.STATE_IDLE)


func exit() -> void:
	_panel = null
