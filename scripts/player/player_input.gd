class_name PlayerInput
extends RefCounted

## Oyuncu girdisi icin soyut arayuz.
##
## PlayerController `Input` singleton'ini DOGRUDAN OKUMAZ. Bunun tek nedeni traversal'in
## (walk/climb/door/elevator) headless olarak deterministik test edilebilmesidir.
## Gercek oyunda `DeviceInput`, testlerde `ScriptedInput` kullanilir.

## -1.0 (sol) .. +1.0 (sag)
func get_move_axis() -> float:
	return 0.0


## -1.0 (asagi) .. +1.0 (yukari)
func get_vertical_axis() -> float:
	return 0.0


func is_run_held() -> bool:
	return false


func is_interact_just_pressed() -> bool:
	return false


func is_cancel_just_pressed() -> bool:
	return false


## Her fizik adiminda cagrilir. ScriptedInput "just pressed" darbelerini burada tuketir.
func poll(_delta: float) -> void:
	pass
