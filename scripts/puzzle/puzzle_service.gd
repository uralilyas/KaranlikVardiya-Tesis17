class_name PuzzleService
extends RefCounted

## Runtime'in pano almasinin TEK kapisi.
##
## DEGISMEZ KURAL (.claude/rules/puzzle-safety.md):
## Hicbir cagiran bu siniftaki zinciri atlayamaz. `request_puzzle()` yalnizca validator
## PASS vermis bir tanim dondurur; PASS yoksa `null` doner ve sahne pano ACILMAZ.
##
##     generate -> scramble -> validate -> score difficulty -> expose

## Validator FAIL ederse kac farkli seed denenir.
const MAX_ATTEMPTS := 32

static var last_failure_reason: String = ""
static var last_validation: PuzzleValidationResult = null
static var attempts_used: int = 0

## "Generator henuz yok" bilinen bir durumdur; her istekte degil, surec basina bir kez loglanir.
static var _generator_notice_logged: bool = false


## Dogrulanmis bir pano dondurur; dogrulanamiyorsa null.
static func request_puzzle(request: PuzzleRequest) -> CircuitPuzzleDefinition:
	last_failure_reason = ""
	last_validation = null
	attempts_used = 0

	if request == null:
		last_failure_reason = "request_null"
		push_error("PuzzleService: istek null")
		return null

	var validator := PuzzleValidator.new()
	var scorer := DifficultyScorer.new()

	# Authored pano: tek deneme, ayni kalite kapisi.
	if not request.authored_path.is_empty():
		attempts_used = 1
		var authored := _load_authored(request.authored_path)
		if authored == null:
			last_failure_reason = "authored_load_failed:%s" % request.authored_path
			push_error("PuzzleService: authored pano yuklenemedi: %s" % request.authored_path)
			return null
		return _validate_and_finalize(authored, request, validator, scorer)

	# Seeded pano: FAIL eden seed discard edilir, yenisi denenir.
	var generator := PuzzleGenerator.new()
	if not generator.is_implemented:
		# Generator kategorik olarak uretemiyorsa 32 seed denemenin anlami yok.
		# Onemli olan degismiyor: runtime pano ALMAZ.
		last_failure_reason = "generator_not_implemented"
		if not _generator_notice_logged:
			_generator_notice_logged = true
			push_error("PuzzleService: generator henuz uygulanmadi (Faz 2). Seeded pano verilmeyecek.")
		return null

	for attempt in MAX_ATTEMPTS:
		attempts_used = attempt + 1
		var candidate := generator.generate(request, request.seed_value + attempt)
		if candidate == null:
			last_failure_reason = "generator_returned_null"
			continue
		var finalized := _validate_and_finalize(candidate, request, validator, scorer)
		if finalized != null:
			return finalized

	push_error(
		"PuzzleService: %d denemede dogrulanmis pano uretilemedi (son sebep: %s). Sahne pano ACILMAYACAK."
		% [attempts_used, last_failure_reason]
	)
	return null


## Bir tanimin kapidan gecip gecemeyecegini, yan etkisiz olarak bildirir.
## Testler ve /verify-puzzle bunu kullanir.
static func inspect(definition: CircuitPuzzleDefinition) -> PuzzleValidationResult:
	return PuzzleValidator.new().validate(definition)


static func _validate_and_finalize(
	definition: CircuitPuzzleDefinition,
	request: PuzzleRequest,
	validator: PuzzleValidator,
	scorer: DifficultyScorer
) -> CircuitPuzzleDefinition:
	var result := validator.validate(definition)
	last_validation = result
	if not result.valid:
		last_failure_reason = result.reason
		return null

	if result.minimum_actions < request.min_actions or result.minimum_actions > request.max_actions:
		last_failure_reason = "action_band:%d not in [%d,%d]" % [
			result.minimum_actions, request.min_actions, request.max_actions,
		]
		return null

	definition.difficulty_score = scorer.score(definition, result)
	if not request.puzzle_id.is_empty():
		definition.id = request.puzzle_id
	if not request.world_system_id.is_empty():
		definition.world_system_id = request.world_system_id
	return definition


static func _load_authored(path: String) -> CircuitPuzzleDefinition:
	if not ResourceLoader.exists(path):
		return null
	var resource := load(path) as CircuitPuzzleDefinition
	if resource == null:
		return null
	# Kopya dondur: authored kaynak paylasimlidir, runtime durumu onu kirletmemeli.
	return resource.duplicate_definition()
