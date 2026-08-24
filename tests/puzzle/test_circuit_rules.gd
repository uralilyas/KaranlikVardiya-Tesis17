extends TestCase

## Devre elemani kurallari ve pairwise kombinasyonlar (docs/QA_PLAN.md §3).
##
## Her eleman icin hem CALISTIGI hem de CALISMADIGI durum test edilir. Yalnizca pozitif
## durumu test etmek, kuralin gercekten uygulandigini kanitlamaz: her zaman ileten bir
## "role" de pozitif testi gecer.

const T := CircuitTile.TileType
const N := CircuitTile.DIR_NORTH
const E := CircuitTile.DIR_EAST
const S := CircuitTile.DIR_SOUTH
const W := CircuitTile.DIR_WEST


func run() -> void:
	_test_relay()
	_test_capacitor()
	_test_fuse()
	_test_pairwise_diode_relay()
	_test_pairwise_relay_capacitor()
	_test_stability_budget()
	_test_backward_compatibility()
	finish()


# --- ROLE ----------------------------------------------------------------

## Role kontrol dizilimi:
##   (1,0) kontrol kaynagi → (1,1) role kontrol terminali (kuzey)
##   (0,1) guc kaynagi     → (1,1) role guc hatti (dogu-bati) → (2,1) hedef
func _relay_grid(with_control: bool, with_power: bool) -> CircuitPuzzleDefinition:
	var tiles: Array[CircuitTile] = [
		_tile(T.EMPTY, 0), _tile(T.SOURCE, S) if with_control else _tile(T.EMPTY, 0), _tile(T.EMPTY, 0),
		_tile(T.SOURCE, E) if with_power else _tile(T.EMPTY, 0), _tile(T.RELAY, N | E | W), _tile(T.TARGET, W),
		_tile(T.EMPTY, 0), _tile(T.EMPTY, 0), _tile(T.EMPTY, 0),
	]
	return _puzzle(3, 3, tiles)


func _test_relay() -> void:
	check("role: kontrol beslenmeden guc gecmez")
	var no_control := CircuitSolver.solve(_relay_grid(false, true))
	assert_false(no_control.is_solved(), "kontrol beslenmeden role iletmemeli")
	assert_equal(no_control.unpowered_targets.size(), 1, "hedef beslenmemis olmali")
	assert_true(no_control.relay_control_energized.is_empty(), "kontrol enerjili gorunmemeli")

	check("role: kontrol beslenince guc gecer")
	var powered := CircuitSolver.solve(_relay_grid(true, true))
	assert_true(powered.is_solved(), "kontrol beslenince role iletmeli")
	assert_equal(powered.relay_control_energized.size(), 1, "kontrol enerjili isaretlenmeli")

	check("role: kontrol terminali guc hattina SIZMAZ")
	# Yalnizca kontrol beslenirse hedef enerjilenmemeli. Kontrol bir SINYAL'dir, kaynak degil.
	var control_only := CircuitSolver.solve(_relay_grid(true, false))
	assert_true(control_only.relay_control_energized.size() == 1, "kontrol beslenmis olmali")
	assert_false(control_only.is_solved(), "kontrol tek basina hedefi besleyememeli")
	assert_equal(control_only.energized_targets.size(), 0, "kontrol sinyali guc uretmemeli")


# --- KONDANSATOR ---------------------------------------------------------

## SOURCE → CAPACITOR → TARGET yatay hat. Kondansator orientation 1: giris bati, cikis dogu.
func _capacitor_grid(charge_ticks: int, source_present: bool) -> CircuitPuzzleDefinition:
	var capacitor := _tile(T.CAPACITOR, N | S, 1)
	capacitor.charge_ticks = charge_ticks
	var tiles: Array[CircuitTile] = [
		_tile(T.SOURCE, E) if source_present else _tile(T.EMPTY, 0),
		capacitor,
		_tile(T.TARGET, W),
	]
	return _puzzle(3, 1, tiles)


func _test_capacitor() -> void:
	check("kondansator: dolunca iletir")
	var quick := CircuitSolver.solve(_capacitor_grid(2, true))
	assert_true(quick.is_solved(), "dolan kondansator downstream'e enerji vermeli")
	assert_equal(quick.charged_capacitors.size(), 1, "kondansator dolmus isaretlenmeli")

	check("kondansator: sarj gecikmesi gercekten sure alir")
	var slow := CircuitSolver.solve(_capacitor_grid(9, true))
	assert_true(slow.is_solved(), "uzun sarjli kondansator de sonunda iletmeli")
	assert_true(
		slow.ticks_used > quick.ticks_used,
		"daha uzun sarj daha fazla adim almali (%d <= %d)" % [slow.ticks_used, quick.ticks_used]
	)

	check("kondansator: beslenmeyen dolmaz")
	var unfed := CircuitSolver.solve(_capacitor_grid(2, false))
	assert_false(unfed.is_solved(), "beslenmeyen kondansator iletmemeli")
	assert_true(unfed.charged_capacitors.is_empty(), "beslenmeyen kondansator dolmus gorunmemeli")


