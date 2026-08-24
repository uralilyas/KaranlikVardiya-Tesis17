class_name RoomEntry
extends Resource

## Bir odanin level icindeki yerlesimi.

@export var room: RoomDefinition = null
## Odanin sol-ust kosesinin dunya konumu.
@export var world_offset: Vector2 = Vector2.ZERO
## Opsiyonel authored oda sahnesi. Bos ise RoomBase.tscn kullanilir (Faz 1 varsayilani).
@export var scene: PackedScene = null


func get_id() -> StringName:
	return room.id if room != null else &""


func world_bounds() -> Rect2:
	if room == null:
		return Rect2()
	return Rect2(world_offset, room.size)
