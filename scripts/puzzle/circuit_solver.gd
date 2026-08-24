class_name CircuitSolver
extends RefCounted

## Panonun GUNCEL durumunu gercek enerji propagasyonu ile cozer.
##
## Faz 1 kapsami: EMPTY, WIRE, SOURCE, TARGET, SWITCH, DIODE, GROUND.
## Faz 2 kapsami: RELAY, FUSE, CAPACITOR (kontrol hatti, sarj gecikmesi, hata korumasi).
##
## Desteklenmeyen bir tile ile karsilasirsa sessizce tahmin YAPMAZ; hucreyi
## `unsupported_tiles` icine koyar ve sonuc "cozulmemis" sayilir. Boylece validator
## dogrulayamadigi bir panoyu asla PASS edemez.

const SUPPORTED_TYPES: Array[CircuitTile.TileType] = [
	CircuitTile.TileType.EMPTY,
	CircuitTile.TileType.WIRE,
	CircuitTile.TileType.SOURCE,
	CircuitTile.TileType.TARGET,
	CircuitTile.TileType.SWITCH,
	CircuitTile.TileType.DIODE,
	CircuitTile.TileType.GROUND,
]

const DIRECTIONS: Array[int] = [
	CircuitTile.DIR_NORTH,
	CircuitTile.DIR_EAST,
	CircuitTile.DIR_SOUTH,
	CircuitTile.DIR_WEST,
]


static func is_type_supported(type: CircuitTile.TileType) -> bool:
	return SUPPORTED_TYPES.has(type)


## Enerjiyi kaynaklardan yayar ve sonucu dondurur.
static func solve(definition: CircuitPuzzleDefinition) -> CircuitSolveState:
	var state := CircuitSolveState.new()
	if definition == null or not definition.has_consistent_dimensions():
		return state

	for y in definition.height:
		for x in definition.width:
			var tile := definition.get_tile(x, y)
			if tile != null and not is_type_supported(tile.type):
				state.unsupported_tiles.append(Vector2i(x, y))

	var frontier: Array[Vector2i] = []
	for cell in definition.tiles_of_type(CircuitTile.TileType.SOURCE):
		state.energized[cell] = true
		frontier.append(cell)

	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		var tile := definition.get_tile(cell.x, cell.y)
		if tile == null:
			continue
		var mask := tile.effective_mask()
		for direction in DIRECTIONS:
			if mask & direction == 0:
				continue
			if not _can_leave(tile, direction):
				continue
			var offset := CircuitTile.direction_to_offset(direction)
			var neighbour_cell := Vector2i(cell.x + offset.x, cell.y + offset.y)
			if not definition.in_bounds(neighbour_cell.x, neighbour_cell.y):
				continue
			if state.energized.has(neighbour_cell):
				continue
			var neighbour := definition.get_tile(neighbour_cell.x, neighbour_cell.y)
			if neighbour == null:
				continue
			var entry_direction := CircuitTile.opposite_direction(direction)
			if neighbour.effective_mask() & entry_direction == 0:
				continue
			if not _can_enter(neighbour, entry_direction):
				continue
			state.energized[neighbour_cell] = true
			frontier.append(neighbour_cell)

	for cell in definition.tiles_of_type(CircuitTile.TileType.TARGET):
		if state.energized.has(cell):
			state.energized_targets.append(cell)
		else:
			state.unpowered_targets.append(cell)

	for cell in definition.tiles_of_type(CircuitTile.TileType.GROUND):
		if state.energized.has(cell):
			state.shorted_grounds.append(cell)

	return state


## Diyot yalnizca ok yonunden enerji CIKARIR.
static func _can_leave(tile: CircuitTile, direction: int) -> bool:
	if tile.type != CircuitTile.TileType.DIODE:
		return true
	return tile.diode_output_direction() == direction


## Diyot yalnizca ok yonunun TERSINDEN enerji ALIR.
static func _can_enter(tile: CircuitTile, entry_direction: int) -> bool:
	if tile.type != CircuitTile.TileType.DIODE:
		return true
	return CircuitTile.opposite_direction(tile.diode_output_direction()) == entry_direction
