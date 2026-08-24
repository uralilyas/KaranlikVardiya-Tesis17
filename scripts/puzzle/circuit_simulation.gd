class_name CircuitSimulation
extends RefCounted

## Panonun GUNCEL durumunu cok adimli enerji simulasyonu ile cozer.
##
## Neden tek gecis yetmiyor: role kontrol terminali beslenmeden guc kontagini kapatmaz,
## kondansator ise beslendikten SONRA belirli bir sure gecince iletken olur. Ikisi de
## zamana yayilan bagimliliktir.
##
## Iki katmanli dongu:
##   IC  — yayilim sabit noktaya kadar tekrarlanir. Roleler burada cozulur: kontrol
##         terminali enerjilenince daha once bloke olmus guc girisi yeniden denenir.
##   DIS — her adim (tick) kondansatorleri sarj eder ve ariza akimi tasiyan sigortalari
##         attirir. Durum iki adim ust uste ayni kalinca simulasyon kararlidir.
##
## Butce dolar da kararli hale gelinmezse sonuc `unstable` isaretlenir. Bu bilincli bir
## karardir: dogrulanamayan bir panoyu "muhtemelen calisir" diye gecirmek yasaktir
## (.claude/rules/puzzle-safety.md).

## Kararli hale gelmek icin izin verilen maksimum adim.
const MAX_TICKS := 64
## Ic yayilimin sabit noktaya ulasmasi icin izin verilen maksimum tur.
const MAX_PROPAGATION_ROUNDS := 256

const DIRECTIONS: Array[int] = [
	CircuitTile.DIR_NORTH,
	CircuitTile.DIR_EAST,
	CircuitTile.DIR_SOUTH,
	CircuitTile.DIR_WEST,
]


## Bir adimin ara durumu. Adimlar arasinda tasinan tek sey kondansator sarji ve
## atmis sigortalardir; enerji her adimda sifirdan yeniden yayilir.
class Step extends RefCounted:
	var energized: Dictionary = {}
	var relay_control: Dictionary = {}
	var capacitor_fed: Dictionary = {}


static func run(definition: CircuitPuzzleDefinition) -> CircuitSolveState:
	var state := CircuitSolveState.new()
	if definition == null or not definition.has_consistent_dimensions():
		return state

	for y in definition.height:
		for x in definition.width:
			var tile := definition.get_tile(x, y)
			if tile != null and not CircuitSolver.is_type_supported(tile.type):
				state.unsupported_tiles.append(Vector2i(x, y))

	var charge: Dictionary = {}
	var blown: Dictionary = {}
	var previous_signature := ""
	var step := Step.new()
	var tick := 0

	while tick < MAX_TICKS:
		tick += 1
		step = _propagate(definition, charge, blown)
		_trip_fuses(definition, charge, blown, step)
		_update_charge(definition, charge, step)

		var signature := _signature(step, charge, blown)
		if signature == previous_signature:
			state.unstable = false
			break
		previous_signature = signature
		if tick >= MAX_TICKS:
			state.unstable = true

	state.ticks_used = tick
	state.energized = step.energized
	_collect(definition, step, charge, blown, state)
	return state


# --- yayilim -------------------------------------------------------------

## Enerjiyi kaynaklardan sabit noktaya kadar yayar.
## Roleler bu dongude cozulur: kontrol terminali sonradan beslenirse bloke olmus
## guc girisi bir sonraki turda yeniden denenir.
static func _propagate(
	definition: CircuitPuzzleDefinition, charge: Dictionary, blown: Dictionary
) -> Step:
	var step := Step.new()
	for cell in definition.tiles_of_type(CircuitTile.TileType.SOURCE):
		step.energized[cell] = true

	var round_index := 0
	var changed := true
	while changed and round_index < MAX_PROPAGATION_ROUNDS:
		round_index += 1
		changed = false
		# Enerjili her hucreden komsulara akmayi dene.
		for cell in step.energized.keys():
			var tile := definition.get_tile(cell.x, cell.y)
			if tile == null:
				continue
			for direction in DIRECTIONS:
				if not _can_leave(tile, direction, step, cell):
					continue
				var offset := CircuitTile.direction_to_offset(direction)
				var neighbour_cell := Vector2i(cell.x + offset.x, cell.y + offset.y)
				if not definition.in_bounds(neighbour_cell.x, neighbour_cell.y):
					continue
				var neighbour := definition.get_tile(neighbour_cell.x, neighbour_cell.y)
				if neighbour == null:
					continue
				var entry := CircuitTile.opposite_direction(direction)
				if neighbour.effective_mask() & entry == 0:
					continue
				if _accept(neighbour, neighbour_cell, entry, step, charge, blown):
					changed = true
	return step


## Bu hucre `direction` yonune enerji VEREBILIR mi?
static func _can_leave(tile: CircuitTile, direction: int, step: Step, cell: Vector2i) -> bool:
	if tile.effective_mask() & direction == 0:
		return false
	match tile.type:
		CircuitTile.TileType.DIODE:
			# Diyot yalnizca ok yonunden cikar.
			return tile.diode_output_direction() == direction
		CircuitTile.TileType.RELAY:
			# Role yalnizca guc hattindan cikar; kontrol terminali cikis vermez.
			return tile.relay_power_mask() & direction != 0
		CircuitTile.TileType.CAPACITOR:
			# Kondansator yalnizca dolduktan sonra ve yalnizca cikis yonunden verir.
			return tile.capacitor_output_direction() == direction and step.energized.has(cell)
	return true


