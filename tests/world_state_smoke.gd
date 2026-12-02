extends Node
## World State smoke test.
##
## Run from a terminal:
##   godot --headless --path . tests/world_state_smoke.tscn
## Or open this scene in the editor and press F6.
##
## Covers the `WorldState` service on its own (outcomes, facts, counters,
## people, mood), then through a real JSON round trip and through
## `SaveManager.build_save_dict()` / `apply_save()`, so the record is proven to
## survive a save file and not just an in-memory copy. Prints
## `WORLD_STATE_SMOKE_OK` on success.
##
## This suite never touches slots 0 and 1: everything runs on dictionaries.

const QUEST := &"quest.test_well"
const OTHER_QUEST := &"quest.test_other"
const PERSON := &"npc.test_villager"

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame

	_check_fresh_state()
	_check_outcomes()
	_check_facts()
	_check_counters()
	_check_people()
	_check_mood()
	_check_json_round_trip()
	_check_save_manager_block()

	if _failures.is_empty():
		print("WORLD_STATE_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("WORLD_STATE_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


# --- checks ----------------------------------------------------------------


func _check_fresh_state() -> void:
	WorldState.reset()
	_check(not WorldState.has_outcome(QUEST), "a fresh state has no outcome for a quest")
	_check(WorldState.get_outcome(QUEST) == &"", "a fresh outcome reads as empty")
	_check(not WorldState.has_fact(&"fact.test"), "a fresh state knows no facts")
	_check(WorldState.get_counter(&"counter.test") == 0, "a fresh counter reads as zero")
	_check(WorldState.get_trust(PERSON) == 0, "a fresh villager trusts nobody in particular")
	_check(WorldState.get_last_deed(PERSON) == &"", "a fresh villager remembers no deed")
	_check(WorldState.get_mood() == 0, "the town starts at a neutral mood")
	_check(WorldState.get_mood_word() == "Quiet", "a neutral mood reads as Quiet")


func _check_outcomes() -> void:
	WorldState.reset()

	_check(
		WorldState.record_outcome(QUEST, WorldState.OUTCOME_COMPLETED),
		"recording an outcome succeeds the first time"
	)
	_check(WorldState.has_outcome(QUEST), "the quest now has an outcome")
	_check(
		WorldState.is_outcome(QUEST, WorldState.OUTCOME_COMPLETED),
		"the recorded outcome reads back"
	)

	_check(
		not WorldState.record_outcome(QUEST, WorldState.OUTCOME_FAILED),
		"a second outcome for the same quest is refused"
	)
	_check(
		WorldState.is_outcome(QUEST, WorldState.OUTCOME_COMPLETED),
		"a refused second outcome does not overwrite the first"
	)
	_check(
		not WorldState.record_outcome(&"", WorldState.OUTCOME_COMPLETED),
		"an empty quest id records nothing"
	)
	_check(
		not WorldState.record_outcome(OTHER_QUEST, &"vaguely_done"),
		"an unknown outcome id is refused"
	)
	_check(not WorldState.has_outcome(OTHER_QUEST), "the refused quest stays unfinishable-looking")
	_check(
		WorldState.record_outcome(OTHER_QUEST, WorldState.OUTCOME_IGNORED),
		"a different quest can still be recorded"
	)
	_check(
		WorldState.any_outcome([QUEST, OTHER_QUEST], WorldState.OUTCOME_IGNORED),
		"any_outcome finds an ignored quest in a list"
	)
	_check(
		not WorldState.any_outcome([QUEST], WorldState.OUTCOME_IGNORED),
		"any_outcome is false when no listed quest ended that way"
	)

	var copy := WorldState.get_outcomes()
	copy.clear()
	_check(WorldState.has_outcome(QUEST), "get_outcomes returns a copy, not the record itself")


func _check_facts() -> void:
	WorldState.reset()

	_check(
		not WorldState.has_fact(&"fact.was_told"),
		"a fact nobody has set is absent, not false"
	)
	_check(
		WorldState.get_fact(&"fact.was_told", true),
		"an absent fact returns the caller's fallback"
	)

	WorldState.set_fact(&"fact.was_told", false)
	_check(WorldState.has_fact(&"fact.was_told"), "an explicitly false fact is still known")
	_check(
		not WorldState.get_fact(&"fact.was_told", true),
		"an explicitly false fact wins over the fallback"
	)

	WorldState.set_fact(&"fact.door_open")
	_check(WorldState.get_fact(&"fact.door_open"), "set_fact defaults to true")

	WorldState.clear_fact(&"fact.was_told")
	_check(
		not WorldState.has_fact(&"fact.was_told"),
		"clearing a fact returns it to never-asked"
	)
	_check(
		WorldState.get_fact(&"fact.was_told", true),
		"the cleared fact falls back again"
	)

	WorldState.set_fact(&"")
	_check(not WorldState.has_fact(&""), "an empty fact id is ignored")


func _check_counters() -> void:
	WorldState.reset()

	_check(WorldState.add_counter(&"counter.days") == 1, "a new counter starts at one")
	_check(WorldState.add_counter(&"counter.days", 4) == 5, "counter amounts add up")
	_check(WorldState.get_counter(&"counter.days") == 5, "the counter reads back")
	_check(
		WorldState.add_counter(&"counter.days", -2) == 3,
		"a counter can count down"
	)
	WorldState.set_counter(&"counter.days", 9)
	_check(WorldState.get_counter(&"counter.days") == 9, "set_counter replaces the tally")
	_check(
		WorldState.add_counter(&"counter.days", 0) == 9,
		"adding zero changes nothing"
	)


func _check_people() -> void:
	WorldState.reset()

	WorldState.remember(PERSON, WorldState.DEED_HELPED, 2)
	_check(WorldState.get_trust(PERSON) == 2, "a kindness raises trust")
	_check(
		WorldState.remembers(PERSON, WorldState.DEED_HELPED),
		"the villager remembers the kindness"
	)
	_check(WorldState.get_deed_count(PERSON) == 1, "one deed is counted")

	WorldState.remember(PERSON, WorldState.DEED_STOLE, -1)
	_check(WorldState.get_trust(PERSON) == 1, "a second deed adjusts the same trust")
	_check(WorldState.remembers(PERSON, WorldState.DEED_STOLE), "the newest deed is the one remembered")
	_check(WorldState.get_deed_count(PERSON) == 2, "two deeds are counted")

	for i in 10:
		WorldState.remember(PERSON, WorldState.DEED_HELPED, 2)
	_check(WorldState.get_trust(PERSON) == WorldState.TRUST_MAX, "trust is clamped at the top")
	for i in 20:
		WorldState.remember(PERSON, WorldState.DEED_NEGLECTED, -2)
	_check(WorldState.get_trust(PERSON) == WorldState.TRUST_MIN, "trust is clamped at the bottom")

	WorldState.reset()
	WorldState.remember(&"npc.cold", WorldState.DEED_LIED, -3)
	WorldState.remember(&"npc.warm", WorldState.DEED_HELPED, 3)
	WorldState.remember(&"npc.devoted", WorldState.DEED_RETURNED, 4)
	_check(WorldState.get_trust_word(&"npc.cold") == "Wary", "a lied-to villager reads as Wary")
	_check(WorldState.get_trust_word(&"npc.warm") == "Warm", "a helped villager reads as Warm")
	_check(
		WorldState.get_trust_word(&"npc.devoted") == "Devoted",
		"a much-helped villager reads as Devoted"
	)
	_check(
		WorldState.get_trust_word(&"npc.unknown") == "Neutral",
		"a stranger reads as Neutral"
	)

	var trusting := WorldState.get_people_trusting(2)
	_check(trusting.has(&"npc.warm"), "the trusting list includes a warm villager")
	_check(trusting.has(&"npc.devoted"), "the trusting list includes a devoted villager")
	_check(
		not trusting.has(&"npc.cold"),
		"the trusting list leaves out a villager you lied to"
	)

	for i in 5:
		WorldState.remember(&"npc.cold", WorldState.DEED_LIED, -2)
	_check(WorldState.get_trust_word(&"npc.cold") == "Cold", "deep distrust reads as Cold")

	WorldState.remember(&"", WorldState.DEED_HELPED, 3)
	_check(WorldState.get_trust(&"") == 0, "an empty person id changes nothing")


func _check_mood() -> void:
	WorldState.reset()

	_check(WorldState.add_mood(3) == 3, "mood moves up")
	_check(WorldState.get_mood_word() == "Easy", "a slightly lifted town reads as Easy")
	_check(WorldState.add_mood(-6) == -3, "mood moves down")
	_check(WorldState.get_mood_word() == "Uneasy", "a slightly lowered town reads as Uneasy")

	WorldState.add_mood(40)
	_check(WorldState.get_mood() == WorldState.MOOD_MAX, "mood is clamped at the top")
	_check(WorldState.get_mood_word() == "Flourishing", "a full mood reads as Flourishing")

	WorldState.add_mood(-100)
	_check(WorldState.get_mood() == WorldState.MOOD_MIN, "mood is clamped at the bottom")
	_check(WorldState.get_mood_word() == "Grieving", "an empty mood reads as Grieving")

	_check(WorldState.add_mood(0) == WorldState.MOOD_MIN, "a zero mood change is a no-op")


## The record has to survive JSON, not just a dictionary copy: that is exactly
## where `StringName` keys are lost in a real save file.
func _check_json_round_trip() -> void:
	WorldState.reset()
	WorldState.record_outcome(QUEST, WorldState.OUTCOME_REFUSED)
	WorldState.set_fact(&"fact.told_about_well", false)
	WorldState.set_fact(&"fact.garden_planted")
	WorldState.add_counter(&"counter.days_untended", 6)
	WorldState.remember(PERSON, WorldState.DEED_NEGLECTED, -3)
	WorldState.add_mood(-4)

	var text := JSON.stringify(WorldState.save_data())
	var parsed: Variant = JSON.parse_string(text)
	_check(parsed is Dictionary, "the state survives JSON parsing")

	WorldState.reset()
	WorldState.load_data(parsed as Dictionary)

	_check(
		WorldState.is_outcome(QUEST, WorldState.OUTCOME_REFUSED),
		"an outcome survives a JSON round trip"
	)
	_check(
		WorldState.has_fact(&"fact.told_about_well"),
		"a false fact is still known after a round trip"
	)
	_check(
		not WorldState.get_fact(&"fact.told_about_well", true),
		"a false fact keeps its value after a round trip"
	)
	_check(
		WorldState.get_fact(&"fact.garden_planted"),
		"a true fact survives a round trip"
	)
	_check(
		WorldState.get_counter(&"counter.days_untended") == 6,
		"a counter survives a round trip"
	)
	_check(WorldState.get_trust(PERSON) == -3, "trust survives a round trip")
	_check(
		WorldState.remembers(PERSON, WorldState.DEED_NEGLECTED),
		"the remembered deed survives a round trip"
	)
	_check(WorldState.get_mood() == -4, "the town mood survives a round trip")


## The service has to be part of the save file itself, or none of the above
## matters after the player closes the game.
func _check_save_manager_block() -> void:
	WorldState.reset()
	WorldState.record_outcome(QUEST, WorldState.OUTCOME_COMPLETED)
	WorldState.set_fact(&"fact.well_repaired")
	WorldState.remember(PERSON, WorldState.DEED_HELPED, 2)

	var built := SaveManager.build_save_dict({}, {})
	var world: Dictionary = built.get("world", {})
	_check(world.has("state"), "the save's world block carries the world state")

	var parsed: Variant = JSON.parse_string(JSON.stringify(built))
	_check(parsed is Dictionary, "the built save survives JSON")

	WorldState.reset()

	var ok := SaveManager.apply_save(parsed as Dictionary)
	_check(ok, "a built save applies cleanly")
	_check(
		WorldState.is_outcome(QUEST, WorldState.OUTCOME_COMPLETED),
		"apply_save restores the quest outcome"
	)
	_check(
		WorldState.get_fact(&"fact.well_repaired"),
		"apply_save restores the fact"
	)
	_check(WorldState.get_trust(PERSON) == 2, "apply_save restores the villager's trust")

	# An older save has no `state` key at all. Applying it must clear the record
	# rather than leave what the previous session happened to have in memory.
	var legacy: Dictionary = (parsed as Dictionary).duplicate(true)
	(legacy.get("world", {}) as Dictionary).erase("state")
	WorldState.record_outcome(OTHER_QUEST, WorldState.OUTCOME_FAILED)
	SaveManager.apply_save(legacy)
	_check(
		not WorldState.has_outcome(OTHER_QUEST),
		"an older save without a state block clears the record"
	)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
