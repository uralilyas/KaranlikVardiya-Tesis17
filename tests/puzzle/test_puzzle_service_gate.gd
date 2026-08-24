extends TestCase

## PUZZLE SAFETY KAPISI (.claude/rules/puzzle-safety.md).
##
## Bu suite tek bir seyi kanitlar: validator PASS vermeden hicbir pano runtime'a ulasamaz.
## Faz 2'de tam corpus (>=10.000 seed) buraya eklenecek; kapinin kendisi simdiden calisir.

## Enum'da karsiligi olmayan sentetik tip. Solver/validator'un "bilmedigim tile'i tahmin
## etmem" savunmasini, gelecekte eklenecek tile'lar adina canli tutar.
const UNSUPPORTED_TYPE_PROBE := 999

const AUTHORED_VALID := "res://data/puzzles/fixtures/puzzle_gate_valid.tres"
const AUTHORED_UNSOLVABLE := "res://data/puzzles/fixtures/puzzle_gate_unsolvable.tres"
const AUTHORED_SHORTED := "res://data/puzzles/fixtures/puzzle_gate_shorted.tres"


func run() -> void:
	_test_solver()
	_test_validator()
	_test_service_gate()
	_test_panel_refuses_without_validated_puzzle()
	_test_round_trip()
	_test_corpus()
	finish()


# --- solver --------------------------------------------------------------

func _test_solver() -> void:
	check("solver: enerji yayilimi")
	var puzzle := _build_line_puzzle()
	# Orta kablo yanlis yonde: hedef beslenmiyor.
	puzzle.get_tile(1, 0).orientation = 1
	var state := CircuitSolver.solve(puzzle)
	assert_false(state.is_solved(), "yanlis yonlu kablo ile pano cozulmus gorunmemeli")
	assert_equal(state.unpowered_targets.size(), 1, "hedef beslenmemis olmali")

	check("solver: dogru yonde cozum")
	puzzle.get_tile(1, 0).orientation = 0
	var solved := CircuitSolver.solve(puzzle)
	assert_true(solved.is_solved(), "dogru yonlu kablo ile pano cozulmeli")
	assert_equal(solved.energized_targets.size(), 1, "hedef beslenmis olmali")

	check("solver: kisa devre tespiti")
	var shorted := _build_shorted_puzzle()
	var short_state := CircuitSolver.solve(shorted)
	assert_true(short_state.is_short_circuit(), "ground'a ulasan enerji kisa devre olmali")
	assert_false(short_state.is_solved(), "kisa devreli pano cozulmus sayilmamali")

	check("solver: diyot yon kurali")
	var forward := _build_diode_puzzle(1)
	assert_true(CircuitSolver.solve(forward).is_solved(), "diyot ok yonunde iletmeli")
	var reverse := _build_diode_puzzle(3)
	assert_false(CircuitSolver.solve(reverse).is_solved(), "diyot ters yonde iletmemeli")

	# Faz 2'de tum temel elemanlar desteklendigi icin "desteklenmeyen tip" artik enum'da yok.
	# Savunma yolu yine de korunmali: Faz 2'nin ilerisinde yuk limiti ve sabotaj tile'lari
	# gelecek. Sentetik bir tip degeriyle bu yolu canli tutuyoruz.
	check("solver: desteklenmeyen tile tahmin edilmez")
	var with_unknown := _build_line_puzzle()
	with_unknown.get_tile(1, 0).type = UNSUPPORTED_TYPE_PROBE
	var unknown_state := CircuitSolver.solve(with_unknown)
	assert_equal(
		unknown_state.unsupported_tiles.size(), 1, "bilinmeyen tip desteklenmeyen olarak isaretlenmeli"
	)
	assert_false(unknown_state.is_solved(), "desteklenmeyen tile varken cozulmus sayilmamali")


# --- validator -----------------------------------------------------------

