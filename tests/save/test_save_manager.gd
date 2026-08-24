extends TestCase

## Save round-trip, atomic write ve migration testleri (docs/QA_PLAN.md §2.3).

const SLOT := 9


func setup() -> void:
	SaveManager.delete_save(SLOT)


func teardown() -> void:
	SaveManager.delete_save(SLOT)
	GameState.reset()
	ProgressionManager.reset()
	NarrativeManager.reset()


func run() -> void:
	check("temiz baslangic")
	assert_false(SaveManager.has_save(SLOT), "test slotu bos olmali")

	# --- round-trip ---
	check("round-trip")
	GameState.start_level(&"level_test_traversal")
	GameState.selected_character_id = &"asya"
	GameState.world_state.set_flag(&"lever_shaft_c", true)
	GameState.world_state.set_system_state(&"elevator_a", WorldState.SystemState.RESTORED)
	GameState.world_state.mark_panel_repaired(&"panel_b_distribution")
	GameState.discover_room(&"room_shift_office")
	GameState.discover_room(&"room_panel_bay")
	GameState.save_checkpoint(&"room_panel_bay", Vector2(3600.0, -108.0))
	ProgressionManager.award(&"level_first_clear", &"level_test_traversal")
	NarrativeManager.set_flag(&"rescued_emre")
	NarrativeManager.collect_evidence(&"evidence_shift_notes")

	var xp_before := ProgressionManager.xp
	assert_true(SaveManager.save_game(SLOT), "save basarisiz: %s" % SaveManager.last_error)
	assert_true(SaveManager.has_save(SLOT), "save dosyasi olusmadi")

	# Her seyi sifirla, sonra geri yukle.
	GameState.reset()
	ProgressionManager.reset()
	NarrativeManager.reset()
	assert_false(GameState.world_state.get_flag(&"lever_shaft_c"), "reset calismadi")

	assert_true(SaveManager.load_game(SLOT), "load basarisiz: %s" % SaveManager.last_error)
	assert_true(GameState.world_state.get_flag(&"lever_shaft_c"), "flag geri gelmedi")
	assert_equal(
		int(GameState.world_state.get_system_state(&"elevator_a")),
		int(WorldState.SystemState.RESTORED),
		"sistem durumu geri gelmedi"
	)
	assert_true(
		GameState.world_state.is_panel_repaired(&"panel_b_distribution"), "pano durumu geri gelmedi"
	)
	assert_equal(GameState.get_discovered_rooms().size(), 2, "kesfedilen odalar geri gelmedi")
	assert_equal(ProgressionManager.xp, xp_before, "XP geri gelmedi")
	assert_true(NarrativeManager.has_flag(&"rescued_emre"), "story flag geri gelmedi")
	assert_equal(NarrativeManager.evidence_count(), 1, "evidence geri gelmedi")

	check("checkpoint bire bir")
	assert_true(GameState.has_checkpoint(), "checkpoint geri gelmedi")
	assert_equal(
		GameState.get_checkpoint_position(), Vector2(3600.0, -108.0), "checkpoint konumu bozuldu"
	)
	assert_true(GameState.restore_checkpoint(), "checkpoint restore edilemedi")
	assert_true(
		GameState.world_state.is_panel_repaired(&"panel_b_distribution"),
		"checkpoint restore sonrasi pano durumu kayboldu"
	)

	# --- surum ve migration ---
	check("surum alani")
	var payload := SaveManager.build_payload()
	assert_equal(int(payload.get("save_version", -1)), SaveManager.SAVE_VERSION, "save_version yanlis")

	check("migration v0 -> v1")
	var legacy := {"profile": {"xp": 450}}
	var migrated := SaveManager.migrate(legacy)
	assert_false(migrated.is_empty(), "v0 payload migrate edilemedi")
	assert_equal(int(migrated.get("save_version", -1)), SaveManager.SAVE_VERSION, "migration surumu yanlis")
	assert_true(migrated.has("world"), "migration eksik bolum eklemedi")
	assert_equal(int((migrated["profile"] as Dictionary).get("xp", 0)), 450, "migration veriyi kaybetti")

	check("gelecek surum reddi")
	var future := {"save_version": SaveManager.SAVE_VERSION + 5}
	assert_true(
		SaveManager.migrate(future).is_empty(), "motordan yeni save kabul edilmemeli"
	)

	# --- hata yollari ---
	check("bozuk dosya")
	var corrupt_path := SaveManager.slot_path(SLOT)
	var file := FileAccess.open(corrupt_path, FileAccess.WRITE)
	file.store_string("{ bu gecerli json degil")
	file.close()
	assert_false(SaveManager.load_game(SLOT), "bozuk save yuklenmemeliydi")
	assert_false(SaveManager.last_error.is_empty(), "bozuk save icin hata mesaji yok")

	check("olmayan slot")
	SaveManager.delete_save(SLOT)
	assert_false(SaveManager.load_game(SLOT), "olmayan save yuklenmemeliydi")

	check("atomic write — gecici dosya birakilmadi")
	assert_true(SaveManager.save_game(SLOT), "save basarisiz: %s" % SaveManager.last_error)
	assert_false(
		FileAccess.file_exists(SaveManager.slot_path(SLOT) + ".tmp"),
		"atomic write sonrasi .tmp dosyasi kalmis"
	)
	finish()
