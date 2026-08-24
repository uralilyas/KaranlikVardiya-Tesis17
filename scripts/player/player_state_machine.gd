class_name PlayerStateMachine
extends RefCounted

## Basit, tahsissiz (allocation-free) state machine. State'ler bir kez kurulur, tekrar kullanilir.

signal state_changed(from_id: StringName, to_id: StringName)

var current: PlayerState = null

var _states: Dictionary = {}


func register(state: PlayerState) -> void:
	_states[state.id] = state


func has_state(state_id: StringName) -> bool:
	return _states.has(state_id)


func get_state(state_id: StringName) -> PlayerState:
	return _states.get(state_id, null)


func get_current_id() -> StringName:
	return current.id if current != null else &""


func transition_to(state_id: StringName, payload: Dictionary = {}) -> void:
	if not _states.has(state_id):
		push_error("PlayerStateMachine: bilinmeyen state '%s'" % state_id)
		return
	var next: PlayerState = _states[state_id]
	if next == current:
		return
	var from_id := get_current_id()
	if current != null:
		current.exit()
	current = next
	current.enter(payload)
	state_changed.emit(from_id, state_id)


func physics_update(delta: float) -> void:
	if current != null:
		current.physics_update(delta)


## Referans dongusunu kirar (state -> machine -> state). Player agactan cikarken cagirir.
func clear() -> void:
	for state_id in _states:
		(_states[state_id] as PlayerState).setup(null, null)
	_states.clear()
	current = null
