extends SceneTree

## Faz 1 traversal test level'inin AUTHORING kaynagi.
##
## Bu arac `data/rooms/*.tres` ve `data/levels/level_test_traversal.tres` dosyalarini uretir.
## Uretilen .tres dosyalari runtime'in tek dogru kaynagidir; level'i degistirmek icin bu
## dosya duzenlenir ve arac yeniden calistirilir:
##
##     godot --headless --path . -s tools/build_test_level.gd
##
## Uretim level'leri Faz 5'ten itibaren editorde authored edilir; bu arac yalnizca sistem
## dogrulama level'i icindir.

const ROOM_SIZE := Vector2(1600.0, 720.0)
const FLOOR_TOP := 660.0
const FLOOR_HEIGHT := 60.0
const CEILING_HEIGHT := 40.0
const WALL_WIDTH := 40.0
## Oyuncu kapsulunun yari yuksekligi — ayaklar zemine degdiginde merkez bu kadar yukarida durur.
const PLAYER_HALF_HEIGHT := 48.0

const ROOM_DIR := "res://data/rooms"
const LEVEL_PATH := "res://data/levels/level_test_traversal.tres"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ROOM_DIR)
	DirAccess.make_dir_recursive_absolute("res://data/levels")

	var shift_office := _build_shift_office()
	var dark_corridor := _build_dark_corridor()
	var service_shaft := _build_service_shaft()
	var panel_bay := _build_panel_bay()
	var machine_hall := _build_machine_hall()

	# Odalar once diske yazilir ve yollari devralir; boylece level tanimi onlari KOPYALAMAZ,
	# ext_resource olarak REFERANS eder. Tek kaynak ilkesi bunu gerektirir.
	for room in [shift_office, dark_corridor, service_shaft, panel_bay, machine_hall]:
		_save(room, "%s/%s.tres" % [ROOM_DIR, String(room.id)])

	var level := LevelDefinition.new()
	level.id = &"level_test_traversal"
	level.display_name = "Traversal Doğrulama Hattı"
	level.region = "B-Kat Servis"
	level.campaign_level = 0
	level.start_room_id = shift_office.id
	level.exit_room_id = machine_hall.id
	level.required_panel_ids = [&"panel_b_distribution"]
	level.narrative_beats = [&"merkez_intro_01"]
	level.score_par_seconds = 240

	level.rooms = [
		_entry(shift_office, Vector2(0.0, 0.0)),
		_entry(dark_corridor, Vector2(1600.0, 0.0)),
		_entry(service_shaft, Vector2(1600.0, -720.0)),
		_entry(panel_bay, Vector2(3200.0, -720.0)),
		_entry(machine_hall, Vector2(3200.0, -1440.0)),
	]

	level.connections = [
		_connection(shift_office.id, dark_corridor.id, RoomConnection.Kind.DOOR, "", &"door_lobby_b"),
		_connection(dark_corridor.id, service_shaft.id, RoomConnection.Kind.CLIMB, "", &"ladder_shaft_c"),
		_connection(
			service_shaft.id, panel_bay.id, RoomConnection.Kind.DOOR,
			"flag:lever_shaft_c", &"door_service_c"
		),
		_connection(
			panel_bay.id, machine_hall.id, RoomConnection.Kind.ELEVATOR,
			"system:elevator_a=RESTORED", &"elevator_a"
		),
	]

	_save(level, LEVEL_PATH)
	print("Traversal level uretildi: %s (%d oda, %d baglanti)" % [
		LEVEL_PATH, level.rooms.size(), level.connections.size(),
	])
	quit(0)


# --- odalar --------------------------------------------------------------

