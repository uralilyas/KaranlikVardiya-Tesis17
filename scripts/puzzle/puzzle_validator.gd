class_name PuzzleValidator
extends RefCounted

## Cozulebilirlik kalite kapisi.
##
## Bir pano oyuncuya gorunmeden ONCE buradan gecer. FAIL eden seed discard edilir;
## "runtime'da belki cozulur" yaklasimi YASAKTIR (.claude/rules/puzzle-safety.md).

## Cozum aramasinda ziyaret edilecek maksimum durum. Butce dolarsa validator
## TAHMIN YAPMAZ: minimum_actions'i canonical ust siniri olarak isaretler.
const DEFAULT_SEARCH_BUDGET := 200000

var search_budget: int = DEFAULT_SEARCH_BUDGET


func validate(definition: CircuitPuzzleDefinition) -> PuzzleValidationResult:
	if definition == null:
		return PuzzleValidationResult.failure("definition_null")
	if not definition.has_consistent_dimensions():
		return PuzzleValidationResult.failure("inconsistent_dimensions")

	# --- 1. topoloji kontrolleri ---
	for tile in definition.tiles:
		if tile == null:
			return PuzzleValidationResult.failure("null_tile")
		if not CircuitSolver.is_type_supported(tile.type):
			return PuzzleValidationResult.failure("unsupported_tile:%s" % CircuitTile.type_name(tile.type))
		if tile.connection_mask < 0 or tile.connection_mask > CircuitTile.ALL_DIRECTIONS:
			return PuzzleValidationResult.failure("invalid_connection_mask")

	var sources := definition.tiles_of_type(CircuitTile.TileType.SOURCE)
	var targets := definition.tiles_of_type(CircuitTile.TileType.TARGET)
	if sources.is_empty():
		return PuzzleValidationResult.failure("no_source")
	if targets.is_empty():
		return PuzzleValidationResult.failure("no_target")

	var result := PuzzleValidationResult.new()

	# --- 2. baslangic durumu guvenlik kontrolleri ---
	var initial := CircuitSolver.solve(definition)
	result.starts_in_short_circuit = initial.is_short_circuit()
	result.starts_solved = initial.is_solved()

	# Simulasyon butce icinde kararli hale gelmediyse sonuc guvenilmezdir. Dogrulanamayan
	# bir panoyu "muhtemelen calisir" diye gecirmek yasaktir.
	if initial.unstable:
		result.reason = "unstable_simulation"
		return result
	if result.starts_in_short_circuit:
		result.reason = "starts_in_short_circuit"
		return result
	# Oyuncu hicbir sey yapmadan sigorta atmasi haksizliktir: pano zaten arizali basliyor.
	if initial.has_blown_fuse():
		result.reason = "starts_with_blown_fuse"
		return result
	if result.starts_solved:
		result.reason = "starts_solved"
		return result

	# --- 3. cozum var mi? canonical cozum GERCEKTEN cozuyor mu? ---
	var probe := definition.duplicate_definition()
	probe.apply_canonical_solution()
	var solved_state := CircuitSolver.solve(probe)
	if solved_state.unstable:
		result.reason = "unstable_simulation"
		return result
	if not solved_state.is_solved():
		result.reason = "canonical_solution_does_not_solve"
		return result
	result.targets_reachable = true
	result.solution_count = 1

	# --- 4. minimum aksiyon: sinirli genislik-oncelikli arama ---
	var search := _search_minimum_actions(definition)
	result.searched_states = int(search["visited"])
	if bool(search["exact"]):
		result.minimum_actions = int(search["actions"])
		result.minimum_actions_exact = true
		result.solution_count = maxi(1, int(search["solutions"]))
	else:
		# Butce doldu: canonical cozumun aksiyon sayisi dogrulanmis bir UST SINIRDIR.
		result.minimum_actions = definition.actions_to_canonical_solution()
		result.minimum_actions_exact = false

	result.dependency_depth = _dependency_depth(solved_state)
	result.valid = true
	result.reason = "ok"
	return result


## Aksiyon uzayinda BFS: her aksiyon bir tile rotasyonu veya anahtar degisimidir.
## Butce dolarsa {"exact": false} doner — tahmin uretmez.
func _search_minimum_actions(definition: CircuitPuzzleDefinition) -> Dictionary:
	var working := definition.duplicate_definition()
	var interactive: Array[int] = []
	for index in working.tiles.size():
		if working.tiles[index].is_interactive():
			interactive.append(index)

	if interactive.is_empty():
		return {"exact": true, "actions": 0, "visited": 0, "solutions": 0}

	var start_key := _state_key(working, interactive)
	var visited: Dictionary = {start_key: true}
	var queue: Array = [[start_key, 0]]
	var head := 0
	var solutions_at_best := 0
	var best_actions := -1

	while head < queue.size():
		if visited.size() > search_budget:
			return {"exact": false, "actions": 0, "visited": visited.size(), "solutions": 0}
		var node: Array = queue[head]
		head += 1
		var key: String = node[0]
		var depth: int = node[1]

		if best_actions >= 0 and depth > best_actions:
			break

		_apply_state_key(working, interactive, key)
		if CircuitSolver.solve(working).is_solved():
			if best_actions < 0:
				best_actions = depth
			if depth == best_actions:
				solutions_at_best += 1
			continue

		for slot in interactive.size():
			var index: int = interactive[slot]
			var tile: CircuitTile = working.tiles[index]
			var neighbours: Array[String] = []

			_apply_state_key(working, interactive, key)
			tile.orientation = posmod(tile.orientation + 1, 4)
			neighbours.append(_state_key(working, interactive))

			if tile.type == CircuitTile.TileType.SWITCH:
				_apply_state_key(working, interactive, key)
				tile.switch_closed = not tile.switch_closed
				neighbours.append(_state_key(working, interactive))

			for neighbour_key in neighbours:
				if visited.has(neighbour_key):
					continue
				visited[neighbour_key] = true
				queue.append([neighbour_key, depth + 1])

	if best_actions < 0:
		# Arama tukendi ve cozum bulunamadi. Canonical cozum PASS ettigi icin buraya
		# normalde gelinmez; gelinirse tanim tutarsizdir.
		return {"exact": false, "actions": 0, "visited": visited.size(), "solutions": 0}
	return {
		"exact": true,
		"actions": best_actions,
		"visited": visited.size(),
		"solutions": solutions_at_best,
	}


func _state_key(definition: CircuitPuzzleDefinition, interactive: Array[int]) -> String:
	var parts := PackedStringArray()
	for index in interactive:
		var tile: CircuitTile = definition.tiles[index]
		parts.append("%d%d" % [posmod(tile.orientation, 4), int(tile.switch_closed)])
	return "".join(parts)


func _apply_state_key(definition: CircuitPuzzleDefinition, interactive: Array[int], key: String) -> void:
	for slot in interactive.size():
		var tile: CircuitTile = definition.tiles[interactive[slot]]
		tile.orientation = int(key.substr(slot * 2, 1))
		tile.switch_closed = key.substr(slot * 2 + 1, 1) == "1"


## Bagimlilik derinligi = cozumun kararli hale gelmesi icin gereken simulasyon adimi.
##
## Bu mesafe degil, KADEME sayisidir: her role kontrol zinciri ve her kondansator sarji
## bir adim ekler. Duz kablo panosu 2, role arkasindaki hedef daha fazla verir. Zorluk
## skorlayici tam da bunu olcmek ister.
func _dependency_depth(solved_state: CircuitSolveState) -> int:
	return solved_state.ticks_used
