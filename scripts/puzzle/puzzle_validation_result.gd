class_name PuzzleValidationResult
extends RefCounted

## PuzzleValidator'in ciktisi (docs/PUZZLE_SPEC.md §4).

var valid: bool = false
var reason: String = ""
var solution_count: int = 0
var minimum_actions: int = 0
var dependency_depth: int = 0
var starts_in_short_circuit: bool = false

## Ek teshis alanlari.
var starts_solved: bool = false
var targets_reachable: bool = false
## Minimum aksiyon sayisi tam arama ile mi bulundu, yoksa ust sinir mi?
var minimum_actions_exact: bool = false
var searched_states: int = 0


static func failure(failure_reason: String) -> PuzzleValidationResult:
	var result := PuzzleValidationResult.new()
	result.valid = false
	result.reason = failure_reason
	return result


func to_dictionary() -> Dictionary:
	return {
		"valid": valid,
		"reason": reason,
		"solution_count": solution_count,
		"minimum_actions": minimum_actions,
		"minimum_actions_exact": minimum_actions_exact,
		"dependency_depth": dependency_depth,
		"starts_in_short_circuit": starts_in_short_circuit,
		"starts_solved": starts_solved,
		"targets_reachable": targets_reachable,
		"searched_states": searched_states,
	}


func _to_string() -> String:
	return "PuzzleValidationResult(valid=%s, reason='%s', min_actions=%d)" % [valid, reason, minimum_actions]
