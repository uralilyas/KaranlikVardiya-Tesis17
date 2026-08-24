class_name WorldState
extends RefCounted

## Tesis 17'nin canli dunya durumu: flag'ler, sistem state'leri ve onarilmis panolar.
##
## Gate kosullarinin TEK degerlendiricisidir. Hem runtime (kapi/asansor) hem de softlock
## testi ayni `evaluate_condition()` fonksiyonunu kullanir; ikisi asla ayrisamaz.

signal flag_changed(flag_id: StringName, value: bool)
signal system_state_changed(system_id: StringName, state: SystemState)
signal panel_repaired(panel_id: StringName)

enum SystemState { OFFLINE, PARTIAL, RESTORED, FAULT }

const CONDITION_SEPARATOR := "&&"

var _flags: Dictionary = {}
var _systems: Dictionary = {}
var _repaired_panels: Array[StringName] = []


# --- flags ---------------------------------------------------------------

func set_flag(flag_id: StringName, value: bool = true) -> void:
	if bool(_flags.get(flag_id, false)) == value:
		return
	_flags[flag_id] = value
	flag_changed.emit(flag_id, value)


func get_flag(flag_id: StringName) -> bool:
	return bool(_flags.get(flag_id, false))


func get_flags() -> Dictionary:
	return _flags.duplicate(true)


# --- world systems -------------------------------------------------------

func set_system_state(system_id: StringName, state: SystemState) -> void:
	if int(_systems.get(system_id, SystemState.OFFLINE)) == int(state):
		return
	_systems[system_id] = int(state)
	system_state_changed.emit(system_id, state)


func get_system_state(system_id: StringName) -> SystemState:
	return int(_systems.get(system_id, SystemState.OFFLINE)) as SystemState


func get_systems() -> Dictionary:
	return _systems.duplicate(true)


# --- panels --------------------------------------------------------------

func mark_panel_repaired(panel_id: StringName) -> void:
	if _repaired_panels.has(panel_id):
		return
	_repaired_panels.append(panel_id)
	panel_repaired.emit(panel_id)


func is_panel_repaired(panel_id: StringName) -> bool:
	return _repaired_panels.has(panel_id)


func get_repaired_panels() -> Array[StringName]:
	return _repaired_panels.duplicate()


# --- gate condition grammar ---------------------------------------------

## Bos string her zaman true'dur (serbest gecis).
## Desteklenen atomlar:
##   "flag:lever_shaft_c"
##   "system:elevator_a=RESTORED"
##   "panel:panel_b_distribution"
## Birden fazla atom "&&" ile AND'lenir.
func evaluate_condition(condition: String) -> bool:
	var trimmed := condition.strip_edges()
	if trimmed.is_empty():
		return true
	for atom in trimmed.split(CONDITION_SEPARATOR, false):
		if not _evaluate_atom(atom.strip_edges()):
			return false
	return true


## Bir kosulun sozdizimsel olarak gecerli olup olmadigini bildirir.
## Level review ve room graph testi yazim hatasini sessizce "kapali gate" saymamak icin kullanir.
func is_condition_well_formed(condition: String) -> bool:
	var trimmed := condition.strip_edges()
	if trimmed.is_empty():
		return true
	for raw_atom in trimmed.split(CONDITION_SEPARATOR, false):
		var atom := raw_atom.strip_edges()
		var parts := atom.split(":", true, 1)
		if parts.size() != 2 or parts[1].strip_edges().is_empty():
			return false
		match parts[0]:
			"flag", "panel":
				continue
			"system":
				var spec := parts[1].split("=", true, 1)
				if spec.size() != 2:
					return false
				if _parse_system_state(spec[1].strip_edges()) == null:
					return false
			_:
				return false
	return true


## Bir kosulun bagli oldugu "acilis anahtarlarini" dondurur.
## Softlock testi bunu gate bagimlilik grafigini kurmak icin kullanir.
func condition_requirements(condition: String) -> Array[String]:
	var out: Array[String] = []
	var trimmed := condition.strip_edges()
	if trimmed.is_empty():
		return out
	for raw_atom in trimmed.split(CONDITION_SEPARATOR, false):
		out.append(raw_atom.strip_edges())
	return out


func _evaluate_atom(atom: String) -> bool:
	var parts := atom.split(":", true, 1)
	if parts.size() != 2:
		push_error("WorldState: gecersiz gate kosulu '%s'" % atom)
		return false
	var key := parts[1].strip_edges()
	match parts[0]:
		"flag":
			return get_flag(StringName(key))
		"panel":
			return is_panel_repaired(StringName(key))
		"system":
			var spec := key.split("=", true, 1)
			if spec.size() != 2:
				push_error("WorldState: gecersiz system kosulu '%s'" % atom)
				return false
			var wanted: Variant = _parse_system_state(spec[1].strip_edges())
			if wanted == null:
				push_error("WorldState: bilinmeyen system state '%s'" % spec[1])
				return false
			return int(get_system_state(StringName(spec[0].strip_edges()))) == int(wanted)
		_:
			push_error("WorldState: bilinmeyen kosul tipi '%s'" % parts[0])
			return false


func _parse_system_state(name: String) -> Variant:
	match name.to_upper():
		"OFFLINE":
			return SystemState.OFFLINE
		"PARTIAL":
			return SystemState.PARTIAL
		"RESTORED":
			return SystemState.RESTORED
		"FAULT":
			return SystemState.FAULT
	return null


static func system_state_to_string(state: SystemState) -> String:
	match state:
		SystemState.OFFLINE:
			return "OFFLINE"
		SystemState.PARTIAL:
			return "PARTIAL"
		SystemState.RESTORED:
			return "RESTORED"
		SystemState.FAULT:
			return "FAULT"
	return "OFFLINE"


# --- serialization -------------------------------------------------------

func to_dictionary() -> Dictionary:
	return {
		"flags": _flags.duplicate(true),
		"systems": _systems.duplicate(true),
		"repaired_panels": _repaired_panels.duplicate(),
	}


func from_dictionary(data: Dictionary) -> void:
	_flags.clear()
	_systems.clear()
	_repaired_panels.clear()
	for key in data.get("flags", {}):
		_flags[StringName(key)] = bool(data["flags"][key])
	for key in data.get("systems", {}):
		_systems[StringName(key)] = int(data["systems"][key])
	for panel_id in data.get("repaired_panels", []):
		_repaired_panels.append(StringName(panel_id))


func reset() -> void:
	_flags.clear()
	_systems.clear()
	_repaired_panels.clear()
