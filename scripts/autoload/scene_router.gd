extends Node

## Autoload: menu / level / result gecisleri.
##
## Sahip oldugu: hangi sahnenin yuklu oldugu ve gecis akisi.
## Sahip OLMADIGI: save semasi, gameplay durumu.

signal scene_changing(scene_path: String)
signal scene_changed(scene_path: String)

const BOOT_SCENE := "res://scenes/boot/Boot.tscn"
const LEVEL_RUNNER_SCENE := "res://scenes/world/LevelRunner.tscn"

var current_scene_path: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Bir level'i LevelRunner uzerinden acar. LevelDefinition yolu GameState'e degil,
## dogrudan runner'a verilir; runner sahne agacina girdiginde level'i kurar.
func load_level(level_definition_path: String) -> Node:
	var definition: Resource = load(level_definition_path)
	if definition == null:
		push_error("SceneRouter: LevelDefinition yuklenemedi: %s" % level_definition_path)
		return null

	var runner_scene: PackedScene = load(LEVEL_RUNNER_SCENE)
	if runner_scene == null:
		push_error("SceneRouter: LevelRunner sahnesi yuklenemedi")
		return null

	scene_changing.emit(LEVEL_RUNNER_SCENE)
	var runner: Node = runner_scene.instantiate()
	runner.set("level_definition", definition)

	var tree := get_tree()
	if tree.current_scene != null:
		tree.current_scene.queue_free()
	tree.root.add_child(runner)
	tree.current_scene = runner
	current_scene_path = LEVEL_RUNNER_SCENE
	scene_changed.emit(LEVEL_RUNNER_SCENE)
	return runner


func change_scene(scene_path: String) -> Error:
	scene_changing.emit(scene_path)
	var result := get_tree().change_scene_to_file(scene_path)
	if result == OK:
		current_scene_path = scene_path
		scene_changed.emit(scene_path)
	else:
		push_error("SceneRouter: sahne degistirilemedi: %s (%s)" % [scene_path, error_string(result)])
	return result