## Komsu hucre `entry` yonunden gelen enerjiyi KABUL eder mi? Ederse durumu gunceller
## ve true doner.
static func _accept(
	tile: CircuitTile, cell: Vector2i, entry: int,
	step: Step, charge: Dictionary, blown: Dictionary
) -> bool:
	match tile.type:
		CircuitTile.TileType.DIODE:
			# Diyot yalnizca ok yonunun TERSINDEN alir.
			if CircuitTile.opposite_direction(tile.diode_output_direction()) != entry:
				return false

		CircuitTile.TileType.RELAY:
			if tile.relay_control_direction() == entry:
				# Kontrol terminali: kontagi kapatir, guc hattina GECMEZ.
				if step.relay_control.has(cell):
					return false
				step.relay_control[cell] = true
				return true
			# Guc hatti: yalnizca kontak kapaliysa gecer.
			if not step.relay_control.has(cell):
				return false

		CircuitTile.TileType.CAPACITOR:
			if tile.capacitor_input_direction() != entry:
				return false
			# Girisi beslenmis say; iletkenlik ancak dolunca gelir.
			var was_fed: bool = step.capacitor_fed.has(cell)
			step.capacitor_fed[cell] = true
			if int(charge.get(cell, 0)) < tile.charge_ticks:
				return not was_fed
			# Dolu kondansator artik hattin parcasidir.

		CircuitTile.TileType.FUSE:
			if blown.has(cell):
				return false

	if step.energized.has(cell):
		return false
	step.energized[cell] = true
	return true


# --- sigorta -------------------------------------------------------------

## Ariza akimi tasiyan sigortalari attirir.
##
## Nedensellik testi: sigortayi gecici olarak ac ve yeniden yay. Daha once enerjili olan
## bir ground artik enerjili degilse, o sigorta arizaya giden yol uzerindeydi.
## Deterministik tarama sirasinda ilk bulunan atar; kisa devre surerse islem tekrarlanir.
## Boylece seri sigortalarda yalnizca gerekli olan minimal kume atar.
static func _trip_fuses(
	definition: CircuitPuzzleDefinition, charge: Dictionary, blown: Dictionary, step: Step
) -> void:
	var guard := 0
	while guard < MAX_TICKS:
		guard += 1
		var shorted := _energized_grounds(definition, step)
		if shorted.is_empty():
			return

		var tripped_one := false
		for cell in definition.tiles_of_type(CircuitTile.TileType.FUSE):
			if blown.has(cell) or not step.energized.has(cell):
				continue
			var probe: Dictionary = blown.duplicate()
			probe[cell] = true
			var probe_step := _propagate(definition, charge, probe)
			var probe_shorted := _energized_grounds(definition, probe_step)
			if probe_shorted.size() < shorted.size():
				blown[cell] = true
				tripped_one = true
				break
		if not tripped_one:
			# Hicbir sigorta arizayi kesemiyor: bu gercek bir kisa devredir.
			return
		# Atan sigortayla durumu yeniden hesapla.
		var refreshed := _propagate(definition, charge, blown)
		step.energized = refreshed.energized
		step.relay_control = refreshed.relay_control
		step.capacitor_fed = refreshed.capacitor_fed


static func _energized_grounds(
	definition: CircuitPuzzleDefinition, step: Step
) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for cell in definition.tiles_of_type(CircuitTile.TileType.GROUND):
		if step.energized.has(cell):
			found.append(cell)
	return found


# --- kondansator ---------------------------------------------------------

## Beslenen kondansator dolar, beslenmeyen bosalir. Sarj `charge_ticks` degerinde
## kilitlenir ki imza kararli hale gelebilsin.
static func _update_charge(
	definition: CircuitPuzzleDefinition, charge: Dictionary, step: Step
) -> void:
	for cell in definition.tiles_of_type(CircuitTile.TileType.CAPACITOR):
		var tile := definition.get_tile(cell.x, cell.y)
		if tile == null:
			continue
		if step.capacitor_fed.has(cell):
			charge[cell] = mini(int(charge.get(cell, 0)) + 1, tile.charge_ticks)
		else:
			charge[cell] = 0


# --- sonuc ---------------------------------------------------------------

static func _signature(step: Step, charge: Dictionary, blown: Dictionary) -> String:
	var parts := PackedStringArray()
	parts.append(_sorted_keys(step.energized))
	parts.append(_sorted_keys(step.relay_control))
	parts.append(_sorted_keys(blown))
	var charges := PackedStringArray()
	for cell in charge.keys():
		charges.append("%d,%d=%d" % [cell.x, cell.y, int(charge[cell])])
	charges.sort()
	parts.append("|".join(charges))
	return "#".join(parts)


static func _sorted_keys(cells: Dictionary) -> String:
	var keys := PackedStringArray()
	for cell in cells.keys():
		keys.append("%d,%d" % [cell.x, cell.y])
	keys.sort()
	return "|".join(keys)


static func _collect(
	definition: CircuitPuzzleDefinition, step: Step,
	charge: Dictionary, blown: Dictionary, state: CircuitSolveState
) -> void:
	for cell in definition.tiles_of_type(CircuitTile.TileType.TARGET):
		if step.energized.has(cell):
			state.energized_targets.append(cell)
		else:
			state.unpowered_targets.append(cell)

	state.shorted_grounds = _energized_grounds(definition, step)

	for cell in definition.tiles_of_type(CircuitTile.TileType.RELAY):
		if step.relay_control.has(cell):
			state.relay_control_energized.append(cell)

	for cell in definition.tiles_of_type(CircuitTile.TileType.CAPACITOR):
		var tile := definition.get_tile(cell.x, cell.y)
		if tile != null and int(charge.get(cell, 0)) >= tile.charge_ticks:
			state.charged_capacitors.append(cell)

	for cell in definition.tiles_of_type(CircuitTile.TileType.FUSE):
		if blown.has(cell):
			state.tripped_fuses.append(cell)
