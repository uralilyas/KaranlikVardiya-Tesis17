extends TestCase

## FAZ 1 ANA KABUL TESTI.
##
## Bes odali test level'ini bastan sona, scripted input ile gezer ve su kriterleri kanitlar:
##   walk · climb · door interaction · elevator interaction · softlock yok
##
## Ikinci gecis (`art_independence`) ayni rotayi TUM `VisualRoot` node'lari agactan
## silindikten sonra tekrarlar. Boylece "gameplay final art asset'lerine bagimli degil"
## iddiasi pasif bir soz degil, calisma anında kanitlanmis bir olgudur.

const LEVEL_PATH := "res://data/levels/level_test_traversal.tres"
const LEVEL_RUNNER_SCENE := "res://scenes/world/LevelRunner.tscn"

## Cok cömert ust sinirlar: amac hizi olcmek degil, takilmayi yakalamak.
const STEPS_SHORT := 240
const STEPS_LONG := 3000

var _runner: LevelRunner = null
var _player: PlayerController = null
var _input: ScriptedInput = null


func run() -> void:
	check("gecis 1 — normal")
	await _traverse(false)

	check("gecis 2 — art_independence (tum VisualRoot'lar silinmis)")
	await _traverse(true)
	finish()


func teardown() -> void:
	_destroy_level()


# --- ana rota ------------------------------------------------------------

func _traverse(strip_visuals: bool) -> void:
	if not await _build_level(strip_visuals):
		return

	# 0. Baslangic
	assert_equal(
		String(_current_room()), "room_shift_office", "oyuncu vardiya odasinda baslamali"
	)
	assert_true(_player.is_on_floor(), "oyuncu zemine oturmali (spawn dusmesi tamamlanmadi)")

	# 1. WALK — vardiya odasindan kapiya
	var reached_door := await _walk_until(
		1.0, func() -> bool: return _target_id() == &"door_lobby_b", STEPS_LONG
	)
	if not assert_true(reached_door, "WALK: lobi kapisina ulasilamadi"):
		return _destroy_level()
	assert_true(
		_player.global_position.x > 1200.0,
		"WALK: oyuncu yeterince ilerlemedi (x=%.0f)" % _player.global_position.x
	)

	# 2. DOOR — kilitsiz kapi etkileşimle acilir
	var lobby_door := _runner.find_interactable(&"door_lobby_b") as Door
	if not assert_not_null(lobby_door, "lobi kapisi bulunamadi"):
		return _destroy_level()
	assert_false(lobby_door.is_open(), "lobi kapisi baslangicta kapali olmali")
	await _press_interact()
	assert_true(
		await wait_until(func() -> bool: return lobby_door.is_open(), STEPS_SHORT),
		"DOOR: lobi kapisi acilmadi"
	)

	var entered_corridor := await _walk_until(
		1.0, func() -> bool: return _current_room() == &"room_dark_corridor", STEPS_LONG
	)
	assert_true(entered_corridor, "DOOR: kapidan gecip koridora girilemedi")

	# 3. CLIMB — merdiven sutununa yuru, tirman
	var at_ladder := await _walk_until(
		1.0, func() -> bool: return _player.global_position.x >= 2830.0, STEPS_LONG
	)
	if not assert_true(at_ladder, "CLIMB: merdivene ulasilamadi"):
		return _destroy_level()
	assert_true(_player.can_climb(), "CLIMB: merdiven alani algilanmadi")

	_input.vertical_axis = 1.0
	var climbed := await wait_until(
		func() -> bool: return _current_room() == &"room_service_shaft" and _player.is_on_floor(),
		STEPS_LONG
	)
	_input.vertical_axis = 0.0
	await step_physics(5)
	if not assert_true(climbed, "CLIMB: servis saftina cikilamadi (y=%.0f)" % _player.global_position.y):
		return _destroy_level()
	assert_true(
		_player.global_position.y < 0.0,
		"CLIMB: oyuncu ust kata gecmedi (y=%.0f)" % _player.global_position.y
	)

	# 4. GATE — kaldirac servis kapisini acilabilir yapar
	var service_door := _runner.find_interactable(&"door_service_c") as Door
	if not assert_not_null(service_door, "servis kapisi bulunamadi"):
		return _destroy_level()
	assert_false(
		service_door.is_gate_open(), "servis kapisi kaldirac cekilmeden acilabilir olmamali"
	)

	var at_lever := await _walk_until(
		-1.0, func() -> bool: return _target_id() == &"lever_shaft_c", STEPS_LONG
	)
	if not assert_true(at_lever, "GATE: kaldirac'a ulasilamadi"):
		return _destroy_level()
	await _press_interact()
	assert_true(
		await wait_until(
			func() -> bool: return GameState.world_state.get_flag(&"lever_shaft_c"), STEPS_SHORT
		),
		"GATE: kaldirac flag'i set edilmedi"
	)
	assert_true(service_door.is_gate_open(), "GATE: kaldirac sonrasi kapi acilabilir olmali")

	# 5. DOOR (kilitli → acik)
	var at_service_door := await _walk_until(
		1.0, func() -> bool: return _target_id() == &"door_service_c", STEPS_LONG
	)
	if not assert_true(at_service_door, "DOOR: servis kapisina ulasilamadi"):
		return _destroy_level()
	await _press_interact()
	assert_true(
		await wait_until(func() -> bool: return service_door.is_open(), STEPS_SHORT),
		"DOOR: servis kapisi acilmadi"
	)

	var entered_panel_bay := await _walk_until(
		1.0, func() -> bool: return _current_room() == &"room_panel_bay", STEPS_LONG
	)
	if not assert_true(entered_panel_bay, "DOOR: pano odasina girilemedi"):
		return _destroy_level()

	# 6. PANO — onarim gercek bir dunya sistemini degistirir
	var elevator := _runner.find_interactable(&"elevator_a") as Elevator
	if not assert_not_null(elevator, "asansor bulunamadi"):
		return _destroy_level()
	assert_false(elevator.is_gate_open(), "asansor pano onarilmadan enerjili olmamali")

	var at_panel := await _walk_until(
		1.0, func() -> bool: return _target_id() == &"panel_b_distribution", STEPS_LONG
	)
	if not assert_true(at_panel, "PANO: panoya ulasilamadi"):
		return _destroy_level()
	await _press_interact()
	assert_true(
		await wait_until(
			func() -> bool: return GameState.world_state.is_panel_repaired(&"panel_b_distribution"),
			STEPS_SHORT
		),
		"PANO: onarim tamamlanmadi"
	)
	assert_equal(
		int(GameState.world_state.get_system_state(&"elevator_a")),
		int(WorldState.SystemState.RESTORED),
		"PANO: asansor sistemi RESTORED olmali"
	)
	assert_true(elevator.is_gate_open(), "PANO: onarim sonrasi asansor enerjili olmali")

	# 7. ELEVATOR — makine salonuna cikis
	var at_elevator := await _walk_until(
		1.0, func() -> bool: return _target_id() == &"elevator_a", STEPS_LONG
	)
	if not assert_true(at_elevator, "ELEVATOR: asansore ulasilamadi"):
		return _destroy_level()
	await _press_interact()
	assert_true(
		await wait_until(
			func() -> bool: return _current_room() == &"room_machine_hall", STEPS_LONG
		),
		"ELEVATOR: makine salonuna cikilamadi"
	)
	await step_physics(30)
	assert_true(_player.is_on_floor(), "ELEVATOR: varista oyuncu zemine oturmali")

	# 8. Bes odanin tamami gezildi mi?
	var discovered := GameState.get_discovered_rooms()
	assert_equal(discovered.size(), 5, "bes odanin tamami kesfedilmeliydi: %s" % str(discovered))

	# 9. Checkpoint yazildi mi?
	assert_true(GameState.has_checkpoint(), "makine salonu checkpoint'i kaydedilmedi")

	_destroy_level()