# --- SIGORTA -------------------------------------------------------------

func _test_fuse() -> void:
	# (0,0) kaynak hem doguya (sigorta) hem guneye (hedef) besler.
	# Sigortanin arkasinda ground var → sigorta arizayi keser.
	check("sigorta: ariza akiminda atar ve devreyi korur")
	var protected := CircuitSolver.solve(_puzzle(3, 2, [
		_tile(T.SOURCE, E | S), _tile(T.FUSE, E | W), _tile(T.GROUND, W),
		_tile(T.TARGET, N), _tile(T.EMPTY, 0), _tile(T.EMPTY, 0),
	]))
	assert_equal(protected.tripped_fuses.size(), 1, "ariza akimi tasiyan sigorta atmali")
	assert_true(protected.shorted_grounds.is_empty(), "atan sigorta ground'u enerjisiz birakmali")
	assert_false(protected.is_solved(), "atmis sigorta ile pano cozulmus sayilmamali")
	assert_equal(protected.energized_targets.size(), 1, "hedef dogrudan besleme ile enerjili kalmali")

	# Ground dogrudan kaynaga bagli; sigorta baska bir dalda. Sigorta ATMAMALI.
	check("sigorta: ilgisiz daldaki sigorta atmaz")
	var innocent := CircuitSolver.solve(_puzzle(3, 2, [
		_tile(T.SOURCE, E | S), _tile(T.FUSE, E | W), _tile(T.TARGET, W),
		_tile(T.GROUND, N), _tile(T.EMPTY, 0), _tile(T.EMPTY, 0),
	]))
	assert_true(
		innocent.tripped_fuses.is_empty(),
		"arizayi kesemeyen sigorta atmamali (atan: %d)" % innocent.tripped_fuses.size()
	)
	assert_false(innocent.shorted_grounds.is_empty(), "korunamayan ground kisa devre olmali")
	assert_false(innocent.is_solved(), "kisa devreli pano cozulmus sayilmamali")

	check("sigorta: saglam sigorta normalde iletir")
	var healthy := CircuitSolver.solve(_puzzle(3, 1, [
		_tile(T.SOURCE, E), _tile(T.FUSE, E | W), _tile(T.TARGET, W),
	]))
	assert_true(healthy.is_solved(), "arizasiz hatta sigorta iletmeli")
	assert_true(healthy.tripped_fuses.is_empty(), "arizasiz hatta sigorta atmamali")


# --- PAIRWISE: DIYOT + ROLE ---------------------------------------------

## Kontrol hatti bir diyot uzerinden gelir. Diyot ters cevrilince kontrol ulasamaz.
func _diode_relay_grid(diode_orientation: int) -> CircuitPuzzleDefinition:
	return _puzzle(3, 3, [
		_tile(T.EMPTY, 0), _tile(T.SOURCE, S), _tile(T.EMPTY, 0),
		_tile(T.EMPTY, 0), _tile(T.DIODE, N | S, diode_orientation), _tile(T.EMPTY, 0),
		_tile(T.SOURCE, E), _tile(T.RELAY, N | E | W), _tile(T.TARGET, W),
	])


func _test_pairwise_diode_relay() -> void:
	check("pairwise diyot+role: diyot ileri yonde kontrolu tasir")
	# orientation 2 → ok guneye bakar, kontrol asagi akar.
	var forward := CircuitSolver.solve(_diode_relay_grid(2))
	assert_true(forward.is_solved(), "ileri yonlu diyot role kontrolunu beslemeli")

	check("pairwise diyot+role: ters diyot kontrolu keser")
	# orientation 0 → ok kuzeye bakar, kontrol gecemez.
	var reverse := CircuitSolver.solve(_diode_relay_grid(0))
	assert_false(reverse.is_solved(), "ters diyot role kontrolunu kesmeli")
	assert_true(reverse.relay_control_energized.is_empty(), "kontrol beslenmemeli")


# --- PAIRWISE: ROLE + KONDANSATOR ---------------------------------------

