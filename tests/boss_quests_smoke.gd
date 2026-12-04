extends Node
## Boss-errand smoke test.
##
##   godot --headless --path . tests/boss_quests_smoke.tscn
##
## The Seamstress's spider quest and Thatch's bee quest are appended to dialogue
## that already existed. This checks offer, waiting, reward, crafting lines and
## that the reward cannot be paid twice.

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	QuestLog.reset()
	BossRewards.reset()
	WorldState.reset()

	_check_definitions()
	await _check_spider_quest()
	await _check_bee_quest()

	QuestLog.reset()
	BossRewards.reset()
	WorldState.reset()
	if _failures.is_empty():
		print("BOSS_QUESTS_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("BOSS_QUESTS_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_definitions() -> void:
	for id in [BossQuests.SEAMSTRESS_SPIDERS, BossQuests.THATCH_BEES]:
		_check(QuestLog.DEFS.has(id), "%s is in the quest journal" % id)
		var def := BossQuests.get_def(id)
		_check(not def.is_empty(), "%s has dialogue lines" % id)
		_check(
			not PackedStringArray(def.get("offer", [])).is_empty(),
			"%s has an offer that names a place" % id
		)
		_check(
			not PackedStringArray(def.get("craft", [])).is_empty(),
			"%s teaches what the drops craft into" % id
		)


func _make_teacher(name: String, quest: StringName) -> MagicTeacher:
	var teacher := MagicTeacher.new()
	teacher.npc_name = name
	teacher.boss_quest = quest
	add_child(teacher)
	return teacher


func _has_any(lines: PackedStringArray, needle: String) -> bool:
	for line in lines:
		if line.contains(needle):
			return true
	return false


func _check_spider_quest() -> void:
	var bag := InventoryComponent.new()
	add_child(bag)
	var teacher := _make_teacher("The Blind Seamstress", BossQuests.SEAMSTRESS_SPIDERS)

	var offer: PackedStringArray = teacher.call("_boss_quest_lines", bag)
	_check(QuestLog.is_active(BossQuests.SEAMSTRESS_SPIDERS), "the spider quest starts on the first talk")
	_check(_has_any(offer, "Webbed Stair"), "the offer names the Webbed Stair")

	var waiting: PackedStringArray = teacher.call("_boss_quest_lines", bag)
	_check(_has_any(waiting, "Stair"), "an unfinished quest says where to go again")

	BossRewards.complete(&"spider_mother", &"spared", null)
	var coins_before := Progression.get_coins()
	var turn_in: PackedStringArray = teacher.call("_boss_quest_lines", bag)
	_check(QuestLog.is_completed(BossQuests.SEAMSTRESS_SPIDERS), "the spider quest can be turned in")
	_check(Progression.get_coins() == coins_before + 30, "the spider quest pays its coins once")
	_check(bag.get_amount(&"item.hearth_silk_thread") == 2, "the Seamstress gives thread")
	_check(_has_any(turn_in, "Spindle Cloak"), "she explains what the spindle makes")

	var after: PackedStringArray = teacher.call("_boss_quest_lines", bag)
	_check(_has_any(after, "cloak"), "a finished quest still points at the recipe")
	_check(Progression.get_coins() == coins_before + 30, "a second talk pays nothing extra")

	teacher.queue_free()
	bag.queue_free()
	await get_tree().process_frame


func _check_bee_quest() -> void:
	var bag := InventoryComponent.new()
	add_child(bag)
	var teacher := _make_teacher("Thatch", BossQuests.THATCH_BEES)

	var offer: PackedStringArray = teacher.call("_boss_quest_lines", bag)
	_check(QuestLog.is_active(BossQuests.THATCH_BEES), "the bee quest starts on the first talk")
	_check(_has_any(offer, "apiary gate"), "the offer names the apiary gate")

	QuestLog.set_flag(&"bee.bee.matriarch.defeated")
	var waiting: PackedStringArray = teacher.call("_boss_quest_lines", bag)
	_check(not QuestLog.is_completed(BossQuests.THATCH_BEES), "one bee boss is not enough")
	_check(_has_any(waiting, "Both queens"), "the waiting line asks for both")

	QuestLog.set_flag(&"bee.bee.thorn.defeated")
	var coins_before := Progression.get_coins()
	var turn_in: PackedStringArray = teacher.call("_boss_quest_lines", bag)
	_check(QuestLog.is_completed(BossQuests.THATCH_BEES), "both bee bosses complete the quest")
	_check(_has_any(turn_in, "Crownwax Plate"), "Thatch explains the plate")
	_check(_has_any(turn_in, "Hollowglass Spear"), "Thatch explains the spear")
	_check(bag.get_amount(&"item.memory_honey") == 2, "Thatch gives prepared honey")
	_check(Progression.get_coins() == coins_before + 30, "the bee quest pays its coins once")

	teacher.queue_free()
	bag.queue_free()
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
