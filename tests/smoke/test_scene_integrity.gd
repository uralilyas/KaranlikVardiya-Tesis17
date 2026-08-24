extends TestCase

## Repository'deki her sahne, script ve resource'un gercekten yuklendigini kanitlar.
## "Parser/script/resource error bulunmuyor" kabul kriterinin otomatik karsiligidir.

const SCANNED_DIRECTORIES: Array[String] = ["res://scenes", "res://scripts", "res://data"]
## Autoload script'leri sahne agacinda zaten kanitlanir; tekil instantiate edilmez.
const AUTOLOAD_DIRECTORY := "res://scripts/autoload"


func run() -> void:
	var scenes: Array[String] = []
	var scripts: Array[String] = []
	var resources: Array[String] = []
	for directory in SCANNED_DIRECTORIES:
		_collect(directory, scenes, scripts, resources)

	check("dosya kesfi")
	assert_true(scenes.size() >= 8, "beklenenden az sahne bulundu: %d" % scenes.size())
	assert_true(scripts.size() >= 25, "beklenenden az script bulundu: %d" % scripts.size())
	assert_true(resources.size() >= 6, "beklenenden az resource bulundu: %d" % resources.size())

	check("script derleme")
	for path in scripts:
		var script: Resource = load(path)
		assert_not_null(script, "script yuklenemedi: %s" % path)

	check("resource yukleme")
	for path in resources:
		var resource: Resource = load(path)
		assert_not_null(resource, "resource yuklenemedi: %s" % path)

	check("sahne instantiate")
	for path in scenes:
		var packed: PackedScene = load(path)
		if not assert_not_null(packed, "sahne yuklenemedi: %s" % path):
			continue
		var instance: Node = packed.instantiate()
		if not assert_not_null(instance, "sahne instantiate edilemedi: %s" % path):
			continue
		# Sahne agacina girmeden serbest birak: _ready yan etkileri burada aranmaz.
		instance.free()

	check("gomulu script yok")
	for path in scenes:
		var text := FileAccess.get_file_as_string(path)
		assert_false(
			text.contains("[sub_resource type=\"GDScript\""),
			"sahne icine script gomulmus (kural ihlali): %s" % path
		)
	finish()


func _collect(
	directory: String, scenes: Array[String], scripts: Array[String], resources: Array[String]
) -> void:
	var dir := DirAccess.open(directory)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if entry.begins_with("."):
			entry = dir.get_next()
			continue
		var path := "%s/%s" % [directory, entry]
		if dir.current_is_dir():
			_collect(path, scenes, scripts, resources)
		elif entry.ends_with(".tscn"):
			scenes.append(path)
		elif entry.ends_with(".gd"):
			if not path.begins_with(AUTOLOAD_DIRECTORY):
				scripts.append(path)
		elif entry.ends_with(".tres"):
			resources.append(path)
		entry = dir.get_next()
	dir.list_dir_end()