func _test_validator() -> void:
	var validator := PuzzleValidator.new()

	check("validator: gecerli pano")
	var valid := _build_line_puzzle()
	valid.get_tile(1, 0).orientation = 1
	var result := validator.validate(valid)
	assert_true(result.valid, "gecerli pano PASS vermeli (sebep: %s)" % result.reason)
	assert_true(result.targets_reachable, "hedefler ulasilabilir isaretlenmeli")
	assert_true(result.solution_count >= 1, "en az bir cozum bulunmali")
	assert_true(result.minimum_actions_exact, "kucuk pano icin tam arama beklenir")
	assert_equal(result.minimum_actions, 1, "tek rotasyonla cozulmeli")

	check("validator: baslangicta cozulmus pano reddedilir")
	var already_solved := _build_line_puzzle()
	var solved_result := validator.validate(already_solved)
	assert_false(solved_result.valid, "otomatik win eden pano reddedilmeli")
	assert_equal(solved_result.reason, "starts_solved", "sebep starts_solved olmali")
	assert_true(solved_result.starts_solved, "starts_solved isaretlenmeli")

	check("validator: baslangicta kisa devre reddedilir")
	var shorted := _build_shorted_puzzle()
	var short_result := validator.validate(shorted)
	assert_false(short_result.valid, "baslangicta kisa devreli pano reddedilmeli")
	assert_true(short_result.starts_in_short_circuit, "starts_in_short_circuit isaretlenmeli")

	check("validator: kaynaksiz/hedefsiz pano reddedilir")
	var no_target := _build_line_puzzle()
	no_target.get_tile(2, 0).type = CircuitTile.TileType.WIRE
	assert_equal(validator.validate(no_target).reason, "no_target", "hedefsiz pano reddedilmeli")

	check("validator: canonical cozum gercekten cozmeli")
	var lying := _build_line_puzzle()
	lying.get_tile(1, 0).orientation = 1
	lying.get_tile(1, 0).solution_orientation = 1
	var lying_result := validator.validate(lying)
	assert_false(lying_result.valid, "cozmeyen canonical cozum reddedilmeli")
	assert_equal(
		lying_result.reason, "canonical_solution_does_not_solve", "sebep yanlis: %s" % lying_result.reason
	)

	check("validator: desteklenmeyen tile reddedilir")
	var unknown := _build_line_puzzle()
	unknown.get_tile(1, 0).type = UNSUPPORTED_TYPE_PROBE
	assert_true(
		validator.validate(unknown).reason.begins_with("unsupported_tile:"),
		"desteklenmeyen tile reddedilmeli"
	)

	check("validator: tutarsiz boyut reddedilir")
	var broken := _build_line_puzzle()
	broken.width = 5
	assert_equal(
		validator.validate(broken).reason, "inconsistent_dimensions", "tutarsiz boyut reddedilmeli"
	)


# --- tek kapi ------------------------------------------------------------

func _test_service_gate() -> void:
	check("servis: gecerli authored pano gecer")
	var valid_request := PuzzleRequest.authored(AUTHORED_VALID, &"elevator_a")
	var puzzle := PuzzleService.request_puzzle(valid_request)
	assert_not_null(puzzle, "gecerli authored pano dondurulmeliydi (%s)" % PuzzleService.last_failure_reason)
	if puzzle != null:
		assert_true(puzzle.difficulty_score > 0.0, "zorluk skoru hesaplanmali")
		assert_equal(
			String(puzzle.world_system_id), "elevator_a", "istek dunya sistemi tanima yazilmali"
		)

	check("servis: cozumsuz pano REDDEDILIR")
	var unsolvable := PuzzleService.request_puzzle(PuzzleRequest.authored(AUTHORED_UNSOLVABLE))
	assert_null(unsolvable, "cozumsuz pano runtime'a verilmemeli")
	assert_false(PuzzleService.last_failure_reason.is_empty(), "red sebebi raporlanmali")

	check("servis: baslangicta kisa devreli pano REDDEDILIR")
	var shorted := PuzzleService.request_puzzle(PuzzleRequest.authored(AUTHORED_SHORTED))
	assert_null(shorted, "baslangicta kisa devreli pano runtime'a verilmemeli")

	check("servis: eksik dosya REDDEDILIR")
	var missing := PuzzleService.request_puzzle(PuzzleRequest.authored("res://data/puzzles/yok.tres"))
	assert_null(missing, "olmayan pano yolu null donmeli")

	check("servis: zorluk bandi disi pano REDDEDILIR")
	var narrow := PuzzleRequest.authored(AUTHORED_VALID)
	narrow.min_actions = 5
	narrow.max_actions = 9
	assert_null(
		PuzzleService.request_puzzle(narrow), "aksiyon bandi disindaki pano reddedilmeli"
	)
	assert_true(
		PuzzleService.last_failure_reason.begins_with("action_band"),
		"red sebebi action_band olmali: %s" % PuzzleService.last_failure_reason
	)

	check("servis: generator uygulanmadan seeded pano verilmez")
	var seeded := PuzzleService.request_puzzle(PuzzleRequest.seeded(1234, &"vardiya"))
	assert_null(seeded, "generator stub iken seeded pano uretilmemeli")
	assert_equal(
		PuzzleService.last_failure_reason, "generator_not_implemented",
		"red sebebi acikca raporlanmali: %s" % PuzzleService.last_failure_reason
	)

	check("servis: null istek")
	assert_null(PuzzleService.request_puzzle(null), "null istek null donmeli")


