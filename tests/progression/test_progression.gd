extends TestCase

## XP, seviye, unlock ve ending uygunlugu testleri.
##
## Kritik kural: karakterler grind ile hikayenin ONUNE gecemez — hem seviye hem hikaye
## gate'i gerekir (docs/GDD.md §8).


func setup() -> void:
	ProgressionManager.reset()
	NarrativeManager.reset()


func teardown() -> void:
	ProgressionManager.reset()
	NarrativeManager.reset()


func run() -> void:
	check("baslangic durumu")
	assert_equal(ProgressionManager.player_level, 1, "baslangic seviyesi 1 olmali")
	assert_true(ProgressionManager.is_character_unlocked(&"asya"), "Asya baslangicta acik olmali")
	assert_true(
		ProgressionManager.is_difficulty_unlocked(&"vardiya"), "Vardiya zorlugu acik olmali"
	)
	assert_false(ProgressionManager.is_character_unlocked(&"emre"), "Emre baslangicta kapali olmali")

	check("XP odulu")
	assert_true(
		ProgressionManager.award(&"level_first_clear", &"level_01"), "ilk tamamlama XP vermeli"
	)
	assert_equal(ProgressionManager.xp, 150, "ilk tamamlama 150 XP olmali")

	check("tekrar farm engeli")
	assert_false(
		ProgressionManager.award(&"level_first_clear", &"level_01"),
		"ayni seviyenin ilk tamamlamasi ikinci kez XP vermemeli"
	)
	assert_equal(ProgressionManager.xp, 150, "tekrar oynayis XP artirmamali")
	assert_true(
		ProgressionManager.award(&"level_first_clear", &"level_02"),
		"farkli seviye XP vermeli"
	)
	assert_equal(ProgressionManager.xp, 300, "iki seviye 300 XP olmali")

	check("seviye hesabi")
	assert_equal(ProgressionManager.player_level, 2, "300 XP seviye 2 yapmali")
	ProgressionManager.add_xp(1500)
	assert_equal(ProgressionManager.player_level, 7, "1800 XP seviye 7 yapmali")

	check("zorluk unlock")
	assert_true(
		ProgressionManager.is_difficulty_unlocked(&"teknik"), "Lv6'da Teknik zorluk acilmali"
	)
	assert_false(
		ProgressionManager.is_difficulty_unlocked(&"usta"), "Lv7'de Usta zorluk kapali olmali"
	)

	check("karakter: hikaye gate'i olmadan acilmaz")
	assert_false(
		ProgressionManager.can_unlock_character(&"emre"),
		"seviye yetse bile hikaye gate'i olmadan Emre acilmamali"
	)
	ProgressionManager.refresh_unlocks()
	assert_false(
		ProgressionManager.is_character_unlocked(&"emre"), "Emre grind ile acilmis — KURAL IHLALI"
	)

	check("karakter: hikaye gate'i ile acilir")
	NarrativeManager.set_flag(&"rescued_emre")
	assert_true(ProgressionManager.is_character_unlocked(&"emre"), "hikaye gate'i sonrasi Emre acilmali")

	check("karakter: seviye yetmezse acilmaz")
	NarrativeManager.set_flag(&"rescued_selin")
	assert_false(
		ProgressionManager.is_character_unlocked(&"selin"),
		"Lv7'de Selin acilmamali (Lv24 gerekir)"
	)

	check("seviye tavani")
	ProgressionManager.add_xp(100000)
	assert_equal(
		ProgressionManager.player_level, ProgressionManager.MAX_PLAYER_LEVEL, "seviye 30'u asmamali"
	)

	# --- ending uygunlugu ---
	check("ending: ana hikaye tamamlanmadan sonuc yok")
	NarrativeManager.reset()
	assert_true(NarrativeManager.available_endings().is_empty(), "hikaye bitmeden sonuc olmamali")

	check("ending: ana hikaye bitince iki sonuc")
	NarrativeManager.set_flag(&"campaign_main_complete")
	assert_equal(NarrativeManager.available_endings().size(), 2, "iki temel sonuc acilmali")
	assert_false(NarrativeManager.is_true_ending_available(), "true ending henuz acilmamali")

	check("ending: true ending kosullari")
	NarrativeManager.total_evidence_in_campaign = 10
	for index in 8:
		NarrativeManager.collect_evidence(StringName("evidence_%d" % index))
	assert_almost_equal(NarrativeManager.evidence_ratio(), 0.8, 0.001, "kanit orani %80 olmali")
	assert_false(
		NarrativeManager.is_true_ending_available(), "guvenlik panelleri olmadan true ending acilmamali"
	)

	for index in range(1, NarrativeManager.TRUE_ENDING_SECURITY_PANELS + 1):
		NarrativeManager.set_flag(StringName("selin_security_panel_%d" % index))
	assert_false(
		NarrativeManager.is_true_ending_available(),
		"final diagnostik puzzle olmadan true ending acilmamali"
	)

	NarrativeManager.set_flag(&"final_diagnostic_complete")
	assert_true(NarrativeManager.is_true_ending_available(), "tum kosullar saglaninca true ending acilmali")
	assert_equal(NarrativeManager.available_endings().size(), 3, "uc sonuc da acilmali")

	check("anlati: replay duplicate flag uretmez")
	assert_true(NarrativeManager.queue_entry(&"merkez_intro_01"), "ilk kez kuyruklanmali")
	assert_false(NarrativeManager.queue_entry(&"merkez_intro_01"), "ayni girdi ikinci kez kuyruklanmamali")
	assert_equal(NarrativeManager.pending_dialogue_count(), 1, "kuyrukta tek girdi olmali")
	finish()
