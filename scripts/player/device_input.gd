class_name DeviceInput
extends PlayerInput

## Gercek cihaz girdisi. `Input` singleton'ina erisen TEK gameplay sinifi budur.

func get_move_axis() -> float:
	return Input.get_axis(&"move_left", &"move_right")


func get_vertical_axis() -> float:
	return Input.get_axis(&"move_down", &"move_up")


func is_run_held() -> bool:
	return Input.is_action_pressed(&"run")


func is_interact_just_pressed() -> bool:
	return Input.is_action_just_pressed(&"interact")


func is_cancel_just_pressed() -> bool:
	return Input.is_action_just_pressed(&"cancel")