## Role kontrolu bir kondansator arkasindadir: kontak ancak kondansator dolunca kapanir.
func _test_pairwise_relay_capacitor() -> void:
	check("pairwise role+kondansator: kontrol sarj sonrasi kapanir")
	var capacitor := _tile(T.CAPACITOR, N | S, 2)
	capacitor.charge_ticks = 4
	var state := CircuitSolver.solve(_puzzle(3, 3, [
		_tile(T.EMPTY, 0), _tile(T.SOURCE, S), _tile(T.EMPTY, 0),
		_tile(T.EMPTY, 0), capacitor, _tile(T.EMPTY, 0),
		_tile(T.SOURCE, E), _tile(T.RELAY, N | E | W), _tile(T.TARGET, W),
	]))
	assert_true(state.is_solved(), "kondansator dolunca role kapanip hedefi beslemeli")
	assert_equal(state.charged_capacitors.size(), 1, "kondansator dolmus olmali")
	assert_equal(state.relay_control_energized.size(), 1, "role kontrolu beslenmis olmali")
	assert_true(
		state.ticks_used > capacitor.charge_ticks,
		"cozum sarj suresinden sonra gelmeli (adim=%d, sarj=%d)"
			% [state.ticks_used, capacitor.charge_ticks]
	)


# --- KARARLILIK BUTCESI --------------------------------------------------

## Butceyi asan bir kondansator zinciri: simulasyon kararli hale gelemez.
## Beklenen davranis TAHMIN DEGIL, RED'dir.
func _test_stability_budget() -> void:
	check("kararlilik: butce asilirsa sonuc unstable isaretlenir")
	var tiles: Array[CircuitTile] = [_tile(T.SOURCE, E)]
	var chain_length := 5
	var per_capacitor := int(ceili(float(CircuitSimulation.MAX_TICKS) / float(chain_length))) + 2
	for _index in chain_length:
		var capacitor := _tile(T.CAPACITOR, N | S, 1)
		capacitor.charge_ticks = per_capacitor
		tiles.append(capacitor)
	tiles.append(_tile(T.TARGET, W))

	var state := CircuitSolver.solve(_puzzle(tiles.size(), 1, tiles))
	assert_true(
		state.unstable,
		"butceyi asan zincir unstable isaretlenmeli (adim=%d)" % state.ticks_used
	)
	assert_false(state.is_solved(), "kararsiz simulasyon cozulmus sayilmamali")

	check("kararlilik: validator kararsiz panoyu REDDEDER")
	var definition := _puzzle(tiles.size(), 1, tiles)
	var result := PuzzleValidator.new().validate(definition)
	assert_false(result.valid, "kararsiz pano gecerli sayilmamali")
	assert_equal(result.reason, "unstable_simulation", "red sebebi acikca bildirilmeli")


# --- GERILEME: eski elemanlar aynen calisiyor mu? -----------------------

## Yeni simulasyon, role/kondansator/sigorta ICERMEYEN panolarda eski tek gecisli
## yayilimla ayni sonucu vermelidir. Bu, refactor'un davranis degistirmedigini kanitlar.
func _test_backward_compatibility() -> void:
	check("gerileme: duz hat eskisi gibi cozulur")
	var line := _puzzle(3, 1, [_tile(T.SOURCE, E), _tile(T.WIRE, E | W), _tile(T.TARGET, W)])
	assert_true(CircuitSolver.solve(line).is_solved(), "duz hat cozulmeli")

	check("gerileme: acik anahtar hala keser")
	var open_switch := _tile(T.SWITCH, E | W)
	open_switch.switch_closed = false
	assert_false(
		CircuitSolver.solve(_puzzle(3, 1, [_tile(T.SOURCE, E), open_switch, _tile(T.TARGET, W)])).is_solved(),
		"acik anahtar enerjiyi kesmeli"
	)

	check("gerileme: sigortasiz ground hala kisa devre")
	var shorted := CircuitSolver.solve(_puzzle(3, 1, [
		_tile(T.SOURCE, E), _tile(T.WIRE, E | W), _tile(T.GROUND, W),
	]))
	assert_true(shorted.is_short_circuit(), "korumasiz ground kisa devre olmali")

	check("gerileme: kararli pano az adimda oturur")
	assert_true(
		CircuitSolver.solve(line).ticks_used <= 3,
		"basit pano birkac adimda kararli hale gelmeli"
	)


# --- kurucular -----------------------------------------------------------

func _tile(type: int, mask: int, orientation: int = 0) -> CircuitTile:
	var tile := CircuitTile.new()
	tile.type = type
	tile.connection_mask = mask
	tile.orientation = orientation
	tile.solution_orientation = orientation
	tile.switch_closed = true
	tile.solution_switch_closed = true
	return tile


func _puzzle(width: int, height: int, tiles: Array[CircuitTile]) -> CircuitPuzzleDefinition:
	var puzzle := CircuitPuzzleDefinition.new()
	puzzle.id = &"circuit_rules_probe"
	puzzle.width = width
	puzzle.height = height
	puzzle.tiles = tiles
	return puzzle
