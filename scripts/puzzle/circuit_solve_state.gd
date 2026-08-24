class_name CircuitSolveState
extends RefCounted

## CircuitSolver'in bir panoyu cozdukten sonra dondurdugu enerji durumu.

## Enerjilenmis hucreler.
var energized: Dictionary = {}
## Enerji ulasan hedefler.
var energized_targets: Array[Vector2i] = []
## Enerji ulasmayan hedefler.
var unpowered_targets: Array[Vector2i] = []
## Enerji ulasan ground hucreleri — dolu ise KISA DEVRE.
var shorted_grounds: Array[Vector2i] = []
## Solver'in desteklemedigi tile tipi bulundu mu?
var unsupported_tiles: Array[Vector2i] = []


func is_short_circuit() -> bool:
	return not shorted_grounds.is_empty()


func is_solved() -> bool:
	return unpowered_targets.is_empty() and not is_short_circuit() and unsupported_tiles.is_empty()


func is_cell_energized(cell: Vector2i) -> bool:
	return energized.has(cell)
