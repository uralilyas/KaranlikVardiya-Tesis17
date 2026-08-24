class_name ScriptedInput
extends PlayerInput

## Testler ve scripted sahneler icin deterministik girdi kaynagi.
##
## `move_axis` / `vertical_axis` / `run_held` surekli degerlerdir.
## `press_interact()` tek bir "just pressed" darbesi kuyruklar; darbe bir fizik adimi sonra tukenir.

var move_axis: float = 0.0
var vertical_axis: float = 0.0
var run_held: bool = false

var _interact_pulse: bool = false
var _cancel_pulse: bool = false
var _interact_consumed: bool = false
var _cancel_consumed: bool = false


func get_move_axis() -> float:
	return move_axis


func get_vertical_axis() -> float:
	return vertical_axis


func is_run_held() -> bool:
	return run_held


func is_interact_just_pressed() -> bool:
	if _interact_pulse:
		_interact_consumed = true
		return true
	return false


func is_cancel_just_pressed() -> bool:
	if _cancel_pulse:
		_cancel_consumed = true
		return true
	return false


func poll(_delta: float) -> void:
	if _interact_consumed:
		_interact_pulse = false
		_interact_consumed = false
	if _cancel_consumed:
		_cancel_pulse = false
		_cancel_consumed = false


func press_interact() -> void:
	_interact_pulse = true
	_interact_consumed = false


func press_cancel() -> void:
	_cancel_pulse = true
	_cancel_consumed = false


func release_all() -> void:
	move_axis = 0.0
	vertical_axis = 0.0
	run_held = false
	_interact_pulse = false
	_cancel_pulse = false
