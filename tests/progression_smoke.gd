extends Node
## Progression smoke test — the points-and-use skill tree and unique boss
## abilities. Runs in memory only: no save slot and no scene change is touched.
##
##   godot --headless --path . tests/progression_smoke.tscn
##
## Prints PROGRESSION_SMOKE_OK on success.

const ENEMY := &"enemy.test_critter"
const OTHER_ENEMY := &"enemy.test_other"

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame

	_check_input_actions()
	_check_definitions()
	_check_practice_gate()
	_check_prerequisites()
	_check_anti_farming()
	_check_boss_abilities()
	_check_boss_reward_integration()
	_check_save_round_trip()
	_check_legacy_save()

	if _failures.is_empty():
		print("PROGRESSION_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("PROGRESSION_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


# --- checks ----------------------------------------------------------------


func _check_input_actions() -> void:
	_check(InputMap.has_action(&"dodge"), "the dodge action exists")
	_check(InputMap.has_action(&"heavy_attack"), "the heavy_attack action exists")
	_check(
		not InputMap.action_get_events(&"dodge").is_empty(),
		"dodge has a keyboard/pad binding"
	)
	_check(
		not InputMap.action_get_events(&"heavy_attack").is_empty(),
		"heavy_attack has a keyboard/pad binding"
	)


func _check_definitions() -> void:
	Progression.reset()
	var total := 0
	for branch: Variant in Progression.BRANCHES:
		var ids := Progression.get_skill_ids(StringName(branch))
		_check(not ids.is_empty(), "branch %s has skills" % branch)
		total += ids.size()
	_check(total >= 30, "the five branches hold at least 30 skills (%d)" % total)
	_check(
		not Progression.get_skill_ids().has(&"skill.root_listening"),
		"Root Listening is not an ordinary skill"
	)
	_check(
		Progression.has_boss_ability(&"root_listening") == false,
		"a fresh game owns no boss abilities"
	)
	_check(Progression.get_level() == 1, "a fresh game starts at level 1")
	_check(Progression.get_skill_points() == 0, "a fresh game has no skill points")


func _check_practice_gate() -> void:
	Progression.reset()
	var id := Progression.SKILL_SLOW_FALL
	_check(
		Progression.get_skill_status(id) == Progression.SkillStatus.PRACTICE,
		"Slow Fall asks for practice first"
	)
	_check(not Progression.can_unlock_skill(id), "an unpractised skill cannot be bought")

	var practice := StringName(Progression.get_skill_def(id).get("practice", &""))
	Progression.record_practice(practice, 3)
	_check(
		Progression.get_skill_status(id) == Progression.SkillStatus.LOCKED,
		"meeting practice still needs a skill point"
	)
	Progression.add_skill_points(1)
	_check(
		Progression.get_skill_status(id) == Progression.SkillStatus.AVAILABLE,
		"practice plus a point makes the skill available"
	)
	_check(Progression.unlock_skill(id), "buying the practised skill succeeds")
	_check(Progression.has_skill(id), "the skill is now owned")
	_check(Progression.get_skill_points() == 0, "buying spends the point")
	_check(
		Progression.get_skill_status(id) == Progression.SkillStatus.MAXED,
		"a maxed skill reads as Known"
	)

	# A rank that is already owned cannot be bought twice.
	_check(not Progression.unlock_skill(id), "a maxed skill cannot be bought again")

	# Higher ranks ask for more practice (rank + 1 multiplier).
	var ranked := Progression.SKILL_LONG_STRIDE
	Progression.record_practice(Progression.PRACTICE_TRAVEL, 99)
	Progression.add_skill_points(3)
	_check(Progression.unlock_skill(ranked), "first rank of Long Stride is bought")
	var needed := Progression.get_practice_required(ranked)
	_check(needed == 50, "the second rank needs twice the practice (%d)" % needed)


func _check_prerequisites() -> void:
	Progression.reset()
	Progression.record_practice(Progression.PRACTICE_SURVIVE, 99)
	Progression.add_skill_points(10)
	_check(
		Progression.get_skill_status(Progression.SKILL_MAX_HEALTH_II)
			== Progression.SkillStatus.LOCKED,
		"Max Health II is locked before Max Health I"
	)
	_check(Progression.unlock_skill(Progression.SKILL_MAX_HEALTH_I), "Max Health I is bought")
	_check(
		Progression.get_skill_status(Progression.SKILL_MAX_HEALTH_II)
			== Progression.SkillStatus.AVAILABLE,
		"Max Health II opens after its prerequisite"
	)


func _check_anti_farming() -> void:
	Progression.reset()
	WorldClock.set_day(3)
	var first := Progression.award_kill_xp(100, ENEMY)
	var second := Progression.award_kill_xp(100, ENEMY)
	var third := Progression.award_kill_xp(100, ENEMY)
	_check(first == 100, "the first kill pays full XP (%d)" % first)
	_check(second == 80, "the second same-type kill pays 80%% (%d)" % second)
	_check(third == 60, "the third same-type kill pays 60%% (%d)" % third)
	_check(
		Progression.award_kill_xp(100, OTHER_ENEMY) == 100,
		"a different creature type pays full XP"
	)
	_check(Progression.get_kill_count(ENEMY) == 3, "the same-type tally is kept")
	WorldClock.set_day(4)
	_check(
		Progression.get_kill_multiplier(ENEMY) == 1.0,
		"the tally forgets itself on the next in-game day"
	)
	_check(
		Progression.award_kill_xp(100, ENEMY) == 100,
		"XP recovers after the day changes"
	)


func _check_boss_abilities() -> void:
	Progression.reset()
	_check(Progression.unlock_boss_ability(&"thread_sight"), "Thread Sight is granted once")
	_check(Progression.has_boss_ability(&"thread_sight"), "the ability is owned")
	_check(not Progression.unlock_boss_ability(&"thread_sight"), "it cannot be granted twice")
	_check(
		Progression.is_ability_active(&"thread_sight"),
		"the first ability takes a free slot automatically"
	)
	_check(Progression.unlock_boss_ability(&"root_listening"), "Root Listening is granted")
	_check(
		Progression.unlock_boss_ability(&"echo_sense"),
		"a future ability can be granted"
	)
	_check(
		not Progression.is_ability_active(&"echo_sense"),
		"a third ability stays unslotted when both slots are full"
	)
	_check(
		not Progression.toggle_ability_slot(&"echo_sense"),
		"an unowned/no-room ability cannot take a slot"
	)
	_check(Progression.toggle_ability_slot(&"thread_sight"), "an ability can be unslotted")
	_check(Progression.toggle_ability_slot(&"echo_sense"), "the freed slot can be filled")

	var before := Progression.get_ability_mastery(&"echo_sense")
	Progression.record_ability_use(&"echo_sense", 4)
	_check(
		Progression.get_ability_mastery(&"echo_sense") == before + 4,
		"using a slotted ability builds mastery"
	)
	Progression.record_ability_use(&"echo_sense", 999)
	_check(
		Progression.has_ability_mastery(&"echo_sense"),
		"enough use masters the ability"
	)
	Progression.record_ability_use(&"root_listening", 5)
	_check(
		Progression.get_ability_mastery(&"root_listening") == 5,
		"mastery is tracked per ability"
	)


func _check_boss_reward_integration() -> void:
	Progression.reset()
	WorldState.reset()
	_check(
		BossRewards.complete(BossRewards.SPIDER_MOTHER, &"spared", null),
		"a spared Spider Mother records an outcome"
	)
	_check(
		Progression.has_boss_ability(&"thread_sight"),
		"the ending grants the unique ability through Progression"
	)
	_check(
		not BossRewards.complete(BossRewards.SPIDER_MOTHER, &"slain", null),
		"the boss cannot be ended a second time"
	)
	WorldState.reset()
	Progression.reset()


func _check_save_round_trip() -> void:
	Progression.reset()
	Progression.record_practice(Progression.PRACTICE_JUMP, 12)
	Progression.record_practice(Progression.PRACTICE_SILK, 4)
	Progression.add_skill_points(3)
	_check(Progression.unlock_skill(Progression.SKILL_DOUBLE_JUMP), "Double Jump is bought")
	Progression.unlock_boss_ability(&"thread_sight")
	Progression.record_ability_use(&"thread_sight", 6)
	WorldClock.set_day(8)
	Progression.award_kill_xp(10, ENEMY)

	var json := JSON.stringify(Progression.save_data())
	var parsed: Variant = JSON.parse_string(json)
	_check(parsed is Dictionary, "the save block is valid JSON")

	Progression.reset()
	Progression.load_data(parsed as Dictionary)
	_check(
		Progression.get_practice_count(Progression.PRACTICE_JUMP) == 12,
		"practice survives the round trip"
	)
	_check(Progression.has_skill(Progression.SKILL_DOUBLE_JUMP), "skills survive")
	_check(Progression.has_boss_ability(&"thread_sight"), "boss abilities survive")
	_check(Progression.get_ability_mastery(&"thread_sight") == 6, "mastery survives")
	_check(Progression.is_ability_active(&"thread_sight"), "the slot survives")
	_check(Progression.get_kill_count(ENEMY) == 1, "the kill tally survives")


func _check_legacy_save() -> void:
	Progression.reset()
	var old := {
		"xp": 5,
		"level": 2,
		"skill_points": 1,
		"coins": 7,
		"skills": {},
		"upgrades": {},
		"offers": [],
		"ledger_pages": [],
		"ledger_found": false,
		"favor": {},
	}
	Progression.load_data(old)
	_check(Progression.get_level() == 2, "an older save still loads its level")
	_check(
		Progression.get_practice_count(Progression.PRACTICE_JUMP) == 0,
		"an older save starts with empty practice"
	)
	_check(
		Progression.get_active_abilities().is_empty(),
		"an older save has no slotted abilities"
	)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
