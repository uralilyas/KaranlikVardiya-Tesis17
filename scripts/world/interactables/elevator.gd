class_name Elevator
extends Interactable

## Servis asansoru. Enerjisi yoksa cagri kabul etmez.
##
## Duraklar authored veridir (`top_stop_offset`); gorselden turetilmez. Yolculuk
## PlayerController'in ElevatorRide state'i tarafindan yurutulur — teleport degildir.

signal ride_requested(elevator_id: StringName, target_position: Vector2)

const PROMPT_UNPOWERED := "Enerji yok"

## Alt duraga gore ust duragin yerel ofseti.
@export var top_stop_offset: Vector2 = Vector2(0.0, -720.0)
## Asansorun besleyen dunya sistemi; gate_condition bunu kontrol eder.
@export var system_id: StringName = &""

var _at_top: bool = false


func placeholder_color() -> Color:
	return PlaceholderVisual.COLOR_VERTICAL


func is_at_top() -> bool:
	return _at_top


func current_prompt() -> String:
	return prompt_text if is_gate_open() else PROMPT_UNPOWERED


func interact(actor: Node) -> void:
	if not is_gate_open():
		AudioManager.play_event(&"elevator_unpowered")
		interacted.emit(actor)
		return

	var target := global_position + (Vector2.ZERO if _at_top else top_stop_offset)
	_at_top = not _at_top
	ride_requested.emit(interact_id, target)
	if actor is PlayerController:
		(actor as PlayerController).start_elevator_ride(interact_id, target)
	interacted.emit(actor)
	state_changed.emit()


## Checkpoint'ten yukleme sonrasi kabin konumunu geri kurar.
func set_at_top(value: bool) -> void:
	_at_top = value