## R01 — Vardiya Odasi: guvenli bakim odasi, checkpoint ve baslangic.
func _build_shift_office() -> RoomDefinition:
	var room := RoomDefinition.new()
	room.id = &"room_shift_office"
	room.display_name = "Vardiya Odası"
	room.room_type = RoomDefinition.RoomType.SAFE_MAINTENANCE
	room.region = "Ofis/Yönetim"
	room.size = ROOM_SIZE
	room.solid_rects = _shell(true, false)
	room.spawn_point = Vector2(240.0, FLOOR_TOP - PLAYER_HALF_HEIGHT)

	var checkpoint := InteractablePlacement.new()
	checkpoint.kind = InteractablePlacement.Kind.CHECKPOINT
	checkpoint.interact_id = &"checkpoint_shift_office"
	checkpoint.position = Vector2(420.0, FLOOR_TOP - 80.0)
	checkpoint.size = Vector2(200.0, 200.0)

	var terminal := InteractablePlacement.new()
	terminal.kind = InteractablePlacement.Kind.TERMINAL
	terminal.interact_id = &"terminal_shift_notes"
	terminal.position = Vector2(760.0, FLOOR_TOP - PLAYER_HALF_HEIGHT)
	terminal.size = Vector2(80.0, 140.0)
	terminal.prompt_text = "E — Terminal"
	terminal.narrative_entry_id = &"shift_notes_01"

	# Kapi odanin sag kenarinda durur; koridora acilan tek gecis budur.
	var door := InteractablePlacement.new()
	door.kind = InteractablePlacement.Kind.DOOR
	door.interact_id = &"door_lobby_b"
	door.position = Vector2(ROOM_SIZE.x, FLOOR_TOP - 100.0)
	door.size = Vector2(40.0, 200.0)
	door.prompt_text = "E — Kapı"
	door.flag_id = &"door_lobby_b_open"

	room.interactables = [checkpoint, terminal, door]
	room.provides = []
	return room


## R02 — Karanlik Koridor: gecis koridoru, servis saftina merdiven.
func _build_dark_corridor() -> RoomDefinition:
	var room := RoomDefinition.new()
	room.id = &"room_dark_corridor"
	room.display_name = "Karanlık Koridor"
	room.room_type = RoomDefinition.RoomType.TRANSIT_CORRIDOR
	room.region = "Ofis/Yönetim"
	room.size = ROOM_SIZE
	room.solid_rects = _shell(false, true)
	room.spawn_point = Vector2(120.0, FLOOR_TOP - PLAYER_HALF_HEIGHT)
	room.provides = []
	return room


## R03 — Servis Safti: dikey baglanti + servis kapisini acan kaldirac.
func _build_service_shaft() -> RoomDefinition:
	var room := RoomDefinition.new()
	room.id = &"room_service_shaft"
	room.display_name = "Servis Şaftı"
	room.room_type = RoomDefinition.RoomType.VERTICAL_SHAFT
	room.region = "Ofis/Yönetim"
	room.size = ROOM_SIZE
	room.solid_rects = _shell(true, false)
	room.spawn_point = Vector2(1240.0, FLOOR_TOP - PLAYER_HALF_HEIGHT)
	# Servis safti KESINTISIZ tek bir sutundur ve iki kat boyunca uzanir: ust ucu bu odanin
	# doseme kotunun uzerinde, alt ucu asagidaki koridorun ayakta durma kotunda biter.
	# Sutunu tek parca tutmak sart: parcali alanlarda oyuncu bir parcanin ucunda sikisir.
	room.climb_rects = [Rect2(
		1200.0, 520.0, 80.0, ROOM_SIZE.y + (FLOOR_TOP - PLAYER_HALF_HEIGHT) - 520.0
	)]

	var lever := InteractablePlacement.new()
	lever.kind = InteractablePlacement.Kind.LEVER
	lever.interact_id = &"lever_shaft_c"
	lever.position = Vector2(700.0, FLOOR_TOP - PLAYER_HALF_HEIGHT)
	lever.size = Vector2(90.0, 160.0)
	lever.prompt_text = "E — Servis Kaldıracı"
	lever.flag_id = &"lever_shaft_c"

	var door := InteractablePlacement.new()
	door.kind = InteractablePlacement.Kind.DOOR
	door.interact_id = &"door_service_c"
	door.position = Vector2(ROOM_SIZE.x, FLOOR_TOP - 100.0)
	door.size = Vector2(40.0, 200.0)
	door.prompt_text = "E — Servis Kapısı"
	door.gate_condition = "flag:lever_shaft_c"

	room.interactables = [lever, door]
	# Kaldirac bu odada; kendi actigi kapinin ARKASINDA degil.
	room.provides = ["flag:lever_shaft_c"]
	return room


