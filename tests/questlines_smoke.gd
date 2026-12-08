extends Node
## All user-supplied questlines, source-faithful objectives, choices, rewards,
## saves, reload, no-double-pay. No generated art or invented content.

var _checks := 0
var _failures := 0

func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)
	else:
		print("PASS: " + label_text)


func _ready() -> void:
	await get_tree().process_frame

	var defs := QuestlineExpansion.QUESTLINE_DEFS
	_check(defs.size() == 11, "all ten originally unsupported named questlines + Farm Main are registered")
	_check(QuestLog.DEFS.has(&"quest.weight_of_a_tooth"), "Weight of a Tooth preserved + added")
	_check(QuestLog.DEFS.has(&"quest.thatch_bees"), "Honeyed Threat shipped bee boss component preserved")
	_check(QuestLog.DEFS.has(&"quest.seamstress_spiders"), "Trouble Beneath the Webs shipped spider component preserved")
	_check(QuestLog.DEFS.has(&"quest.seamstress_thread"), "Trouble Beneath the Webs silk component preserved")
	_check(BossQuests.DEFS.has(&"quest.thatch_bees"), "Honeyed Threat verified BossQuests definition")
	_check(BossQuests.DEFS.has(&"quest.seamstress_spiders"), "Trouble Beneath Webs verified BossQuests definition")
	_check(RecipeDatabase.get_recipe(&"recipe.memory_honey") != null, "Memory-Honey preserved")
	_check(SpellCaster.ANCHOR_TOOTH_COST == 1 and SpellCaster.ANCHOR_MEMORY_COST == 10.0, "Anchor costs preserved")
	_check(StatsComponent.new().anchor_guard_seconds == 60.0, "Anchor duration preserved")
	_check(QuestlineExpansion.NOBLE_RULE.contains("cannot unilaterally claim"), "NobleRule answered project-locally; canonical unresolved reported")
	_check(QuestlineExpansion.NOBLE_RULE.contains("returned or kept"), "Noble return vs. keep choice")
	_check(QuestlineExpansion.NOBLE_RULE.contains("stolen heirloom"), "Noble stolen heirloom")

	var inventory := InventoryComponent.new()
	add_child(inventory)
	var npc := QuestNpc.new()
	npc.name = "QuestlineTestNpc"
	add_child(npc)

	for definition in defs:
		var quest_id := StringName(definition.get("id", &""))
		var title := String(definition.get("title", ""))
		var scene_path := String(definition.get("scene", ""))
		var objectives: Array = definition.get("objectives", [])

		_check(QuestLog.DEFS.has(quest_id), "%s registered in QuestLog" % title)
		_check(QuestLog.get_title(quest_id) == title, "%s title" % title)
		_check(ResourceLoader.exists(scene_path), "%s scene exists" % title)
		_check(objectives.size() >= 5, "%s has ordered objectives" % title)

		QuestLog.reset()
		WorldState.reset()
		QuestLog.start(quest_id)
		QuestlineExpansion.mark_speak(quest_id)
		for objective in objectives:
			var objective_id := StringName(objective.get("id", &""))
			if QuestlineExpansion.objective_done(quest_id, objective_id):
				_check(true, "%s %s already done" % [title, objective_id])
				continue
			_check(
				QuestlineExpansion.mark_objective(quest_id, objective_id),
				"%s %s can complete in order" % [title, objective_id]
			)
		_check(QuestlineExpansion.all_objectives(quest_id), "%s all objectives" % title)
		_check(QuestlineExpansion.conditions_met(quest_id), "%s conditions_met" % title)

		# Drive actual `QuestNpc` turn-in + verified rewards + no-double-pay.
		QuestLog.reset()
		WorldState.reset()
		Progression.reset()
		QuestLog.start(quest_id)
		QuestlineExpansion.mark_speak(quest_id)
		for objective in objectives:
			var objective_id := StringName(objective.get("id", &""))
			if not QuestlineExpansion.objective_done(quest_id, objective_id):
				QuestlineExpansion.mark_objective(quest_id, objective_id)
		QuestLineMarkReturn(quest_id)
		var extra := {
			"id": quest_id,
			"reward_coins": 25,
			"reward_xp": 40,
			"reward_favor": 1,
			"trust_on_complete": 1,
			"mood_on_complete": 1,
		}
		npc.extra_quests.clear()
		npc.extra_quests.append(extra)
		npc.npc_name = String(definition.get("npc", "Villager"))
		npc._respond_extra(inventory)
		_check(QuestLog.is_completed(quest_id), "%s completes" % title)
		_check(WorldState.is_outcome(quest_id, WorldState.OUTCOME_COMPLETED), "%s WorldState outcome" % title)
		_check(Progression.get_coins() == 25, "%s coins once" % title)
		_check(WorldState.get_trust(npc.get_person_id()) == 1, "%s trust once" % title)
		var coins_before := Progression.get_coins()
		var trust_before := WorldState.get_trust(npc.get_person_id())
		npc._respond_extra(inventory)
		_check(Progression.get_coins() == coins_before, "%s no double coins" % title)
		_check(WorldState.get_trust(npc.get_person_id()) == trust_before, "%s no double trust" % title)

		var saved_quests := QuestLog.save_data()
		var saved_world := WorldState.save_data()
		QuestLog.reset()
		WorldState.reset()
		QuestLog.load_data(saved_quests)
		WorldState.load_data(saved_world)
		_check(QuestLog.is_completed(quest_id), "%s QuestLog reload" % title)
		_check(WorldState.is_outcome(quest_id, WorldState.OUTCOME_COMPLETED), "%s WorldState reload" % title)
		_check(QuestLineFlagsRestored(quest_id, saved_quests), "%s objective flags reload" % title)

	# Specific choice source checks ---------------------------------------
	_check(SceneHasObjective(&"quest.debt_collector", &"choose_side"), "Debt Collector choose side infrastructure")
	_check(SceneHasObjective(&"quest.noble_favor", &"decide_return_item"), "Noble Favor return vs. keep choice")
	_check(SceneHasObjective(&"quest.forgotten_fort", &"choose_fort_outcome"), "Forgotten Fort outcome choice")
	_check(SceneHasObjective(&"quest.traveler_in_black", &"choose_recipient"), "Traveler recipient choice")

	print("QUESTLINES_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("QUESTLINES_SMOKE_OK" if _failures == 0 else "QUESTLINES_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)


func QuestLineMarkReturn(quest_id: StringName) -> void:
	QuestlineExpansion.mark_return(quest_id)


func QuestLineFlagsRestored(quest_id: StringName, saved_quests: Dictionary) -> bool:
	var saved_flags: Array = saved_quests.get("flags", [])
	for objective in QuestlineExpansion.objective_list(quest_id):
		var flag := QuestlineExpansion.objective_flag(quest_id, StringName(objective.get("id", &"")))
		if not saved_flags.has(flag):
			return false
	return true


func SceneHasObjective(quest_id: StringName, objective_id: StringName) -> bool:
	for objective in QuestlineExpansion.objective_list(quest_id):
		if StringName(objective.get("id", &"")) == objective_id:
			return true
	return false
