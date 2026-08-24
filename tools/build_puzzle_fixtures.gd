extends SceneTree

## Puzzle kalite kapisi icin golden fixture'lari uretir.
##
##     godot --headless --path . -s tools/build_puzzle_fixtures.gd
##
## Uc fixture: kapidan GECMESI gereken bir pano ve gecmemesi gereken iki pano.
## Kapinin gercekten kapali oldugunu kanitlamak icin negatif ornekler sarttir.

const FIXTURE_DIR := "res://data/puzzles/fixtures"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(FIXTURE_DIR)
	_save(_build_valid(), "%s/puzzle_gate_valid.tres" % FIXTURE_DIR)
	_save(_build_unsolvable(), "%s/puzzle_gate_unsolvable.tres" % FIXTURE_DIR)
	_save(_build_shorted(), "%s/puzzle_gate_shorted.tres" % FIXTURE_DIR)
	print("Puzzle fixture'lari uretildi: %s" % FIXTURE_DIR)
	quit(0)


## GECERLI: SOURCE — WIRE — TARGET. Orta kablo yanlis yonde basliyor, tek rotasyonla cozuluyor.
func _build_valid() -> CircuitPuzzleDefinition:
	var puzzle := CircuitPuzzleDefinition.new()
	puzzle.id = &"puzzle_gate_valid"
	puzzle.width = 3
	puzzle.height = 1
	puzzle.difficulty_id = &"vardiya"
	puzzle.world_system_id = &"elevator_a"
	puzzle.tiles = [
		_tile(CircuitTile.TileType.SOURCE, CircuitTile.DIR_EAST, 0, 0),
		_tile(CircuitTile.TileType.WIRE, CircuitTile.DIR_EAST | CircuitTile.DIR_WEST, 1, 0),
		_tile(CircuitTile.TileType.TARGET, CircuitTile.DIR_WEST, 0, 0),
	]
	return puzzle


## GECERSIZ: hedefin baglantisi kuzeye bakiyor, hicbir durumda beslenemiyor.
## Validator "canonical_solution_does_not_solve" ile reddetmelidir.
func _build_unsolvable() -> CircuitPuzzleDefinition:
	var puzzle := CircuitPuzzleDefinition.new()
	puzzle.id = &"puzzle_gate_unsolvable"
	puzzle.width = 3
	puzzle.height = 1
	puzzle.tiles = [
		_tile(CircuitTile.TileType.SOURCE, CircuitTile.DIR_EAST, 0, 0),
		_tile(CircuitTile.TileType.WIRE, CircuitTile.DIR_EAST | CircuitTile.DIR_WEST, 0, 0),
		_tile(CircuitTile.TileType.TARGET, CircuitTile.DIR_NORTH, 0, 0),
	]
	return puzzle


## GECERSIZ: baslangicta enerji ground'a ulasiyor — kisa devre.
func _build_shorted() -> CircuitPuzzleDefinition:
	var puzzle := CircuitPuzzleDefinition.new()
	puzzle.id = &"puzzle_gate_shorted"
	puzzle.width = 3
	puzzle.height = 2
	puzzle.tiles = [
		_tile(CircuitTile.TileType.SOURCE, CircuitTile.DIR_EAST, 0, 0),
		_tile(CircuitTile.TileType.WIRE, CircuitTile.DIR_EAST | CircuitTile.DIR_WEST, 0, 0),
		_tile(CircuitTile.TileType.GROUND, CircuitTile.DIR_WEST, 0, 0),
		_tile(CircuitTile.TileType.EMPTY, 0, 0, 0),
		_tile(CircuitTile.TileType.EMPTY, 0, 0, 0),
		_tile(CircuitTile.TileType.TARGET, CircuitTile.DIR_NORTH, 0, 0),
	]
	return puzzle


func _tile(
	type: CircuitTile.TileType, mask: int, orientation: int, solution_orientation: int
) -> CircuitTile:
	var tile := CircuitTile.new()
	tile.type = type
	tile.connection_mask = mask
	tile.orientation = orientation
	tile.solution_orientation = solution_orientation
	tile.switch_closed = true
	tile.solution_switch_closed = true
	return tile


func _save(resource: Resource, path: String) -> void:
	var error := ResourceSaver.save(resource, path, ResourceSaver.FLAG_CHANGE_PATH)
	if error != OK:
		push_error("build_puzzle_fixtures: kaydedilemedi %s (%s)" % [path, error_string(error)])
		quit(1)
