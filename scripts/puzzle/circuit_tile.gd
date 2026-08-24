class_name CircuitTile
extends Resource

## Pano izgarasindaki tek bir devre elemani.
##
## Baglanti geometrisi bir 4-bitlik maskedir (N=1, E=2, S=4, W=8) ve `orientation`
## 90 derecelik adimlarla dondurulur. `solution_*` alanlari canonical cozumu tasir:
## generator once COZULMUS durumu uretir, sonra scramble eder (docs/PUZZLE_SPEC.md §3).

enum TileType { EMPTY, WIRE, SOURCE, TARGET, SWITCH, DIODE, RELAY, FUSE, CAPACITOR, GROUND }

const DIR_NORTH := 1
const DIR_EAST := 2
const DIR_SOUTH := 4
const DIR_WEST := 8
const ALL_DIRECTIONS := 15

@export var type: TileType = TileType.EMPTY
## Canonical (orientation 0) baglanti maskesi.
@export var connection_mask: int = 0
## Guncel yon: 0..3, her adim 90 derece saat yonu.
@export var orientation: int = 0
@export var switch_closed: bool = true

@export_group("Canonical solution")
@export var solution_orientation: int = 0
@export var solution_switch_closed: bool = true

@export_group("Element parameters")
## CAPACITOR: dolmasi icin gereken simulasyon adimi sayisi.
@export_range(1, 16) var charge_ticks: int = 2

@export_group("World link")
## TARGET tile'lari icin: bu hedefin besledigi dunya sistemi.
@export var target_system_id: StringName = &""


## Tip adini GUVENLI sekilde dondurur.
## `TileType.keys()[type]` dogrudan kullanilamaz: enum araligi disindaki bir deger
## calisma zamani hatasi verir ve cagiran fonksiyonu sessizce yarida keser. Bilinmeyen
## tile'i temiz reddetmesi gereken savunma yolu tam da boyle bir degerle karsilasir.
static func type_name(value: int) -> String:
	var names := TileType.keys()
	if value < 0 or value >= names.size():
		return "UNKNOWN(%d)" % value
	return String(names[value])


## Maskeyi saat yonunde `steps` × 90 derece dondurur.
static func rotate_mask(mask: int, steps: int) -> int:
	var shift := posmod(steps, 4)
	return ((mask << shift) | (mask >> (4 - shift))) & ALL_DIRECTIONS


static func opposite_direction(direction: int) -> int:
	match direction:
		DIR_NORTH:
			return DIR_SOUTH
		DIR_SOUTH:
			return DIR_NORTH
		DIR_EAST:
			return DIR_WEST
		DIR_WEST:
			return DIR_EAST
	return 0


static func direction_to_offset(direction: int) -> Vector2i:
	match direction:
		DIR_NORTH:
			return Vector2i(0, -1)
		DIR_EAST:
			return Vector2i(1, 0)
		DIR_SOUTH:
			return Vector2i(0, 1)
		DIR_WEST:
			return Vector2i(-1, 0)
	return Vector2i.ZERO


## Bu tile'in guncel durumdaki etkin baglanti maskesi.
## Acik anahtar hicbir yone iletmez.
func effective_mask() -> int:
	if type == TileType.EMPTY:
		return 0
	if type == TileType.SWITCH and not switch_closed:
		return 0
	return rotate_mask(connection_mask, orientation)


## Yonlu elemanlarin "birincil yonu". Canonical durumda kuzeydir ve orientation ile doner.
## Diyot icin ok yonu, role icin kontrol terminali, kondansator icin cikis yonudur.
func primary_direction() -> int:
	return rotate_mask(DIR_NORTH, orientation)


## Diyotun ok yonu (yalnizca DIODE icin anlamli).
func diode_output_direction() -> int:
	return primary_direction()


## Rolenin kontrol terminali. Enerji buradan girerse guc hattina GECMEZ; yalnizca
## kontak kapanir (docs/PUZZLE_SPEC.md §2).
func relay_control_direction() -> int:
	return primary_direction()


## Rolenin guc hatti: kontrol terminali disindaki tum baglantilar.
func relay_power_mask() -> int:
	return effective_mask() & ~relay_control_direction() & ALL_DIRECTIONS


## Kondansatorun cikis yonu. Girisi bunun tersidir; dolmadan cikisa enerji vermez.
func capacitor_output_direction() -> int:
	return primary_direction()


func capacitor_input_direction() -> int:
	return opposite_direction(primary_direction())


## Oyuncunun bu tile'i degistirebilmesi mumkun mu?
func is_interactive() -> bool:
	return type in [TileType.WIRE, TileType.SWITCH, TileType.DIODE]


## Guncel durum canonical cozumle ayni mi?
func matches_solution() -> bool:
	if not is_interactive():
		return true
	if type == TileType.SWITCH and switch_closed != solution_switch_closed:
		return false
	return posmod(orientation, 4) == posmod(solution_orientation, 4)


func duplicate_tile() -> CircuitTile:
	var copy := CircuitTile.new()
	copy.type = type
	copy.connection_mask = connection_mask
	copy.orientation = orientation
	copy.switch_closed = switch_closed
	copy.solution_orientation = solution_orientation
	copy.solution_switch_closed = solution_switch_closed
	copy.charge_ticks = charge_ticks
	copy.target_system_id = target_system_id
	return copy


func state_signature() -> String:
	return "%d:%d:%d:%d" % [int(type), connection_mask, posmod(orientation, 4), int(switch_closed)]