## Pano CIRCUIT_PUZZLE modundayken dogrulanmis puzzle yoksa ACILMAZ ve
## DIRECT_REPAIR'e DUSMEZ. Kural ihlalinin en olasi yolu budur; acikca test edilir.
func _test_panel_refuses_without_validated_puzzle() -> void:
	check("pano: dogrulanmis puzzle yoksa onarim yapmaz")
	var panel := preload("res://scenes/interactables/RepairPanel.tscn").instantiate() as RepairPanel
	panel.interact_id = &"panel_gate_probe"
	panel.target_system_id = &"probe_system"
	panel.mode = RepairPanel.PuzzleMode.CIRCUIT_PUZZLE
	panel.authored_puzzle_path = AUTHORED_UNSOLVABLE

	var refused: Array[String] = []
	panel.puzzle_refused.connect(func(_id: StringName, reason: String) -> void: refused.append(reason))
	tree.root.add_child(panel)

	panel.interact(null)
	assert_false(panel.is_repaired(), "dogrulanmamis puzzle ile pano onarilmamali")
	assert_equal(refused.size(), 1, "reddedilme sinyali yayilmali")
	assert_equal(
		int(GameState.world_state.get_system_state(&"probe_system")),
		int(WorldState.SystemState.OFFLINE),
		"reddedilen pano dunya sistemini degistirmemeli"
	)
	assert_null(panel.get_active_puzzle(), "reddedilen pano aktif puzzle tutmamali")

	check("pano: gecerli puzzle ile onarim tamamlanir")
	panel.authored_puzzle_path = AUTHORED_VALID
	panel.interact(null)
	assert_true(panel.is_repaired(), "gecerli puzzle ile pano onarilmali")
	assert_equal(
		int(GameState.world_state.get_system_state(&"probe_system")),
		int(WorldState.SystemState.RESTORED),
		"onarim dunya sistemini RESTORED yapmali"
	)

	panel.queue_free()


