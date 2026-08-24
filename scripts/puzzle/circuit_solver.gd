class_name CircuitSolver
extends RefCounted

## Pano cozumunun kararli GIRIS NOKTASI.
##
## Gercek is `CircuitSimulation` icinde yapilir; bu sinif validator, testler ve pano UI'sinin
## konustugu ince cephedir. Simulasyon modeli degistiginde (Faz 2'de yuk limiti, Faz 7'de
## sabotaj) cagiranlarin imzasi degismez.
##
## Desteklenen: EMPTY, WIRE, SOURCE, TARGET, SWITCH, DIODE, GROUND, RELAY, FUSE, CAPACITOR.
## Desteklenmeyen bir tile ile karsilasilirsa hucre `unsupported_tiles` icine konur ve sonuc
## "cozulmemis" sayilir — solver asla tahmin uretmez.

const SUPPORTED_TYPES: Array[CircuitTile.TileType] = [
	CircuitTile.TileType.EMPTY,
	CircuitTile.TileType.WIRE,
	CircuitTile.TileType.SOURCE,
	CircuitTile.TileType.TARGET,
	CircuitTile.TileType.SWITCH,
	CircuitTile.TileType.DIODE,
	CircuitTile.TileType.GROUND,
	CircuitTile.TileType.RELAY,
	CircuitTile.TileType.FUSE,
	CircuitTile.TileType.CAPACITOR,
]


static func is_type_supported(type: CircuitTile.TileType) -> bool:
	return SUPPORTED_TYPES.has(type)


## Enerjiyi kaynaklardan yayar ve kararli durumu dondurur.
static func solve(definition: CircuitPuzzleDefinition) -> CircuitSolveState:
	return CircuitSimulation.run(definition)
