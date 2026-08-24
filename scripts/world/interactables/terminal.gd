class_name Terminal
extends Interactable

## Terminal / lore kaydi. Anlati girdisini kuyruklar, evidence toplar.

@export var narrative_entry_id: StringName = &""
@export var evidence_id: StringName = &""


func interact(actor: Node) -> void:
	if not narrative_entry_id.is_empty():
		NarrativeManager.queue_entry(narrative_entry_id)
	if not evidence_id.is_empty():
		NarrativeManager.collect_evidence(evidence_id)
	AudioManager.play_event(&"terminal_use")
	if actor is PlayerController:
		(actor as PlayerController).start_inspect(self)
	interacted.emit(actor)