func _test_round_trip() -> void:
	check("round-trip: graph hash korunur")
	var original: CircuitPuzzleDefinition = load(AUTHORED_VALID)
	if not assert_not_null(original, "authored pano yuklenemedi"):
		return
	var topology_before := original.topology_hash()
	var graph_before := original.graph_hash()

	var temp_path := "user://round_trip_probe.tres"
	assert_equal(ResourceSaver.save(original, temp_path), OK, "pano kaydedilemedi")
	var reloaded: CircuitPuzzleDefinition = ResourceLoader.load(
		temp_path, "", ResourceLoader.CACHE_MODE_IGNORE
	)
	if not assert_not_null(reloaded, "kaydedilen pano geri yuklenemedi"):
		return
	assert_equal(reloaded.topology_hash(), topology_before, "topology hash degisti")
	assert_equal(reloaded.graph_hash(), graph_before, "graph hash degisti")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))

	check("round-trip: kondansator parametresi korunur")
	# charge_ticks authored veridir; save/load onu kaybederse pano sessizce baska bir
	# pano olur. Hash bunu gormek zorunda.
	var capacitor_puzzle := CircuitPuzzleDefinition.new()
	capacitor_puzzle.id = &"round_trip_capacitor"
	capacitor_puzzle.width = 3
	capacitor_puzzle.height = 1
	var capacitor := _tile(CircuitTile.TileType.CAPACITOR, CircuitTile.DIR_NORTH | CircuitTile.DIR_SOUTH, 1)
	capacitor.charge_ticks = 7
	capacitor_puzzle.tiles = [
		_tile(CircuitTile.TileType.SOURCE, CircuitTile.DIR_EAST, 0),
		capacitor,
		_tile(CircuitTile.TileType.TARGET, CircuitTile.DIR_WEST, 0),
	]
	var capacitor_path := "user://round_trip_capacitor.tres"
	assert_equal(ResourceSaver.save(capacitor_puzzle, capacitor_path), OK, "kondansator panosu kaydedilemedi")
	var capacitor_reloaded: CircuitPuzzleDefinition = ResourceLoader.load(
		capacitor_path, "", ResourceLoader.CACHE_MODE_IGNORE
	)
	if assert_not_null(capacitor_reloaded, "kondansator panosu geri yuklenemedi"):
		assert_equal(
			capacitor_reloaded.get_tile(1, 0).charge_ticks, 7, "charge_ticks round-trip'te kayboldu"
		)
		assert_equal(
			capacitor_reloaded.topology_hash(), capacitor_puzzle.topology_hash(),
			"kondansator panosunun topology hash'i degisti"
		)
	# Ayni pano farkli charge_ticks ile AYNI hash'i vermemeli.
	var altered := capacitor_puzzle.duplicate_definition()
	altered.get_tile(1, 0).charge_ticks = 3
	assert_false(
		altered.topology_hash() == capacitor_puzzle.topology_hash(),
		"charge_ticks degisimi topology hash'i degistirmeli"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(capacitor_path))

	check("round-trip: durum degisimi hash'i degistirir")
	var mutated := original.duplicate_definition()
	mutated.get_tile(1, 0).orientation = posmod(mutated.get_tile(1, 0).orientation + 1, 4)
	assert_equal(mutated.topology_hash(), topology_before, "durum degisimi topology'yi degistirmemeli")
	assert_false(mutated.graph_hash() == graph_before, "durum degisimi graph hash'i degistirmeli")


# --- fixture kurucular ---------------------------------------------------

## SOURCE — WIRE — TARGET seklinde 3x1 hat.
func _build_line_puzzle() -> CircuitPuzzleDefinition:
	var puzzle := CircuitPuzzleDefinition.new()
	puzzle.id = &"probe_line"
	puzzle.width = 3
	puzzle.height = 1
	puzzle.tiles = [
		_tile(CircuitTile.TileType.SOURCE, CircuitTile.DIR_EAST, 0),
		_tile(CircuitTile.TileType.WIRE, CircuitTile.DIR_EAST | CircuitTile.DIR_WEST, 0),
		_tile(CircuitTile.TileType.TARGET, CircuitTile.DIR_WEST, 0),
	]
	return puzzle


## SOURCE — WIRE — GROUND: enerji ground'a ulasir, kisa devre olur.
func _build_shorted_puzzle() -> CircuitPuzzleDefinition:
	var puzzle := CircuitPuzzleDefinition.new()
	puzzle.id = &"probe_short"
	puzzle.width = 3
	puzzle.height = 2
	puzzle.tiles = [
		_tile(CircuitTile.TileType.SOURCE, CircuitTile.DIR_EAST, 0),
		_tile(CircuitTile.TileType.WIRE, CircuitTile.DIR_EAST | CircuitTile.DIR_WEST, 0),
		_tile(CircuitTile.TileType.GROUND, CircuitTile.DIR_WEST, 0),
		_tile(CircuitTile.TileType.EMPTY, 0, 0),
		_tile(CircuitTile.TileType.EMPTY, 0, 0),
		_tile(CircuitTile.TileType.TARGET, CircuitTile.DIR_NORTH, 0),
	]
	return puzzle


