extends Node

## Autoload: XP, oyuncu seviyesi, karakter/zorluk unlock'lari.
##
## Sahip oldugu: XP kurallari, unlock kosullari, ilk-tamamlama odulleri.
## Sahip OLMADIGI: world scene traversal, UI.

signal xp_gained(amount: int, source: StringName)
signal player_level_changed(new_level: int)
signal character_unlocked(character_id: StringName)
signal difficulty_unlocked(difficulty_id: StringName)

const MAX_PLAYER_LEVEL := 30
const XP_PER_LEVEL := 300

## Kaynak basina XP (docs/GDD.md §6).
const XP_REWARDS: Dictionary = {
	&"level_first_clear": 150,
	&"main_panel": 100,
	&"optional_panel": 40,
	&"lore_discovery": 20,
	&"flawless_panel": 30,
	&"technical_objective": 45,
}

## Karakterin acilmasi ICIN HEM seviye HEM hikaye gate'i gerekir.
## Grind ile hikayenin onune gecilemez (docs/GDD.md §8).
const CHARACTER_UNLOCKS: Dictionary = {
	&"emre": {"level": 6, "story_gate": &"rescued_emre"},
	&"leyla": {"level": 12, "story_gate": &"rescued_leyla"},
	&"baran": {"level": 18, "story_gate": &"rescued_baran"},
	&"selin": {"level": 24, "story_gate": &"rescued_selin"},
}

const DIFFICULTY_UNLOCKS: Dictionary = {
	&"teknik": 6,
	&"usta": 12,
	&"muhendis": 18,
	&"karartma": 24,
	&"protokol_zero": 30,
}

var xp: int = 0
var player_level: int = 1
var unlocked_characters: Array[StringName] = [&"asya"]
var unlocked_difficulties: Array[StringName] = [&"vardiya"]
var highest_level_reached: int = 1

## Tekrar farm engeli: bir (level_id, source) cifti yalnizca bir kez XP verir.
var _claimed_rewards: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Tekrar oynayista ayni kaynaktan XP verilmez; yalnizca ilk kez sayilir.
## Basarili odul verildiyse true doner.
func award(source: StringName, level_id: StringName = &"") -> bool:
	if not XP_REWARDS.has(source):
		push_error("ProgressionManager: bilinmeyen XP kaynagi '%s'" % source)
		return false
	var key := "%s/%s" % [String(level_id), String(source)]
	if _claimed_rewards.has(key):
		return false
	_claimed_rewards[key] = true
	add_xp(int(XP_REWARDS[source]), source)
	return true


func add_xp(amount: int, source: StringName = &"manual") -> void:
	if amount <= 0:
		return
	xp += amount
	xp_gained.emit(amount, source)
	_recalculate_level()


func _recalculate_level() -> void:
	var computed: int = clampi(xp / XP_PER_LEVEL + 1, 1, MAX_PLAYER_LEVEL)
	if computed == player_level:
		return
	player_level = computed
	player_level_changed.emit(player_level)
	_refresh_difficulty_unlocks()


func _refresh_difficulty_unlocks() -> void:
	for difficulty_id in DIFFICULTY_UNLOCKS:
		if player_level >= int(DIFFICULTY_UNLOCKS[difficulty_id]):
			unlock_difficulty(difficulty_id)


func unlock_difficulty(difficulty_id: StringName) -> void:
	if unlocked_difficulties.has(difficulty_id):
		return
	unlocked_difficulties.append(difficulty_id)
	difficulty_unlocked.emit(difficulty_id)


## Karakter acilir mi? Seviye VE hikaye gate'i birlikte saglanmalidir.
func can_unlock_character(character_id: StringName) -> bool:
	if not CHARACTER_UNLOCKS.has(character_id):
		return false
	var rule: Dictionary = CHARACTER_UNLOCKS[character_id]
	if player_level < int(rule["level"]):
		return false
	return NarrativeManager.has_flag(rule["story_gate"])


func try_unlock_character(character_id: StringName) -> bool:
	if unlocked_characters.has(character_id):
		return false
	if not can_unlock_character(character_id):
		return false
	unlocked_characters.append(character_id)
	character_unlocked.emit(character_id)
	return true


## Hikaye gate'i veya seviye degistiginde tum karakterleri yeniden degerlendirir.
func refresh_unlocks() -> void:
	for character_id in CHARACTER_UNLOCKS:
		try_unlock_character(character_id)
	_refresh_difficulty_unlocks()


func is_character_unlocked(character_id: StringName) -> bool:
	return unlocked_characters.has(character_id)


func is_difficulty_unlocked(difficulty_id: StringName) -> bool:
	return unlocked_difficulties.has(difficulty_id)


func register_level_reached(campaign_level: int) -> void:
	highest_level_reached = maxi(highest_level_reached, campaign_level)


func to_dictionary() -> Dictionary:
	return {
		"xp": xp,
		"player_level": player_level,
		"highest_level": highest_level_reached,
		"selected_character": String(GameState.selected_character_id),
		"unlocked_characters": unlocked_characters.map(func(id: StringName) -> String: return String(id)),
		"unlocked_difficulties": unlocked_difficulties.map(func(id: StringName) -> String: return String(id)),
		"claimed_rewards": _claimed_rewards.duplicate(true),
	}


func from_dictionary(data: Dictionary) -> void:
	xp = int(data.get("xp", 0))
	player_level = clampi(int(data.get("player_level", 1)), 1, MAX_PLAYER_LEVEL)
	highest_level_reached = int(data.get("highest_level", 1))
	unlocked_characters.clear()
	for id in data.get("unlocked_characters", ["asya"]):
		unlocked_characters.append(StringName(id))
	unlocked_difficulties.clear()
	for id in data.get("unlocked_difficulties", ["vardiya"]):
		unlocked_difficulties.append(StringName(id))
	_claimed_rewards = (data.get("claimed_rewards", {}) as Dictionary).duplicate(true)


func reset() -> void:
	xp = 0
	player_level = 1
	highest_level_reached = 1
	unlocked_characters = [&"asya"]
	unlocked_difficulties = [&"vardiya"]
	_claimed_rewards.clear()