# --- level kurulumu ------------------------------------------------------

func _build_level(strip_visuals: bool) -> bool:
	_destroy_level()
	var level: LevelDefinition = load(LEVEL_PATH)
	if not assert_not_null(level, "LevelDefinition yuklenemedi"):
		return false

	var packed: PackedScene = load(LEVEL_RUNNER_SCENE)
	if not assert_not_null(packed, "LevelRunner sahnesi yuklenemedi"):
		return false

	_runner = packed.instantiate() as LevelRunner
	_runner.level_definition = level
	_runner.spawn_camera = false
	tree.root.add_child(_runner)
	await step_physics(2)

	_player = _runner.player
	if not assert_not_null(_player, "oyuncu olusturulamadi"):
		return false

	if strip_visuals:
		var removed := _strip_visual_roots(_runner)
		assert_true(removed > 0, "art_independence: silinecek VisualRoot bulunamadi")

	_input = ScriptedInput.new()
	_player.input = _input

	# Spawn dusmesinin oturmasini bekle.
	await wait_until(func() -> bool: return _player.is_on_floor(), STEPS_SHORT)
	return true


func _destroy_level() -> void:
	if is_instance_valid(_runner):
		_runner.free()
	_runner = null
	_player = null
	_input = null


## Agactaki tum gorsel katmanlari siler. Geriye yalnizca authored collision ve
## etkileşim verisi kalir.
func _strip_visual_roots(node: Node) -> int:
	var removed := 0
	for child in node.get_children():
		if child.name == "VisualRoot":
			node.remove_child(child)
			child.free()
			removed += 1
		else:
			removed += _strip_visual_roots(child)
	return removed


# --- girdi yardimcilari --------------------------------------------------

func _walk_until(direction: float, condition: Callable, max_steps: int) -> bool:
	_input.move_axis = direction
	var reached := await wait_until(condition, max_steps)
	_input.move_axis = 0.0
	await step_physics(4)
	return reached


func _press_interact() -> void:
	_input.press_interact()
	await step_physics(3)


func _target_id() -> StringName:
	if _player == null:
		return &""
	var target := _player.interaction_detector.get_current_target()
	return target.interact_id if target != null else &""


func _current_room() -> StringName:
	if _runner == null or _player == null:
		return &""
	return _runner.room_at_position(_player.global_position)
