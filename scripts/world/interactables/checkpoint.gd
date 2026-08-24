class_name Checkpoint
extends Interactable

## Guvenli bakim noktasi. Oyuncu girdiginde checkpoint kaydeder — etkileşim tusu gerekmez.

signal checkpoint_reached(room_id: StringName)

@export var room_id: StringName = &""

var _armed: bool = true


func _ready() -> void:
	super()
	# Checkpoint oyuncunun GOVDESINI izler; bu yuzden monitoring acik ve maske oyuncu katmani.
	collision_layer = 4
	collision_mask = 2
	monitoring = true
	body_entered.connect(_on_body_entered)


func can_interact(_actor: Node) -> bool:
	return false


func placeholder_color() -> Color:
	return PlaceholderVisual.COLOR_OPEN


func _on_body_entered(body: Node2D) -> void:
	if not _armed or not (body is PlayerController):
		return
	_armed = false
	GameState.save_checkpoint(room_id, body.global_position)
	AudioManager.play_event(&"checkpoint")
	checkpoint_reached.emit(room_id)


func rearm() -> void:
	_armed = true
