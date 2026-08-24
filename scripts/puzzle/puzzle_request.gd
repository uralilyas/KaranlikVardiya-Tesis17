class_name PuzzleRequest
extends RefCounted

## PuzzleService'ten pano istemek icin kullanilan parametre nesnesi.

## Authored pano yolu (`data/puzzles/...`). Doluysa generator kullanilmaz.
var authored_path: String = ""
var puzzle_id: StringName = &""
var difficulty_id: StringName = &"vardiya"
var seed_value: int = 0
var width: int = 3
var height: int = 3
var world_system_id: StringName = &""
## Zorluk bandi: minimum_actions bu araligin disinda kalirsa seed reddedilir.
var min_actions: int = 1
var max_actions: int = 64


static func authored(path: String, world_system_id: StringName = &"") -> PuzzleRequest:
	var request := PuzzleRequest.new()
	request.authored_path = path
	request.world_system_id = world_system_id
	return request


static func seeded(seed_value: int, difficulty_id: StringName = &"vardiya") -> PuzzleRequest:
	var request := PuzzleRequest.new()
	request.seed_value = seed_value
	request.difficulty_id = difficulty_id
	return request
