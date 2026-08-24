class_name PuzzleGenerator
extends RefCounted

## Seeded pano uretimi.
##
## FAZ 2 KAPSAMI — henuz uygulanmadi.
##
## Sozlesme (docs/PUZZLE_SPEC.md §3):
##   1. Once COZULMUS bir graph/tree uret.
##   2. Her tile'in canonical cozumunu sakla (orientation / switch / diode / relay).
##   3. Scrambler YALNIZCA state'i degistirir; topology'yi cozumu yok edecek sekilde bozmaz.
##
## Uygulanana kadar `generate()` bilincli olarak `null` doner. PuzzleService bunu
## "uretilemedi" olarak ele alir ve sahneye puzzle VERMEZ — sessizce bozuk bir pano
## uretmektense hicbir sey uretmemek dogru davranistir.

var is_implemented: bool = false


func generate(_request: PuzzleRequest, _seed_value: int) -> CircuitPuzzleDefinition:
	return null


## Cozulmus bir tanimi state duzeyinde karistirir. Topology'ye DOKUNMAZ.
## Faz 2'de generate() tarafindan cagrilir.
func scramble(definition: CircuitPuzzleDefinition, rng: RandomNumberGenerator) -> void:
	if definition == null:
		return
	for tile in definition.tiles:
		if tile == null or not tile.is_interactive():
			continue
		tile.orientation = rng.randi_range(0, 3)
		if tile.type == CircuitTile.TileType.SWITCH:
			tile.switch_closed = rng.randi_range(0, 1) == 1
