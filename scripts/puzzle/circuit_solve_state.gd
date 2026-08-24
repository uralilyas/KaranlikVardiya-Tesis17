class_name CircuitSolveState
extends RefCounted

## CircuitSimulation'in bir panoyu cozdukten sonra dondurdugu kararli enerji durumu.

## Enerjilenmis hucreler (guc tarafi).
var energized: Dictionary = {}
## Enerji ulasan hedefler.
var energized_targets: Array[Vector2i] = []
## Enerji ulasmayan hedefler.
var unpowered_targets: Array[Vector2i] = []
## Enerji ulasan ground hucreleri — dolu ise KISA DEVRE.
var shorted_grounds: Array[Vector2i] = []
## Solver'in desteklemedigi tile tipi bulundu mu?
var unsupported_tiles: Array[Vector2i] = []

## Kontrol terminali beslenmis roleler (kontagi kapali).
var relay_control_energized: Array[Vector2i] = []
## Tamamen dolmus, yani iletken hale gelmis kondansatorler.
var charged_capacitors: Array[Vector2i] = []
## Ariza akimi tasidigi icin atmis sigortalar.
var tripped_fuses: Array[Vector2i] = []

## Kararli duruma ulasmak icin gereken adim sayisi. Bagimlilik derinliginin olcusudur.
var ticks_used: int = 0
## Simulasyon butce icinde kararli hale GELMEDI. Bu durumda sonuc guvenilmezdir ve
## validator panoyu reddetmelidir — tahmin uretilmez.
var unstable: bool = false


func is_short_circuit() -> bool:
	return not shorted_grounds.is_empty()


## Sigorta atmasi bir ARIZA'dir: oyuncu hatali baglamis demektir. Cozulmus sayilmaz.
func has_blown_fuse() -> bool:
	return not tripped_fuses.is_empty()


func is_solved() -> bool:
	if unstable or not unsupported_tiles.is_empty():
		return false
	if is_short_circuit() or has_blown_fuse():
		return false
	return unpowered_targets.is_empty()


func is_cell_energized(cell: Vector2i) -> bool:
	return energized.has(cell)
