class_name DifficultyScorer
extends RefCounted

## Zorluk skoru: minimum cozum rotasyonu, branch sayisi, ozel tile kombinasyonu ve
## dependency depth uzerinden (docs/PUZZLE_SPEC.md §3.6).
##
## Faz 1: temel agirlikli formul calisir. Faz 2'de role/kondansator/sigorta agirliklari
## gercek corpus verisiyle kalibre edilecek.

const WEIGHT_ACTIONS := 1.0
const WEIGHT_BRANCHES := 1.5
const WEIGHT_SPECIAL := 4.0
const WEIGHT_DEPENDENCY := 2.0

## Zorluk bandlari: id -> [alt sinir, ust sinir] skor.
const DIFFICULTY_BANDS: Dictionary = {
	&"vardiya": [0.0, 25.0],
	&"teknik": [15.0, 45.0],
	&"usta": [35.0, 75.0],
	&"muhendis": [60.0, 110.0],
	&"karartma": [80.0, 140.0],
	&"protokol_zero": [110.0, 999.0],
}


func score(definition: CircuitPuzzleDefinition, result: PuzzleValidationResult) -> float:
	if definition == null or result == null:
		return 0.0
	var branches := _count_branches(definition)
	var special := _count_special(definition)
	return (
		WEIGHT_ACTIONS * float(result.minimum_actions)
		+ WEIGHT_BRANCHES * float(branches)
		+ WEIGHT_SPECIAL * float(special)
		+ WEIGHT_DEPENDENCY * float(result.dependency_depth)
	)


## Skor, istenen zorluk bandinin icinde mi?
func is_within_band(difficulty_id: StringName, value: float) -> bool:
	if not DIFFICULTY_BANDS.has(difficulty_id):
		return true
	var band: Array = DIFFICULTY_BANDS[difficulty_id]
	return value >= float(band[0]) and value <= float(band[1])


## Uc veya dort yone baglanan tile'lar dallanma uretir.
func _count_branches(definition: CircuitPuzzleDefinition) -> int:
	var branches := 0
	for tile in definition.tiles:
		if tile == null:
			continue
		var bits := 0
		for direction in [
			CircuitTile.DIR_NORTH, CircuitTile.DIR_EAST,
			CircuitTile.DIR_SOUTH, CircuitTile.DIR_WEST,
		]:
			if tile.connection_mask & direction != 0:
				bits += 1
		if bits >= 3:
			branches += 1
	return branches


func _count_special(definition: CircuitPuzzleDefinition) -> int:
	var special := 0
	for tile in definition.tiles:
		if tile == null:
			continue
		if tile.type in [
			CircuitTile.TileType.SWITCH, CircuitTile.TileType.DIODE,
			CircuitTile.TileType.RELAY, CircuitTile.TileType.FUSE,
			CircuitTile.TileType.CAPACITOR, CircuitTile.TileType.GROUND,
		]:
			special += 1
	return special
