class_name PlaceholderVisual
extends Node2D

## Faz 1-4 icin runtime'da cizilen placeholder gorsel.
##
## DEGISMEZ KURAL: bu node yalnizca GORSELDIR. Collision, room graph ve etkileşim alanlari
## bundan tamamen bagimsiz authored data'dan uretilir. Bu node agactan silinse bile
## traversal testleri PASS vermelidir (tests/smoke/test_traversal.gd -> art_independence).

## Placeholder renkleri bilgi tasir, dekor degildir (docs/ART_BIBLE.md §9).
const COLOR_SOLID := Color("2a3238")
const COLOR_INTERACTABLE := Color("f0a53c")
const COLOR_VERTICAL := Color("3cc8f0")
const COLOR_OPEN := Color("5ad07a")
const COLOR_LOCKED := Color("d0503c")
const COLOR_PLAYER := Color("e8e4dc")
const COLOR_ROOM_FILL := Color(0.09, 0.11, 0.13, 1.0)

@export var rects: Array[Rect2] = []
@export var fill_color: Color = COLOR_SOLID
@export var outline_color: Color = Color(0, 0, 0, 0)
@export var outline_width: float = 0.0


func _draw() -> void:
	for rect in rects:
		draw_rect(rect, fill_color, true)
		if outline_width > 0.0 and outline_color.a > 0.0:
			draw_rect(rect, outline_color, false, outline_width)


func set_rects(new_rects: Array[Rect2]) -> void:
	rects = new_rects
	queue_redraw()


func set_fill_color(color: Color) -> void:
	fill_color = color
	queue_redraw()


## Tek dikdortgenlik bir placeholder olusturur.
static func create(rect: Rect2, color: Color) -> PlaceholderVisual:
	var visual := PlaceholderVisual.new()
	visual.rects = [rect]
	visual.fill_color = color
	return visual
