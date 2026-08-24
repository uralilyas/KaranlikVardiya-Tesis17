extends TestCase

## Softlock testi (docs/QA_PLAN.md §4).
##
## Sadece "PASS veriyor mu" diye bakmaz; analizin GERCEKTEN softlock yakaladigini de
## kanitlar: bilincli olarak bozulmus bir graph'in FAIL vermesi beklenir. Aksi hâlde
## test kendini dogrulayan bos bir kapi olurdu.

const LEVEL_PATH := "res://data/levels/level_test_traversal.tres"


func run() -> void:
	var level: LevelDefinition = load(LEVEL_PATH)
	check("level yukleme")
	if not assert_not_null(level, "LevelDefinition yuklenemedi: %s" % LEVEL_PATH):
		return

	check("graph yapisi")
	assert_equal(level.rooms.size(), 5, "level 5 oda icermeli")
	assert_equal(level.connections.size(), 4, "level 4 baglanti icermeli")
	assert_equal(String(level.start_room_id), "room_shift_office", "baslangic odasi yanlis")
	assert_equal(String(level.exit_room_id), "room_machine_hall", "cikis odasi yanlis")

	check("softlock analizi")
	var report := RoomGraphAnalyzer.analyze(level)
	assert_true(report.ok, "softlock analizi FAIL: %s" % ", ".join(report.errors))
	assert_equal(report.reachable_rooms.size(), 5, "5 odanin tamami erisilebilir olmali")
	assert_true(report.warnings.is_empty(), "uyari: %s" % ", ".join(report.warnings))

	check("gate zinciri")
	assert_true(
		report.acquired_atoms.has("flag:lever_shaft_c"),
		"kaldirac flag'i kazanilmis atomlar arasinda yok"
	)
	assert_true(
		report.acquired_atoms.has("panel:panel_b_distribution"),
		"ana pano kazanilmis atomlar arasinda yok"
	)

	check("required panel kurali")
	for panel_id in level.required_panel_ids:
		assert_false(
			level.rooms_providing("panel:%s" % String(panel_id)).is_empty(),
			"required panel hicbir odada saglanmiyor: %s" % panel_id
		)

	# --- analizorun kendisi calisiyor mu? ---
	check("negatif kontrol: erisilemez cikis")
	var broken := _clone_level(level)
	broken.connections = _connections_without(level, &"door_service_c")
	var broken_report := RoomGraphAnalyzer.analyze(broken)
	assert_false(broken_report.ok, "kirik graph FAIL vermeliydi (cikis erisilemez)")

	check("negatif kontrol: panel kendi kapisinin arkasinda")
	var trapped := _clone_level(level)
	trapped.connections = _connections_with_gate(
		level, &"door_service_c", "panel:panel_b_distribution"
	)
	var trapped_report := RoomGraphAnalyzer.analyze(trapped)
	assert_false(
		trapped_report.ok,
		"panel kendi actigi kapinin arkasindayken FAIL vermeliydi"
	)

	check("negatif kontrol: gecersiz gate sozdizimi")
	var malformed := _clone_level(level)
	malformed.connections = _connections_with_gate(level, &"door_service_c", "flagXlever_shaft_c")
	var malformed_report := RoomGraphAnalyzer.analyze(malformed)
	assert_false(malformed_report.ok, "gecersiz gate sozdizimi FAIL vermeliydi")
	finish()


func _clone_level(source: LevelDefinition) -> LevelDefinition:
	var copy := LevelDefinition.new()
	copy.id = source.id
	copy.rooms = source.rooms
	copy.connections = source.connections
	copy.start_room_id = source.start_room_id
	copy.exit_room_id = source.exit_room_id
	copy.required_panel_ids = source.required_panel_ids
	return copy


func _connections_without(source: LevelDefinition, interact_id: StringName) -> Array[RoomConnection]:
	var out: Array[RoomConnection] = []
	for connection in source.connections:
		if connection.interact_id != interact_id:
			out.append(connection)
	return out


func _connections_with_gate(
	source: LevelDefinition, interact_id: StringName, gate: String
) -> Array[RoomConnection]:
	var out: Array[RoomConnection] = []
	for connection in source.connections:
		if connection.interact_id != interact_id:
			out.append(connection)
			continue
		var replaced := RoomConnection.new()
		replaced.from_room_id = connection.from_room_id
		replaced.to_room_id = connection.to_room_id
		replaced.kind = connection.kind
		replaced.gate_condition = gate
		replaced.bidirectional = connection.bidirectional
		replaced.interact_id = connection.interact_id
		out.append(replaced)
	return out
