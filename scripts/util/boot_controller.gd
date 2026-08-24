class_name BootController
extends Node2D

## Ilk sahne. Oyun durumunu hazirlar ve baslangic level'ini acar.
##
## Faz 1'de dogrudan traversal test level'ini yukler. Faz 4'te ana menu ve bolum secimi
## bu sahnenin yerine gecer.

const DEFAULT_LEVEL_PATH := "res://data/levels/level_test_traversal.tres"

@export var level_path: String = DEFAULT_LEVEL_PATH
@export var auto_start: bool = true


func _ready() -> void:
	print("[Karanlik Vardiya] Tesis 17 — boot (Godot %s)" % Engine.get_version_info()["string"])
	if not auto_start:
		return
	# Sahne agaci kurulumu bitsin diye bir kare bekle.
	call_deferred("_start")


func _start() -> void:
	if not ResourceLoader.exists(level_path):
		push_error("BootController: level bulunamadi: %s" % level_path)
		return
	SceneRouter.load_level(level_path)
