class_name CircuitPuzzleDefinition
extends Resource

## Bir pano bulmacasinin tam tanimi.
##
## DEGISMEZ: bu kaynak runtime'a yalnizca PuzzleService uzerinden ve validator PASS
## verdikten sonra ulasir (.claude/rules/puzzle-safety.md).

@export var id: StringName = &""
@export var width: int = 3
@export var height: int = 3
## Satir-oncelikli (row-major) tile dizisi; boyutu width * height olmalidir.
@export var tiles: Array[CircuitTile] = []

@export_group("Metadata")
@export var difficulty_id: StringName = &"vardiya"
@export var seed_value: int = 0
## true = generator uretti, false = authored (boss/golden fixture).
@export var is_seeded: bool = false
@export var difficulty_score: float = 0.0
## Panonun besledigi ana dunya sistemi.
@export var world_system_id: StringName = &""


func tile_count() -> int:
	return width * height


func index_of(x: int, y: int) -> int:
	return y * width + x


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height


func get_tile(x: int, y: int) -> CircuitTile:
	if not in_bounds(x, y):
		return null
	var index := index_of(x, y)
	return tiles[index] if index < tiles.size() else null


func has_consistent_dimensions() -> bool:
	return width > 0 and height > 0 and tiles.size() == tile_count()


func tiles_of_type(type: CircuitTile.TileType) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in height:
		for x in width:
			var tile := get_tile(x, y)
			if tile != null and tile.type == type:
				found.append(Vector2i(x, y))
	return found


func interactive_tile_count() -> int:
	var count := 0
	for tile in tiles:
		if tile != null and tile.is_interactive():
			count += 1
	return count


## Guncel durumu canonical cozume ayarlar. Validator ve testler kullanir.
func apply_canonical_solution() -> void:
	for tile in tiles:
		if tile == null:
			continue
		tile.orientation = tile.solution_orientation
		tile.switch_closed = tile.solution_switch_closed


## Canonical cozume ulasmak icin gereken minimum aksiyon sayisi (ust sinir).
func actions_to_canonical_solution() -> int:
	var actions := 0
	for tile in tiles:
		if tile == null or not tile.is_interactive():
			continue
		var rotation_delta := posmod(tile.solution_orientation - tile.orientation, 4)
		actions += rotation_delta
		if tile.type == CircuitTile.TileType.SWITCH and tile.switch_closed != tile.solution_switch_closed:
			actions += 1
	return actions


## Topolojinin (durumdan bagimsiz) kimligi. Round-trip testi bunun degismedigini kanitlar.
func topology_hash() -> String:
	var parts: PackedStringArray = ["%dx%d" % [width, height]]
	for tile in tiles:
		if tile == null:
			parts.append("null")
			continue
		# charge_ticks authored topoloji verisidir: kaybolursa pano baska bir panodur.
		# Hash'e dahil olmazsa round-trip testi bu kaybi GORMEZ.
		parts.append("%d/%d/%d/%d/%s" % [
			int(tile.type),
			tile.connection_mask,
			posmod(tile.solution_orientation, 4),
			tile.charge_ticks,
			String(tile.target_system_id),
		])
	return "|".join(parts).sha256_text()


## Topoloji + guncel durumun kimligi.
func graph_hash() -> String:
	var parts: PackedStringArray = [topology_hash()]
	for tile in tiles:
		parts.append(tile.state_signature() if tile != null else "null")
	return "|".join(parts).sha256_text()


func duplicate_definition() -> CircuitPuzzleDefinition:
	var copy := CircuitPuzzleDefinition.new()
	copy.id = id
	copy.width = width
	copy.height = height
	copy.difficulty_id = difficulty_id
	copy.seed_value = seed_value
	copy.is_seeded = is_seeded
	copy.difficulty_score = difficulty_score
	copy.world_system_id = world_system_id
	var copied_tiles: Array[CircuitTile] = []
	for tile in tiles:
		copied_tiles.append(tile.duplicate_tile() if tile != null else null)
	copy.tiles = copied_tiles
	return copy
