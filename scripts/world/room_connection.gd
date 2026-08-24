class_name RoomConnection
extends Resource

## Iki oda arasindaki authored baglanti. Softlock testinin girdi grafigidir.

enum Kind { WALK, DOOR, CLIMB, ELEVATOR, CRAWL }

@export var from_room_id: StringName = &""
@export var to_room_id: StringName = &""
@export var kind: Kind = Kind.WALK
## Bos = serbest gecis. Bkz. WorldState.evaluate_condition().
@export var gate_condition: String = ""
@export var bidirectional: bool = true
## Doluysa bu baglanti yalnizca o karakterin yetenegiyle acilir.
## KURAL: character_only bir baglanti asla TEK zorunlu rota olamaz.
@export var character_only: StringName = &""
## Bu baglantiyi saglayan interactable'in id'si (kapi/asansor).
@export var interact_id: StringName = &""


func kind_name() -> String:
	return Kind.keys()[kind]
