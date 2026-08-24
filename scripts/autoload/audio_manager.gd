extends Node

## Autoload: bus/stem/event ses calma.
##
## Sahip oldugu: bus seviyeleri, adaptive stem yogunlugu, event tetikleme.
## Sahip OLMADIGI: quest logic, puzzle durumu.
##
## Faz 1'de gercek ses dosyasi yoktur; API ve state makinesi kurulur, event'ler loglanir.
## Faz 5-9'da AudioStreamPlayer'lar bu API'nin arkasina baglanir.

signal event_played(event_id: StringName)
signal music_intensity_changed(intensity: Intensity)

## Adaptive soundtrack yogunlugu (docs/ART_BIBLE.md §7).
enum Intensity { AMBIENT, TONAL, PULSE, FAULT }

const BUS_NAMES: PackedStringArray = ["Master", "Music", "SFX", "Ambience", "Voice"]

var music_intensity: Intensity = Intensity.AMBIENT
var _volumes: Dictionary = {"Master": 1.0, "Music": 0.8, "SFX": 1.0, "Ambience": 0.9, "Voice": 1.0}
var _muted: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func play_event(event_id: StringName) -> void:
	if _muted:
		return
	event_played.emit(event_id)


func set_music_intensity(intensity: Intensity) -> void:
	if music_intensity == intensity:
		return
	music_intensity = intensity
	music_intensity_changed.emit(intensity)


func set_bus_volume(bus_name: String, linear_volume: float) -> void:
	if not BUS_NAMES.has(bus_name):
		push_error("AudioManager: bilinmeyen bus '%s'" % bus_name)
		return
	_volumes[bus_name] = clampf(linear_volume, 0.0, 1.0)


func get_bus_volume(bus_name: String) -> float:
	return float(_volumes.get(bus_name, 1.0))


func set_muted(value: bool) -> void:
	_muted = value


func is_muted() -> bool:
	return _muted


func to_dictionary() -> Dictionary:
	return {"volumes": _volumes.duplicate(true), "muted": _muted}


func from_dictionary(data: Dictionary) -> void:
	var volumes: Dictionary = data.get("volumes", {})
	for bus_name in volumes:
		if BUS_NAMES.has(String(bus_name)):
			_volumes[String(bus_name)] = clampf(float(volumes[bus_name]), 0.0, 1.0)
	_muted = bool(data.get("muted", false))
