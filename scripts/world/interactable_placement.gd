class_name InteractablePlacement
extends Resource

## Bir odadaki tek bir etkileşim ogesinin authored yerlesimi.
##
## Interactable'lar oda GORSELINDEN degil, bu veriden uretilir. Boylece art degisirse
## etkileşim noktalari yerinde kalir (.claude/rules/asset-policy.md).

enum Kind { DOOR, ELEVATOR, LEVER, REPAIR_PANEL, CHECKPOINT, TERMINAL }

@export var kind: Kind = Kind.DOOR
@export var interact_id: StringName = &""
## Oda-yerel konum (odanin sol-ust kosesine gore).
@export var position: Vector2 = Vector2.ZERO
## Etkileşim/engel alaninin boyutu.
@export var size: Vector2 = Vector2(64.0, 160.0)
## Oyuncuya gorunen Turkce prompt.
@export var prompt_text: String = ""
## Bos = serbest. Bkz. WorldState.evaluate_condition().
@export var gate_condition: String = ""
## Kapinin actigi flag / kaldiracin set ettigi flag.
@export var flag_id: StringName = &""
## Panonun besledigi dunya sistemi.
@export var target_system_id: StringName = &""
## Asansorun ust duragina olan yerel ofset.
@export var vector_param: Vector2 = Vector2.ZERO
## Terminal / lore girdisi.
@export var narrative_entry_id: StringName = &""