## R04 — Pano Odasi: ana pano ve asansor cagri noktasi.
func _build_panel_bay() -> RoomDefinition:
	var room := RoomDefinition.new()
	room.id = &"room_panel_bay"
	room.display_name = "Pano Odası"
	room.room_type = RoomDefinition.RoomType.PANEL_ROOM
	room.region = "Ofis/Yönetim"
	room.size = ROOM_SIZE
	room.solid_rects = _shell(false, true)
	room.spawn_point = Vector2(200.0, FLOOR_TOP - PLAYER_HALF_HEIGHT)

	var panel := InteractablePlacement.new()
	panel.kind = InteractablePlacement.Kind.REPAIR_PANEL
	panel.interact_id = &"panel_b_distribution"
	panel.position = Vector2(400.0, FLOOR_TOP - PLAYER_HALF_HEIGHT)
	panel.size = Vector2(110.0, 190.0)
	panel.prompt_text = "E — Pano Onar"
	panel.target_system_id = &"elevator_a"

	var elevator := InteractablePlacement.new()
	elevator.kind = InteractablePlacement.Kind.ELEVATOR
	elevator.interact_id = &"elevator_a"
	elevator.position = Vector2(1200.0, FLOOR_TOP - PLAYER_HALF_HEIGHT)
	elevator.size = Vector2(140.0, 210.0)
	elevator.prompt_text = "E — Asansör"
	elevator.gate_condition = "system:elevator_a=RESTORED"
	elevator.target_system_id = &"elevator_a"
	# Ust durak bir kat yukarida: 720 px.
	elevator.vector_param = Vector2(0.0, -720.0)

	room.interactables = [panel, elevator]
	# Pano bu odada; asansorun ARKASINDA degil.
	room.provides = ["panel:panel_b_distribution", "system:elevator_a=RESTORED"]
	return room


## R05 — Makine Salonu: onarim odulunun fiziksel karsiligi ve level cikisi.
func _build_machine_hall() -> RoomDefinition:
	var room := RoomDefinition.new()
	room.id = &"room_machine_hall"
	room.display_name = "Makine Salonu"
	room.room_type = RoomDefinition.RoomType.MACHINE_ROOM
	room.region = "Ofis/Yönetim"
	room.size = ROOM_SIZE
	room.solid_rects = _shell(true, true)
	room.spawn_point = Vector2(1200.0, FLOOR_TOP - PLAYER_HALF_HEIGHT)

	var checkpoint := InteractablePlacement.new()
	checkpoint.kind = InteractablePlacement.Kind.CHECKPOINT
	checkpoint.interact_id = &"checkpoint_machine_hall"
	checkpoint.position = Vector2(1200.0, FLOOR_TOP - 90.0)
	checkpoint.size = Vector2(260.0, 240.0)

	room.interactables = [checkpoint]
	room.provides = []
	return room


# --- yardimcilar ---------------------------------------------------------

## Odanin kabugu: doseme + tavan + istege bagli yan duvarlar.
## Duvarsiz kenar komsu odaya acilan gecistir.
func _shell(left_wall: bool, right_wall: bool) -> Array[Rect2]:
	var rects: Array[Rect2] = [
		Rect2(0.0, FLOOR_TOP, ROOM_SIZE.x, FLOOR_HEIGHT),
		Rect2(0.0, 0.0, ROOM_SIZE.x, CEILING_HEIGHT),
	]
	if left_wall:
		rects.append(Rect2(0.0, CEILING_HEIGHT, WALL_WIDTH, FLOOR_TOP - CEILING_HEIGHT))
	if right_wall:
		rects.append(Rect2(
			ROOM_SIZE.x - WALL_WIDTH, CEILING_HEIGHT, WALL_WIDTH, FLOOR_TOP - CEILING_HEIGHT
		))
	return rects


func _entry(room: RoomDefinition, offset: Vector2) -> RoomEntry:
	var entry := RoomEntry.new()
	entry.room = room
	entry.world_offset = offset
	return entry


func _connection(
	from_id: StringName, to_id: StringName, kind: RoomConnection.Kind,
	gate: String, interact_id: StringName
) -> RoomConnection:
	var connection := RoomConnection.new()
	connection.from_room_id = from_id
	connection.to_room_id = to_id
	connection.kind = kind
	connection.gate_condition = gate
	connection.interact_id = interact_id
	connection.bidirectional = true
	return connection


func _save(resource: Resource, path: String) -> void:
	var error := ResourceSaver.save(resource, path, ResourceSaver.FLAG_CHANGE_PATH)
	if error != OK:
		push_error("build_test_level: kaydedilemedi %s (%s)" % [path, error_string(error)])
		quit(1)
		return
	# Yolu devral: bundan sonra bu kaynaga referans veren her .tres onu ext_resource yazar.
	resource.take_over_path(path)
