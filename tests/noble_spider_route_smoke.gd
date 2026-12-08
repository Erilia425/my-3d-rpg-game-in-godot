extends Node
## Noble and Blind Seamstress are two routes to one shipped Spider Mother quest.

var _checks := 0
var _failures := 0

const SPIDER_QUEST := &"quest.seamstress_spiders"

func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)
	else:
		print("PASS: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	var hub := QuestlineHub.new()
	add_child(hub)
	await get_tree().process_frame

	var noble: QuestNpc = null
	for child in hub.get_children():
		if child is QuestNpc and (child as QuestNpc).npc_name == "Noble":
			noble = child as QuestNpc
			break
	_check(noble != null, "Noble quest giver")
	if noble == null:
		_finish()
		return

	var noble_spider := false
	for quest in noble.extra_quests:
		if StringName(quest.get("id", &"")) == SPIDER_QUEST:
			noble_spider = true
	_check(noble_spider, "Noble offers shipped Spider dungeon quest")
	_check(ResourceLoader.exists("res://features/world/cave/spider_lair.tscn"), "existing SpiderLair reused")
	_check(BossQuests.is_defeated(SPIDER_QUEST) == false, "Spider Mother initially alive")

	var inventory := InventoryComponent.new()
	add_child(inventory)

	# Noble-first route.
	_reset()
	noble = _noble_from_hub(hub)
	WorldState.record_outcome(BossRewards.SPIDER_MOTHER, &"spared")
	QuestLog.start(SPIDER_QUEST)
	var paid := Progression.get_coins()
	noble._respond_extra(inventory)
	_check(QuestLog.is_completed(SPIDER_QUEST), "Noble-first completes Spider Mother quest")
	_check(Progression.get_coins() == paid + int(BossQuests.get_def(SPIDER_QUEST).get("coins", 0)), "Noble-first pays shared reward once")
	var item_id := _first_reward_item()
	var amount := _first_reward_amount()
	_check(inventory.get_amount(item_id) == amount, "Noble-first grants shipped item reward")
	var coins_after_first := Progression.get_coins()
	noble._respond_extra(inventory)
	_check(Progression.get_coins() == coins_after_first, "Noble no double pay")

	# Blind Seamstress-first route on a fresh record; no second payout when
	# Noble is spoken to afterwards.
	_reset()
	var seamstress := MagicTeacher.new()
	seamstress.npc_name = "The Blind Seamstress"
	seamstress.boss_quest = SPIDER_QUEST
	add_child(seamstress)
	await get_tree().process_frame
	WorldState.record_outcome(BossRewards.SPIDER_MOTHER, &"spared")
	var seamstress_paid := Progression.get_coins()
	var inventory2 := InventoryComponent.new()
	add_child(inventory2)
	QuestLog.start(SPIDER_QUEST) # `MagicTeacher.interact` runs `_respond_extra` first in real play.
	var lines := seamstress._boss_quest_lines(inventory2)
	_check(QuestLog.is_completed(SPIDER_QUEST), "Seamstress-first completes Spider Mother quest")
	_check(not lines.is_empty(), "Seamstress returns completion + crafting lines")
	_check(Progression.get_coins() == seamstress_paid + int(BossQuests.get_def(SPIDER_QUEST).get("coins", 0)), "Seamstress route pays shared reward")
	var seamstress_coins := Progression.get_coins()
	_check(noble != null, "Noble reference")
	# Reacquire Noble after `_reset()` did not rebuild the hub; noble still
	# points at shipped Noble. Calling extra when already complete is harmless.
	noble._respond_extra(inventory2)
	_check(Progression.get_coins() == seamstress_coins, "Seamstress + Noble no double pay")

	var saved_quests := QuestLog.save_data()
	var saved_world := WorldState.save_data()
	QuestLog.reset()
	WorldState.reset()
	QuestLog.load_data(saved_quests)
	WorldState.load_data(saved_world)
	_check(QuestLog.is_completed(SPIDER_QUEST), "shared quest reload")

	hub.free()
	_finish()


func _reset() -> void:
	QuestLog.reset()
	WorldState.reset()
	Progression.reset()


func _noble_from_hub(hub: Node) -> QuestNpc:
	for child in hub.get_children():
		if child is QuestNpc and (child as QuestNpc).npc_name == "Noble":
			return child as QuestNpc
	return null


func _first_reward_item() -> StringName:
	var rewards: Array = BossQuests.get_def(SPIDER_QUEST).get("items", [])
	return StringName(rewards[0]) if not rewards.is_empty() else &""


func _first_reward_amount() -> int:
	var amounts: Array = BossQuests.get_def(SPIDER_QUEST).get("amounts", [])
	return int(amounts[0]) if not amounts.is_empty() else 1


func _finish() -> void:
	print("NOBLE_SPIDER_ROUTE_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("NOBLE_SPIDER_ROUTE_SMOKE_OK" if _failures == 0 else "NOBLE_SPIDER_ROUTE_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
