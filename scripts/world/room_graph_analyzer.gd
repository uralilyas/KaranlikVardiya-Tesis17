class_name RoomGraphAnalyzer
extends RefCounted

## Softlock analizi (docs/QA_PLAN.md §4).
##
## Erisilebilirlik, gate'lerin ACILMA SIRASI dikkate alinarak bir sabit-nokta yayilimiyla
## hesaplanir: erisilen odalarin sagladigi gate atomlari toplanir, bu atomlarla acilabilen
## baglantilar gezilir, doyuma ulasilana kadar tekrarlanir.
##
## Runtime ile ayrismamasi icin gate kosullari WorldState'in KENDI degerlendiricisiyle
## cozulur; ayri bir parser yoktur.

class Report extends RefCounted:
	var ok: bool = true
	var errors: PackedStringArray = PackedStringArray()
	var warnings: PackedStringArray = PackedStringArray()
	var reachable_rooms: Array[StringName] = []
	var acquired_atoms: PackedStringArray = PackedStringArray()

	func fail(message: String) -> void:
		ok = false
		errors.append(message)

	func warn(message: String) -> void:
		warnings.append(message)

	func summary() -> String:
		if ok:
			return "OK (%d oda erisilebilir)" % reachable_rooms.size()
		return "FAIL: %s" % ", ".join(errors)


static func analyze(level: LevelDefinition) -> Report:
	var report := Report.new()
	if level == null:
		report.fail("level_definition_null")
		return report

	_check_structure(level, report)
	if not report.ok:
		return report

	var reachable := _propagate(level, report)
	report.reachable_rooms = reachable

	if not reachable.has(level.exit_room_id):
		report.fail("cikis odasina ulasilamiyor: %s" % String(level.exit_room_id))

	for room_id in level.room_ids():
		if not reachable.has(room_id):
			report.warn("oda erisilemez durumda: %s" % String(room_id))

	_check_required_panels(level, report)
	_check_character_only_routes(level, report)
	return report


static func _check_structure(level: LevelDefinition, report: Report) -> void:
	var ids := level.room_ids()
	if ids.is_empty():
		report.fail("level'da oda yok")
		return
	var seen: Dictionary = {}
	for room_id in ids:
		if seen.has(room_id):
			report.fail("tekrarlanan oda id: %s" % String(room_id))
		seen[room_id] = true
	if not ids.has(level.start_room_id):
		report.fail("start_room_id level'da yok: %s" % String(level.start_room_id))
	if not ids.has(level.exit_room_id):
		report.fail("exit_room_id level'da yok: %s" % String(level.exit_room_id))

	var probe := WorldState.new()
	for connection in level.connections:
		if connection == null:
			report.fail("null baglanti")
			continue
		if not ids.has(connection.from_room_id):
			report.fail("baglanti bilinmeyen odadan: %s" % String(connection.from_room_id))
		if not ids.has(connection.to_room_id):
			report.fail("baglanti bilinmeyen odaya: %s" % String(connection.to_room_id))
		if not probe.is_condition_well_formed(connection.gate_condition):
			report.fail("gecersiz gate kosulu '%s' (%s -> %s)" % [
				connection.gate_condition,
				String(connection.from_room_id),
				String(connection.to_room_id),
			])


## Sabit-nokta yayilimi: erisilen odalar -> kazanilan atomlar -> yeni acilan baglantilar.
static func _propagate(
	level: LevelDefinition, report: Report, blocked_atoms: PackedStringArray = PackedStringArray()
) -> Array[StringName]:
	var reachable: Array[StringName] = [level.start_room_id]
	var state := WorldState.new()
	var acquired: Dictionary = {}

	var changed := true
	while changed:
		changed = false

		# 1. Erisilen odalarin sagladigi atomlari topla.
		for room_id in reachable:
			var room := level.get_room(room_id)
			if room == null:
				continue
			for atom in room.provides:
				if acquired.has(atom) or blocked_atoms.has(atom):
					continue
				acquired[atom] = true
				_apply_atom(state, atom)
				changed = true

		# 2. Acilan baglantilardan yeni odalara gec.
		for connection in level.connections:
			if connection == null:
				continue
			if not state.evaluate_condition(connection.gate_condition):
				continue
			if reachable.has(connection.from_room_id) and not reachable.has(connection.to_room_id):
				reachable.append(connection.to_room_id)
				changed = true
			if connection.bidirectional \
					and reachable.has(connection.to_room_id) \
					and not reachable.has(connection.from_room_id):
				reachable.append(connection.from_room_id)
				changed = true

	for atom in acquired:
		report.acquired_atoms.append(atom)
	return reachable


