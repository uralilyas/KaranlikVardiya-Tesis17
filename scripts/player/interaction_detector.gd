class_name InteractionDetector
extends Area2D

## Oyuncunun menzilindeki interactable'lari izler ve en uygun hedefi secer.
##
## Hedef secimi: `can_interact()` true donen en yakin interactable. Boylece kilitli bir kapi,
## yanindaki calisir kaldiraci gizlemez.

signal target_changed(target: Interactable)

var _candidates: Array[Interactable] = []
var _current_target: Interactable = null


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


func _physics_process(_delta: float) -> void:
	_refresh_target()


func get_current_target() -> Interactable:
	return _current_target


func get_candidate_count() -> int:
	return _candidates.size()


func _on_area_entered(area: Area2D) -> void:
	var interactable := area as Interactable
	if interactable == null or _candidates.has(interactable):
		return
	_candidates.append(interactable)


func _on_area_exited(area: Area2D) -> void:
	var interactable := area as Interactable
	if interactable == null:
		return
	_candidates.erase(interactable)


func _refresh_target() -> void:
	var actor := owner if owner != null else get_parent()
	var best: Interactable = null
	var best_distance := INF
	for candidate in _candidates:
		if not is_instance_valid(candidate):
			continue
		if not candidate.can_interact(actor):
			continue
		var distance := global_position.distance_squared_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	if best == _current_target:
		return
	_current_target = best
	target_changed.emit(_current_target)
