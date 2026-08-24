class_name Lever
extends Interactable

## Servis kaldiraci: bir dunya flag'ini set eder. Kapi/gate acmanin en basit yolu.

signal pulled()

@export var flag_id: StringName = &""
@export var one_shot: bool = true

var _pulled: bool = false


func can_interact(_actor: Node) -> bool:
	return not (_pulled and one_shot)


func interact(actor: Node) -> void:
	if _pulled and one_shot:
		return
	_pulled = true
	if not flag_id.is_empty():
		GameState.world_state.set_flag(flag_id, true)
	AudioManager.play_event(&"lever_pull")
	if actor is PlayerController:
		(actor as PlayerController).start_inspect(self)
	pulled.emit()
	interacted.emit(actor)
	state_changed.emit()


func is_pulled() -> bool:
	return _pulled
