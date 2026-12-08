extends Node
## Focused checks for verified questline additions. No canon, inventory teeth,
## generated assets, duplicate NPCs, or save-format changes are introduced.

const QUEST_WEIGHT_OF_TOOTH := &"quest.weight_of_a_tooth"

var _failures := 0
var _checks := 0


class ToothTestPlayer extends Node:
	var stats_component: StatsComponent

	func _ready() -> void:
		stats_component = StatsComponent.new()
		stats_component.max_anchoring = 0
		add_child(stats_component)

	func get_stats_component() -> StatsComponent:
		return stats_component


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	print(("PASS: " if ok else "FAIL: ") + label_text)
	if not ok:
		_failures += 1


func _find_weight_quest(npc: QuestNpc) -> Dictionary:
	for quest in npc.extra_quests:
		if StringName(quest.get("id", &"")) == QUEST_WEIGHT_OF_TOOTH:
			return quest
	return {}


func _set_all_conditions() -> void:
	WorldState.add_counter(&"counter.teeth_collected", 1)
	QuestLog.set_flag(&"tracking.carried_load")
	QuestLog.set_flag(&"weight_of_a_tooth.anchor_cast")
	QuestLog.set_flag(&"weight_of_a_tooth.ledger_noticed")


func _reset_all() -> void:
	QuestLog.reset()
	WorldState.reset()
	Ledger.reset()


