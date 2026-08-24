extends Node

## Autoload: story flag, evidence, dialogue kuyrugu, ending uygunlugu.
##
## Sahip oldugu: flag/evidence muhasebesi ve ending kosullari.
## Sahip OLMADIGI: ses calma implementasyonu (AudioManager), UI.

signal flag_set(flag_id: StringName)
signal evidence_collected(evidence_id: StringName, total: int)
signal dialogue_queued(entry_id: StringName)
signal dialogue_finished(entry_id: StringName)

enum Ending { NONE, CUT_ISOLATE, CONNECT_CONTINUE, CONTROLLED_RESTART }

## True ending icin gereken ana kanit orani (docs/NARRATIVE_BIBLE.md §6).
const TRUE_ENDING_EVIDENCE_RATIO := 0.8
const TRUE_ENDING_SECURITY_PANELS := 3

var total_evidence_in_campaign: int = 0

var _flags: Dictionary = {}
var _evidence: Array[StringName] = []
var _played_entries: Dictionary = {}
var _dialogue_queue: Array[StringName] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# --- flags ---------------------------------------------------------------

func set_flag(flag_id: StringName) -> void:
	if _flags.has(flag_id):
		return
	_flags[flag_id] = true
	flag_set.emit(flag_id)
	ProgressionManager.refresh_unlocks()


func has_flag(flag_id: StringName) -> bool:
	return _flags.has(flag_id)


# --- evidence ------------------------------------------------------------

func collect_evidence(evidence_id: StringName) -> bool:
	if evidence_id.is_empty() or _evidence.has(evidence_id):
		return false
	_evidence.append(evidence_id)
	evidence_collected.emit(evidence_id, _evidence.size())
	return true


func evidence_count() -> int:
	return _evidence.size()


func evidence_ratio() -> float:
	if total_evidence_in_campaign <= 0:
		return 0.0
	return float(_evidence.size()) / float(total_evidence_in_campaign)


# --- dialogue ------------------------------------------------------------

## Bir anlati girdisi replay'de duplicate flag uretmez: her id yalnizca bir kez calisir.
func queue_entry(entry_id: StringName) -> bool:
	if entry_id.is_empty() or _played_entries.has(entry_id):
		return false
	_played_entries[entry_id] = true
	_dialogue_queue.append(entry_id)
	dialogue_queued.emit(entry_id)
	return true


func has_played(entry_id: StringName) -> bool:
	return _played_entries.has(entry_id)


func pop_next_entry() -> StringName:
	if _dialogue_queue.is_empty():
		return &""
	var entry_id: StringName = _dialogue_queue.pop_front()
	dialogue_finished.emit(entry_id)
	return entry_id


func pending_dialogue_count() -> int:
	return _dialogue_queue.size()


# --- ending eligibility --------------------------------------------------

## True ending: ana kanitlarin %80'i + Selin'in uc gizli guvenlik paneli + final diagnostik puzzle.
func is_true_ending_available() -> bool:
	if evidence_ratio() < TRUE_ENDING_EVIDENCE_RATIO:
		return false
	if security_panels_found() < TRUE_ENDING_SECURITY_PANELS:
		return false
	return has_flag(&"final_diagnostic_complete")


func security_panels_found() -> int:
	var found := 0
	for index in range(1, TRUE_ENDING_SECURITY_PANELS + 1):
		if has_flag(StringName("selin_security_panel_%d" % index)):
			found += 1
	return found


func available_endings() -> Array[Ending]:
	var endings: Array[Ending] = []
	if has_flag(&"campaign_main_complete"):
		endings.append(Ending.CUT_ISOLATE)
		endings.append(Ending.CONNECT_CONTINUE)
	if is_true_ending_available():
		endings.append(Ending.CONTROLLED_RESTART)
	return endings


func to_dictionary() -> Dictionary:
	return {
		"story_flags": _flags.duplicate(true),
		"evidence_ids": _evidence.map(func(id: StringName) -> String: return String(id)),
		"played_entries": _played_entries.duplicate(true),
		"total_evidence": total_evidence_in_campaign,
		"highest_level": ProgressionManager.highest_level_reached,
	}


func from_dictionary(data: Dictionary) -> void:
	_flags.clear()
	for key in data.get("story_flags", {}):
		_flags[StringName(key)] = true
	_evidence.clear()
	for id in data.get("evidence_ids", []):
		_evidence.append(StringName(id))
	_played_entries.clear()
	for key in data.get("played_entries", {}):
		_played_entries[StringName(key)] = true
	total_evidence_in_campaign = int(data.get("total_evidence", 0))
	_dialogue_queue.clear()


func reset() -> void:
	_flags.clear()
	_evidence.clear()
	_played_entries.clear()
	_dialogue_queue.clear()
