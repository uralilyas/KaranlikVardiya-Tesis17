extends TestCase

## Motorun ve proje konfigurasyonunun ayakta oldugunu dogrular.

const REQUIRED_AUTOLOADS: Array[String] = [
	"GameState", "SaveManager", "ProgressionManager",
	"NarrativeManager", "AudioManager", "SceneRouter",
]

const REQUIRED_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down",
	&"run", &"interact", &"cancel", &"pause", &"toggle_map",
]


func run() -> void:
	check("autoload'lar")
	for autoload_name in REQUIRED_AUTOLOADS:
		assert_not_null(
			tree.root.get_node_or_null(NodePath(autoload_name)),
			"autoload yuklenmemis: %s" % autoload_name
		)

	check("input map")
	for action in REQUIRED_ACTIONS:
		assert_true(InputMap.has_action(action), "input action tanimsiz: %s" % action)

	check("boot sahnesi")
	var boot_scene: PackedScene = load("res://scenes/boot/Boot.tscn")
	assert_not_null(boot_scene, "Boot.tscn yuklenemedi")
	if boot_scene != null:
		var boot: Node = boot_scene.instantiate()
		assert_not_null(boot, "Boot.tscn instantiate edilemedi")
		if boot != null:
			boot.free()

	check("ana sahne ayari")
	assert_equal(
		String(ProjectSettings.get_setting("application/run/main_scene", "")),
		"res://scenes/boot/Boot.tscn",
		"main_scene Boot.tscn olmali"
	)

	check("fizik katmanlari")
	var expected_layers := {
		1: "world_solid", 2: "player", 3: "interactable",
		4: "room_bounds", 5: "climbable",
	}
	for index in expected_layers:
		assert_equal(
			String(ProjectSettings.get_setting("layer_names/2d_physics/layer_%d" % index, "")),
			String(expected_layers[index]),
			"fizik katmani %d yanlis" % index
		)
	finish()
