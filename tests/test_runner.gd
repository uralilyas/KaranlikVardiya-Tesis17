extends SceneTree

## Headless test runner. Tek giris noktasi: tests/run_tests.sh
##
##     godot --headless --path . --fixed-fps 60 -s tests/test_runner.gd -- --suite=traversal
##
## Cikis kodu: 0 = PASS, 1 = FAIL. CI ve Stop hook bu kodu kullanir.

const SUITES: Dictionary = {
	&"boot": "res://tests/smoke/test_boot.gd",
	&"scene_integrity": "res://tests/smoke/test_scene_integrity.gd",
	&"room_graph": "res://tests/smoke/test_room_graph.gd",
	&"traversal": "res://tests/smoke/test_traversal.gd",
	&"save": "res://tests/save/test_save_manager.gd",
	&"progression": "res://tests/progression/test_progression.gd",
	&"circuit_rules": "res://tests/puzzle/test_circuit_rules.gd",
	&"puzzle": "res://tests/puzzle/test_puzzle_service_gate.gd",
}

## Deterministik ve anlamli bir sira: once altyapi, sonra dunya, sonra sistemler.
const SUITE_ORDER: Array[StringName] = [
	&"boot", &"scene_integrity", &"room_graph", &"traversal",
	&"save", &"progression", &"circuit_rules", &"puzzle",
]

## Takilan bir test sonsuza kadar donmemeli: bekci sure asiminda FAIL ile cikar.
const MAX_RUNTIME_MS := 420000

var _started_at_ms: int = 0
var _finished: bool = false


func _initialize() -> void:
	_started_at_ms = Time.get_ticks_msec()
	_run_all.call_deferred()


func _process(_delta: float) -> bool:
	if _finished:
		return false
	if Time.get_ticks_msec() - _started_at_ms > MAX_RUNTIME_MS:
		push_error("test_runner: sure asimi (%d ms). Testlerden biri takildi." % MAX_RUNTIME_MS)
		print("SONUC: FAIL (sure asimi)")
		_finished = true
		quit(1)
	return false


func _run_all() -> void:
	var requested := _requested_suites()
	if requested.is_empty():
		push_error("test_runner: calistirilacak suite yok")
		quit(1)
		return

	print("")
	print("=== KARANLIK VARDIYA — TEST RUNNER ===")
	print("suite sayisi: %d" % requested.size())
	print("")

	var total_passed := 0
	var total_failed := 0
	var failed_suites: PackedStringArray = PackedStringArray()

	for suite_id in requested:
		var script: GDScript = load(SUITES[suite_id])
		var suite: TestCase = script.new() if script != null else null
		if suite == null:
			# Parse hatasi olan bir suite sessizce atlanamaz: kapinin kendisi FAIL olur.
			print("  [FAIL] %-16s  suite yuklenemedi (parse hatasi)" % suite_id)
			total_failed += 1
			failed_suites.append(String(suite_id))
			continue

		suite.suite_name = String(suite_id)
		suite.tree = self
		suite.corpus_size = _corpus_size()

		suite.setup()
		await suite.run()
		suite.teardown()

		if not suite.completed:
			# run() sonuna ulasilmadi: calisma zamani hatasi suite'i yarida kesmis olmali.
			# Bu sessizce gecerse geri kalan tum kontroller kaybolur ve suite yalanci PASS verir.
			suite.fail("suite yarida kesildi — run() tamamlanmadi (calisma zamani hatasi?)")

		total_passed += suite.passed
		total_failed += suite.failures.size()

		if suite.is_passing():
			print("  [PASS] %-16s  %d kontrol" % [suite_id, suite.passed])
		else:
			failed_suites.append(String(suite_id))
			print("  [FAIL] %-16s  %d gecti, %d HATA" % [suite_id, suite.passed, suite.failures.size()])
			for failure in suite.failures:
				print("         ↳ %s: %s" % [failure.test_name, failure.message])

	print("")
	print("--------------------------------------")
	print("TOPLAM: %d gecti, %d hata" % [total_passed, total_failed])
	_finished = true
	if total_failed == 0:
		print("SONUC: PASS")
		print("")
		quit(0)
		return
	print("BASARISIZ SUITE'LER: %s" % ", ".join(failed_suites))
	print("SONUC: FAIL")
	print("")
	quit(1)


## `--corpus=N`: seeded puzzle corpus boyutu. Faz 2 kalite kapisi bunu kullanir.
func _corpus_size() -> int:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--corpus="):
			return maxi(0, int(argument.substr(9)))
	return 0


func _requested_suites() -> Array[StringName]:
	var explicit: Array[StringName] = []
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--suite="):
			for name in argument.substr(8).split(",", false):
				var suite_id := StringName(name.strip_edges())
				if SUITES.has(suite_id):
					explicit.append(suite_id)
				else:
					push_error("test_runner: bilinmeyen suite '%s'" % suite_id)
	if not explicit.is_empty():
		return explicit
	return SUITE_ORDER.duplicate()
