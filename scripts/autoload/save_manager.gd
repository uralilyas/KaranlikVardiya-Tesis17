extends Node

## Autoload: versiyonlu, atomic save/load.
##
## Sahip oldugu: sema, migration, user:// dosya islemleri.
## Sahip OLMADIGI: gameplay logic. Veriyi diger autoload'lardan toplar, yorumlamaz.

signal save_completed(slot: int)
signal load_completed(slot: int)
signal save_failed(slot: int, reason: String)

const SAVE_VERSION := 1
const SAVE_DIR := "user://saves"
const SLOT_COUNT := 3

var last_error: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func slot_path(slot: int) -> String:
	return "%s/save_slot_%d.json" % [SAVE_DIR, slot]


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


## Guncel oyun durumundan tam bir save payload'u kurar.
func build_payload() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"profile": ProgressionManager.to_dictionary(),
		"campaign": NarrativeManager.to_dictionary(),
		"world": GameState.to_dictionary(),
		"settings": {
			"audio": AudioManager.to_dictionary(),
			"accessibility": {},
			"controls": {},
		},
	}


## Atomic write: once .tmp yazilir, dogrulanir, sonra yerine tasinir.
## Boylece yarim yazilmis save dosyasi asla olusmaz.
func save_game(slot: int) -> bool:
	last_error = ""
	var payload := build_payload()
	var json_text := JSON.stringify(payload, "\t")

	# Yazmadan once serialize'i dogrula: bozuk veriyi diske hic goturme.
	var verify: Variant = JSON.parse_string(json_text)
	if not verify is Dictionary:
		return _fail(slot, "serialize dogrulamasi basarisiz")

	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var final_path := slot_path(slot)
	var temp_path := final_path + ".tmp"

	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return _fail(slot, "gecici dosya acilamadi: %s" % error_string(FileAccess.get_open_error()))
	file.store_string(json_text)
	file.close()

	# Diskteki gecici dosyayi geri okuyup dogrula.
	var written := FileAccess.get_file_as_string(temp_path)
	if written.length() != json_text.length() or not JSON.parse_string(written) is Dictionary:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		return _fail(slot, "gecici dosya dogrulamasi basarisiz")

	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		return _fail(slot, "save dizini acilamadi")
	if dir.file_exists(final_path.get_file()):
		dir.remove(final_path.get_file())
	var rename_error := dir.rename(temp_path.get_file(), final_path.get_file())
	if rename_error != OK:
		return _fail(slot, "atomic rename basarisiz: %s" % error_string(rename_error))

	save_completed.emit(slot)
	return true


func load_game(slot: int) -> bool:
	last_error = ""
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return _fail(slot, "save bulunamadi: slot %d" % slot)

	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return _fail(slot, "save dosyasi bozuk (JSON parse)")

	var payload: Dictionary = parsed
	payload = migrate(payload)
	if payload.is_empty():
		return _fail(slot, "migration basarisiz")

	apply_payload(payload)
	load_completed.emit(slot)
	return true


func apply_payload(payload: Dictionary) -> void:
	ProgressionManager.from_dictionary(payload.get("profile", {}))
	NarrativeManager.from_dictionary(payload.get("campaign", {}))
	GameState.from_dictionary(payload.get("world", {}))
	AudioManager.from_dictionary((payload.get("settings", {}) as Dictionary).get("audio", {}))


## Eski surumleri guncel semaya tasir. Her yeni SAVE_VERSION icin buraya bir adim eklenir
## ve tests/save/test_save_manager.gd icinde test edilir.
func migrate(payload: Dictionary) -> Dictionary:
	var version := int(payload.get("save_version", 0))
	if version > SAVE_VERSION:
		last_error = "save surumu (%d) motordan yeni (%d)" % [version, SAVE_VERSION]
		return {}

	var data := payload.duplicate(true)
	while version < SAVE_VERSION:
		match version:
			0:
				# v0: surumsuz erken prototip payload'u. Eksik bolumleri bos sema ile doldur.
				data["profile"] = data.get("profile", {})
				data["campaign"] = data.get("campaign", {})
				data["world"] = data.get("world", {})
				data["settings"] = data.get("settings", {"audio": {}, "accessibility": {}, "controls": {}})
				version = 1
			_:
				last_error = "migration adimi tanimsiz: v%d" % version
				return {}
	data["save_version"] = SAVE_VERSION
	return data


func delete_save(slot: int) -> void:
	var path := slot_path(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _fail(slot: int, reason: String) -> bool:
	last_error = reason
	push_error("SaveManager: %s" % reason)
	save_failed.emit(slot, reason)
	return false
