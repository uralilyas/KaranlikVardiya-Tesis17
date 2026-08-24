class_name PlayerState
extends RefCounted

## Player state machine'inin tek state sozlesmesi.
## Alt siniflar `scripts/player/states/` altinda yasar.

var id: StringName = &"state"
var player: PlayerController = null
var machine: PlayerStateMachine = null


func setup(owner_player: PlayerController, owner_machine: PlayerStateMachine) -> void:
	player = owner_player
	machine = owner_machine


func enter(_payload: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


## Locomotion state'leri oyuncunun serbestce hareket edebildigi state'lerdir.
## Cinematic/disabled state'ler false doner.
func is_locomotion() -> bool:
	return false