## Bir gate atomunu kazanilmis kabul ederek dunya durumuna yazar.
static func _apply_atom(state: WorldState, atom: String) -> void:
	var parts := atom.split(":", true, 1)
	if parts.size() != 2:
		return
	var key := parts[1].strip_edges()
	match parts[0]:
		"flag":
			state.set_flag(StringName(key), true)
		"panel":
			state.mark_panel_repaired(StringName(key))
		"system":
			var spec := key.split("=", true, 1)
			if spec.size() != 2:
				return
			match spec[1].strip_edges().to_upper():
				"OFFLINE":
					state.set_system_state(StringName(spec[0]), WorldState.SystemState.OFFLINE)
				"PARTIAL":
					state.set_system_state(StringName(spec[0]), WorldState.SystemState.PARTIAL)
				"RESTORED":
					state.set_system_state(StringName(spec[0]), WorldState.SystemState.RESTORED)
				"FAULT":
					state.set_system_state(StringName(spec[0]), WorldState.SystemState.FAULT)


## KURAL: bir required panel, KENDISININ actigi kapinin arkasinda olamaz.
## Kanit yontemi: o panelin sagladigi atomlari yok sayarak yayilim yeniden calistirilir;
## panelin odasi yine de erisilebilir olmalidir.
static func _check_required_panels(level: LevelDefinition, report: Report) -> void:
	for panel_id in level.required_panel_ids:
		var atom := "panel:%s" % String(panel_id)
		var host_rooms := level.rooms_providing(atom)
		if host_rooms.is_empty():
			report.fail("required panel hicbir odada saglanmiyor: %s" % String(panel_id))
			continue

		# Panelin sagladigi TUM atomlari bloke et (pano hem panel: hem system: saglayabilir).
		var blocked := PackedStringArray([atom])
		for room_id in host_rooms:
			var room := level.get_room(room_id)
			if room == null:
				continue
			for provided in room.provides:
				if provided.begins_with("system:") and not blocked.has(provided):
					blocked.append(provided)

		var probe_report := Report.new()
		var reachable_without := _propagate(level, probe_report, blocked)
		var any_host_reachable := false
		for room_id in host_rooms:
			if reachable_without.has(room_id):
				any_host_reachable = true
				break
		if not any_host_reachable:
			report.fail(
				"softlock: required panel '%s' kendi actigi gate'in arkasinda (%s)"
				% [String(panel_id), ", ".join(host_rooms.map(func(id: StringName) -> String: return String(id)))]
			)


## KURAL: karakter shortcut'i asla TEK zorunlu rota olamaz.
## Tum character_only baglantilar kaldirildiginda cikis hala erisilebilir olmalidir.
static func _check_character_only_routes(level: LevelDefinition, report: Report) -> void:
	var has_character_only := false
	for connection in level.connections:
		if connection != null and not connection.character_only.is_empty():
			has_character_only = true
			break
	if not has_character_only:
		return

	var stripped := LevelDefinition.new()
	stripped.id = level.id
	stripped.rooms = level.rooms
	stripped.start_room_id = level.start_room_id
	stripped.exit_room_id = level.exit_room_id
	stripped.required_panel_ids = level.required_panel_ids
	var open_connections: Array[RoomConnection] = []
	for connection in level.connections:
		if connection != null and connection.character_only.is_empty():
			open_connections.append(connection)
	stripped.connections = open_connections

	var probe_report := Report.new()
	var reachable := _propagate(stripped, probe_report)
	if not reachable.has(level.exit_room_id):
		report.fail("karakter shortcut'i tek zorunlu rota olmus: Asya ile cikis erisilemiyor")