## SOURCE — DIODE — TARGET: diyot yonu `orientation` ile verilir (0 = kuzey oku).
## Yatay hatta ok dogu olmalidir (orientation 1); orientation 3 oku batiya cevirir.
func _build_diode_puzzle(diode_orientation: int) -> CircuitPuzzleDefinition:
	var puzzle := CircuitPuzzleDefinition.new()
	puzzle.id = &"probe_diode"
	puzzle.width = 3
	puzzle.height = 1
	var diode := _tile(
		CircuitTile.TileType.DIODE, CircuitTile.DIR_NORTH | CircuitTile.DIR_SOUTH, diode_orientation
	)
	puzzle.tiles = [
		_tile(CircuitTile.TileType.SOURCE, CircuitTile.DIR_EAST, 0),
		diode,
		_tile(CircuitTile.TileType.TARGET, CircuitTile.DIR_WEST, 0),
	]
	return puzzle


func _tile(type: CircuitTile.TileType, mask: int, orientation: int) -> CircuitTile:
	var tile := CircuitTile.new()
	tile.type = type
	tile.connection_mask = mask
	tile.orientation = orientation
	tile.solution_orientation = orientation
	tile.switch_closed = true
	tile.solution_switch_closed = true
	return tile


# --- seeded corpus (Faz 2 kalite kapisi) --------------------------------

## `--corpus=N` verildiginde N seed PuzzleService'ten gecirilir.
##
## Iki AYRI sey olculur ve karistirilmaz:
##   1. GUVENLIK KAPISI — dogrulanmamis hicbir pano runtime'a ulasmadi mi? (her zaman PASS olmali)
##   2. CORPUS KAPSAMI  — kac pano gercekten uretilip dogrulandi? (Faz 2 kabul kriteri)
##
## Generator henuz stub oldugu icin kapsam 0'dir. Bu bir PASS DEGILDIR; PENDING olarak
## raporlanir. "Test yesil, demek ki corpus dogrulandi" yanilgisini onlemek sarttir.
func _test_corpus() -> void:
	if corpus_size <= 0:
		return

	check("corpus: guvenlik kapisi")
	var exposed_invalid := 0
	var validated := 0
	var validator := PuzzleValidator.new()

	for index in corpus_size:
		var request := PuzzleRequest.seeded(index, &"vardiya")
		var puzzle := PuzzleService.request_puzzle(request)
		if puzzle == null:
			continue
		validated += 1
		# Kapidan gecen HER pano bagimsiz olarak yeniden dogrulanir. Kapi kendi kendini
		# onaylamaz; ikinci bir kontrol olmadan "fail = 0" iddiasi bos olur.
		var result := validator.validate(puzzle)
		if not result.valid \
				or result.starts_in_short_circuit \
				or result.starts_solved \
				or result.minimum_actions < request.min_actions \
				or result.minimum_actions > request.max_actions:
			exposed_invalid += 1
			if exposed_invalid <= 5:
				fail("seed %d gecersiz pano ile kapidan gecti: %s" % [index, result.reason])

	assert_equal(exposed_invalid, 0, "dogrulanmamis pano runtime'a ulasti")

	check("corpus: kapsam")
	print("         corpus: %d istek → %d dogrulanmis pano" % [corpus_size, validated])
	if validated == 0:
		print("         DURUM: PENDING — generator Faz 2'de uygulanacak (docs/PHASE2_PLAN.md).")
		print("         Guvenlik kapisi tuttu, fakat corpus kapsami HENUZ 0'dir.")
	else:
		assert_equal(
			validated, corpus_size,
			"her seed dogrulanmis pano uretmeliydi (fail = %d)" % (corpus_size - validated)
		)