func _ready() -> void:
	await get_tree().process_frame
	_reset_all()

	# Registration + existing NPC attachment -------------------------------
	_check(QuestLog.DEFS.has(QUEST_WEIGHT_OF_TOOTH), "Weight of a Tooth is registered in QuestLog")
	_check(QuestLog.get_title(QUEST_WEIGHT_OF_TOOTH) == "Weight of a Tooth", "quest title is stable")
	_check(QuestLog.WEIGHT_OF_TOOTH == QUEST_WEIGHT_OF_TOOTH, "quest id constant matches saved id")

	var npc := QuestNpc.new()
	npc.npc_name = "Corin Vale"
	npc.role = "Toothkeeper"
	add_child(npc)
	QuestlineExpansion.attach_to_npc(npc)
	var quest := _find_weight_quest(npc)
	_check(not quest.is_empty(), "Corin Vale receives the extra quest on her existing NPC")
	QuestlineExpansion.attach_to_npc(npc)
	var matching_count := 0
	for extra in npc.extra_quests:
		if StringName(extra.get("id", &"")) == QUEST_WEIGHT_OF_TOOTH:
			matching_count += 1
	_check(matching_count == 1, "quest attachment is idempotent; no duplicate NPC or quest")
	_check(not QuestlineExpansion.conditions_met(QUEST_WEIGHT_OF_TOOTH), "conditions start incomplete")
	_check(QuestlineExpansion.weight_of_tooth_missing().size() == 4, "four independent checks are reported")

	# Physical tooth vs Anchor charge ---------------------------------------
	var player := ToothTestPlayer.new()
	add_child(player)
	var tooth := ToothPickup.new()
	tooth.name = "WeightOfToothTestTooth"
	tooth.save_id = &"pickup.weight_of_tooth.test"
	tooth.build_fallback_visual = false
	add_child(tooth)
	tooth.interact(player)

	_check(tooth.collected, "a physical tooth can be recovered without an Anchor slot")
	_check(player.get_stats_component().get_anchoring() == 0, "physical tooth recovery does not require or create Anchor charges")
	_check(WorldState.get_counter(&"counter.teeth_collected") == 1, "physical tooth recovery is recorded")
	_check(QuestlineExpansion.has_recovered_tooth(), "recovered-tooth check reads the saved physical record")

	QuestLog.set_flag(&"tracking.carried_load")
	_check(not QuestlineExpansion.conditions_met(QUEST_WEIGHT_OF_TOOTH), "a tracked creature alone is insufficient")
	QuestLog.set_flag(&"weight_of_a_tooth.anchor_cast")
	_check(not QuestlineExpansion.conditions_met(QUEST_WEIGHT_OF_TOOTH), "Anchor spent alone is insufficient")
	QuestLog.set_flag(&"weight_of_a_tooth.ledger_noticed")
	_check(QuestlineExpansion.conditions_met(QUEST_WEIGHT_OF_TOOTH), "all verified conditions can complete")

	# Actual Anchor costs + duration ----------------------------------------
	_check(SpellCaster.ANCHOR_TOOTH_COST == 1, "Anchor costs one tooth")
	_check(SpellCaster.ANCHOR_MEMORY_COST == 10.0, "Anchor costs 10 memory")
	_check(player.get_stats_component().anchor_guard_seconds == 60.0, "Anchor lasts 60 seconds")

	QuestLog.clear_flag(&"weight_of_a_tooth.anchor_cast")
	var stats := StatsComponent.new()
	stats._ready()
	stats.max_anchoring = 3
	stats.set_anchoring(1)
	stats.set_memory(20.0)
	var health := HealthComponent.new()
	health.set_health(health.max_health)
	var inventory_for_anchor := InventoryComponent.new()
	var spell_caster := SpellCaster.new()
	# Test Anchor itself without constructing a full player scene. Anchor uses
	# stats + health only; Recall uses inventory. No autoload or scene is added.
	spell_caster._stats = stats
	spell_caster._health = health
	spell_caster._inventory = inventory_for_anchor

	if spell_caster.try_anchor():
		_check(stats.get_anchoring() == 0, "Anchor spends one tooth charge")
		_check(is_equal_approx(stats.get_memory(), 10.0), "Anchor spends 10 memory")
		_check(stats.is_anchored(), "Anchor holds")
		_check(is_equal_approx(stats.get_anchor_guard_time(), 60.0), "Anchor starts a 60-second guard")
		_check(QuestLog.has_flag(&"weight_of_a_tooth.anchor_cast"), "Anchor use is remembered for the quest")
	else:
		_check(false, "actual Anchor cast starts")

	# Real extra-quest acceptance + turn-in ---------------------------------
	_reset_all()
	var inventory := InventoryComponent.new()
	inventory.capacity = 24
	add_child(inventory)
	var inventory_before := inventory.save_data().duplicate(true)

	var offered := npc._respond_extra(inventory)
	_check(QuestLog.is_active(QUEST_WEIGHT_OF_TOOTH), "extra quest can be accepted")
	_check(not offered.is_empty(), "offer lines are returned")

	_set_all_conditions()
	Ledger.add_imbalance(10.0)
	var completion_lines := npc._respond_extra(inventory)
	_check(QuestLog.is_completed(QUEST_WEIGHT_OF_TOOTH), "quest completes when every check passes")
	_check(WorldState.is_outcome(QUEST_WEIGHT_OF_TOOTH, WorldState.OUTCOME_COMPLETED), "WorldState outcome is saved")
	_check(WorldState.get_trust(npc.get_person_id()) == 1, "trust reward is recorded")
	_check(Ledger.get_imbalance() == 5.0, "verified Ledger relief is paid")
	_check(not completion_lines.is_empty(), "turn-in lines are returned")
	_check(inventory.save_data() == inventory_before, "quest turn-in consumes nothing and leaves leftovers untouched")

	# Round trip + no double pay --------------------------------------------
	var saved_quest := QuestLog.save_data()
	var saved_world := WorldState.save_data()
	var saved_ledger := Ledger.save_data()
	var trust_before_reload := WorldState.get_trust(npc.get_person_id())
	_reset_all()
	QuestLog.load_data(saved_quest)
	WorldState.load_data(saved_world)
	Ledger.load_data(saved_ledger)

	_check(QuestLog.is_completed(QUEST_WEIGHT_OF_TOOTH), "quest completion survives save/load")
	_check(WorldState.is_outcome(QUEST_WEIGHT_OF_TOOTH, WorldState.OUTCOME_COMPLETED), "WorldState outcome survives save/load")
	_check(WorldState.get_trust(npc.get_person_id()) == trust_before_reload, "trust survives save/load")
	_check(Ledger.get_imbalance() == 5.0, "Ledger relief state survives save/load")
	_check(QuestLog.has_flag(&"tracking.carried_load"), "tracked-creature progress survives save/load")
	_check(QuestLog.has_flag(&"weight_of_a_tooth.anchor_cast"), "Anchor progress survives save/load")
	_check(QuestLog.has_flag(&"weight_of_a_tooth.ledger_noticed"), "Ledger progress survives save/load")
	_check(WorldState.get_counter(&"counter.teeth_collected") >= 1, "physical-tooth progress survives save/load")

	npc._respond_extra(inventory)
	_check(Ledger.get_imbalance() == 5.0, "Ledger relief is not paid twice")
	_check(WorldState.get_trust(npc.get_person_id()) == trust_before_reload, "trust is not paid twice")

	print("QUESTLINE_EXPANSION_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("QUESTLINE_EXPANSION_SMOKE_OK" if _failures == 0 else "QUESTLINE_EXPANSION_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
