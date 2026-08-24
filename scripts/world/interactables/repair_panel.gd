class_name RepairPanel
extends Interactable

## Elektrik dagitim panosu. Onarim tamamlaninca gercek bir dunya sistemi durum degistirir —
## pano ayri bir mini oyun gibi durmaz (docs/GDD.md §3, sutun 1).
##
## IKI MOD:
##   DIRECT_REPAIR  — Faz 1 placeholder. Pano HIC puzzle istemez; onarim sabit sureli
##                    bir is olarak tamamlanir. Runtime'a puzzle ulasmadigi icin
##                    puzzle-safety kurali ihlal edilmez.
##   CIRCUIT_PUZZLE — Faz 2+. Pano yalnizca PuzzleService'ten VALIDATOR PASS etmis bir
##                    tanim alirsa acilir. Alamazsa ACILMAZ; DIRECT_REPAIR'e DUSMEZ.

signal repair_completed(panel_id: StringName, system_id: StringName)
signal puzzle_refused(panel_id: StringName, reason: String)

enum PuzzleMode { DIRECT_REPAIR, CIRCUIT_PUZZLE }

const PROMPT_DONE := "Onarildi"

@export var mode: PuzzleMode = PuzzleMode.DIRECT_REPAIR
## Onarim tamamlaninca RESTORED yapilacak dunya sistemi.
@export var target_system_id: StringName = &""
## CIRCUIT_PUZZLE modunda kullanilacak authored pano yolu (bos = seeded uretim).
@export var authored_puzzle_path: String = ""
@export var difficulty_id: StringName = &"vardiya"

var _repaired: bool = false
var _active_puzzle: CircuitPuzzleDefinition = null


func _ready() -> void:
	super()
	if GameState.world_state.is_panel_repaired(interact_id):
		_repaired = true


func is_repaired() -> bool:
	return _repaired


func get_active_puzzle() -> CircuitPuzzleDefinition:
	return _active_puzzle


func can_interact(_actor: Node) -> bool:
	return not _repaired


func current_prompt() -> String:
	if _repaired:
		return PROMPT_DONE
	return prompt_text if is_gate_open() else Door.PROMPT_LOCKED


func interact(actor: Node) -> void:
	if _repaired:
		return
	if not is_gate_open():
		AudioManager.play_event(&"panel_locked")
		interacted.emit(actor)
		return

	if mode == PuzzleMode.CIRCUIT_PUZZLE and not _acquire_validated_puzzle():
		# Dogrulanmis pano yoksa panoyu ACMA. Bu bilincli bir sessiz basarisizlik degil:
		# sebep loglanir ve sinyal yayilir.
		puzzle_refused.emit(interact_id, PuzzleService.last_failure_reason)
		AudioManager.play_event(&"panel_unavailable")
		interacted.emit(actor)
		return

	if actor is PlayerController:
		(actor as PlayerController).start_repair(interact_id, self)
	else:
		on_repair_completed(actor)
	interacted.emit(actor)


## Validator PASS etmis bir pano al. PASS yoksa false doner ve pano acilmaz.
func _acquire_validated_puzzle() -> bool:
	var request := PuzzleRequest.new()
	request.authored_path = authored_puzzle_path
	request.puzzle_id = interact_id
	request.difficulty_id = difficulty_id
	request.world_system_id = target_system_id
	_active_puzzle = PuzzleService.request_puzzle(request)
	return _active_puzzle != null


## Player onarim state'ini bitirdiginde cagrilir.
func on_repair_completed(_actor: Node) -> void:
	if _repaired:
		return
	_repaired = true
	GameState.world_state.mark_panel_repaired(interact_id)
	if not target_system_id.is_empty():
		GameState.world_state.set_system_state(target_system_id, WorldState.SystemState.RESTORED)
	AudioManager.play_event(&"panel_repaired")
	AudioManager.set_music_intensity(AudioManager.Intensity.TONAL)
	repair_completed.emit(interact_id, target_system_id)
	state_changed.emit()
