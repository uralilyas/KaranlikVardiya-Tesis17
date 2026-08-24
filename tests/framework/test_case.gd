class_name TestCase
extends RefCounted

## Tum test suite'lerinin ortak temeli.
##
## Bir suite `run()` implement eder ve `assert_*` fonksiyonlarini cagirir.
## Suite fizik adimi bekleyecekse `run()` icinde `await` kullanabilir.

class Failure extends RefCounted:
	var test_name: String = ""
	var message: String = ""

	func _init(name: String, text: String) -> void:
		test_name = name
		message = text


var suite_name: String = "suite"
var tree: SceneTree = null
## `--corpus=N` ile gelen seed sayisi. 0 = corpus adimi atlanir.
var corpus_size: int = 0

var passed: int = 0
var failures: Array[Failure] = []
## `run()` sonuna kadar gelindi mi? GDScript'te bir calisma zamani hatasi fonksiyonu
## SESSIZCE yarida keser: kalan assert'ler hic calismaz ama suite yine "PASS" gorunur.
## Her suite sonunda `finish()` cagirir; cagirmadiysa runner bunu HATA sayar.
var completed: bool = false

var _current_check: String = ""


func setup() -> void:
	pass


func teardown() -> void:
	pass


## Alt siniflar burayi doldurur ve sonunda `finish()` cagirir.
func run() -> void:
	pass


## Suite'in sonuna kadar gelindigini isaretler.
func finish() -> void:
	completed = true


func is_passing() -> bool:
	return failures.is_empty() and completed


# --- assert API ----------------------------------------------------------

func check(label: String) -> void:
	_current_check = label


func assert_true(condition: bool, message: String) -> bool:
	if condition:
		passed += 1
		return true
	_fail(message)
	return false


func assert_false(condition: bool, message: String) -> bool:
	return assert_true(not condition, message)


func assert_equal(actual: Variant, expected: Variant, message: String) -> bool:
	if actual == expected:
		passed += 1
		return true
	_fail("%s (beklenen: %s, gelen: %s)" % [message, expected, actual])
	return false


func assert_not_null(value: Variant, message: String) -> bool:
	return assert_true(value != null, message)


func assert_null(value: Variant, message: String) -> bool:
	return assert_true(value == null, message)


func assert_almost_equal(actual: float, expected: float, tolerance: float, message: String) -> bool:
	if absf(actual - expected) <= tolerance:
		passed += 1
		return true
	_fail("%s (beklenen: %.2f ±%.2f, gelen: %.2f)" % [message, expected, tolerance, actual])
	return false


func assert_less_than(actual: float, limit: float, message: String) -> bool:
	if actual < limit:
		passed += 1
		return true
	_fail("%s (%.2f < %.2f degil)" % [message, actual, limit])
	return false


func fail(message: String) -> void:
	_fail(message)


func _fail(message: String) -> void:
	var label := _current_check if not _current_check.is_empty() else suite_name
	failures.append(Failure.new(label, message))


# --- zaman yardimcilari --------------------------------------------------

## `count` fizik adimi bekler.
func step_physics(count: int = 1) -> void:
	for _index in count:
		await tree.physics_frame


## `condition` true olana kadar fizik adimi ilerletir. Timeout'ta false doner.
## Kosul saglanmadan zaman asimina ugramak bir HATADIR; cagiran assert etmelidir.
func wait_until(condition: Callable, max_steps: int = 600) -> bool:
	for _index in max_steps:
		if condition.call():
			return true
		await tree.physics_frame
	return condition.call()
