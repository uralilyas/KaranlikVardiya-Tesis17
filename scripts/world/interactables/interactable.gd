class_name Interactable
extends Area2D

## Tum etkileşim ogelerinin ortak sozlesmesi.
##
## Interactable oyuncunun TIPINI bilmez; `actor: Node` alir. Boylece test harness'i,
## scripted sahne veya baska bir karakter ayni kapiyi kullanabilir.

signal interacted(actor: Node)
signal state_changed()

@export var interact_id: StringName = &""
## Oyuncuya gorunen Turkce prompt. Koda gomulmez; veriden gelir.
@export var prompt_text: String = ""
## Bos = serbest. Bkz. WorldState.evaluate_condition().
@export var gate_condition: String = ""


func _ready() -> void:
	# Interactable'lar "interactable" fizik katmaninda yasar (layer 3) ve kimseyi taramaz.
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true


## Gate kosulu saglaniyor mu? Tek degerlendirici WorldState'tir.
func is_gate_open() -> bool:
	return GameState.world_state.evaluate_condition(gate_condition)


## Varsayilan: her zaman etkileşilebilir. Kilitli bir oge bile etkileşime cevap verir
## (oyuncuya "kilitli" bilgisini vermek icin), fakat sonucu degistirmez.
func can_interact(_actor: Node) -> bool:
	return true


## Oyuncuya gosterilecek guncel prompt. Alt siniflar duruma gore degistirir.
func current_prompt() -> String:
	return prompt_text


func interact(actor: Node) -> void:
	interacted.emit(actor)


## Etkileşim alaninin boyutunu authored yerlesim verisinden ayarlar.
## Shape kod icinde uretilir; sahne dosyasi bos bir CollisionShape2D tasir.
func apply_size(size: Vector2) -> void:
	var shape_node := get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if shape_node == null:
		return
	var rect := RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect
	_apply_placeholder_visual(size)


## Placeholder gorsel — yalnizca okunabilirlik. Gameplay buna bagimli degildir.
func _apply_placeholder_visual(size: Vector2) -> void:
	var visual_root := get_node_or_null(^"VisualRoot") as Node2D
	if visual_root == null:
		return
	var visual := PlaceholderVisual.new()
	visual.name = "Marker"
	visual.rects = [Rect2(-size * 0.5, size)]
	visual.fill_color = placeholder_color()
	visual_root.add_child(visual)


func placeholder_color() -> Color:
	return PlaceholderVisual.COLOR_INTERACTABLE
