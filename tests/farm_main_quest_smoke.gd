extends Node
## Original verified Farm-only main quest on shipped Farm scenes.

var _checks := 0
var _failures := 0

const QUEST := &"quest.farm_main"

func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)
	else:
		print("PASS: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	QuestLog.reset()
	WorldState.reset()
	Progression.reset()

	_check(QuestLog.DEFS.has(QUEST), "Farm main quest registered")
	var definition := QuestlineExpansion.find_questline(QUEST)
	_check(not definition.is_empty(), "Farm main quest ordered objectives")
	_check(String(definition.get("title", "")) == "Farm Main Quest", "Farm main quest title")

	var inventory := InventoryComponent.new()
	add_child(inventory)

	var farmhouse := _load_room("farmhouse.tscn")
	var farm_barn := _load_room("farm_barn.tscn")
	var cider_mill := _load_room("cider_mill.tscn")
	_check(farmhouse != null and farm_barn != null and cider_mill != null, "Farmhouse + Barn + Cider Mill scenes")
	if farmhouse == null or farm_barn == null or cider_mill == null:
		_finish()
		return

	var mara = farmhouse.get_node_or_null("MaraVale") as QuestNpc
	_check(mara != null, "Mara Vale Farmkeeper")
	if mara == null:
		_finish()
		return
	var farm_extra := false
	for quest in mara.extra_quests:
		if StringName(quest.get("id", &"")) == QUEST:
			farm_extra = true
	_check(farm_extra, "Mara Vale offers Farm main quest without replacing existing quests")

	QuestLog.start(QUEST)
	QuestlineExpansion.mark_speak(QUEST)
	_trigger(farmhouse, &"inspect_farmhouse")
	_check(not QuestlineExpansion.objective_done(QUEST, &"restore_farm_work"), "restore requires earlier Farm checks")
	_trigger(farm_barn, &"inspect_farm_barn")
	_trigger(cider_mill, &"inspect_cider_mill")
	_trigger(farmhouse, &"restore_farm_work")

	var objectives := QuestlineExpansion.objective_list(QUEST)
	for objective in objectives:
		var id := StringName(objective.get("id", &""))
		if id == &"return_to_farmkeeper":
			continue
		_check(QuestlineExpansion.objective_done(QUEST, id), "%s complete" % id)

	var coins_before := Progression.get_coins()
	var result := mara._respond_extra(inventory)
	_check(not result.is_empty(), "Farm return conversation")
	_check(QuestLog.is_completed(QUEST), "Farm main quest completes")
	_check(QuestlineExpansion.objective_done(QUEST, &"return_to_farmkeeper"), "return objective")
	_check(WorldState.is_outcome(QUEST, WorldState.OUTCOME_COMPLETED), "Farm outcome saved")
	_check(Progression.get_coins() == coins_before + 25, "shipped Farm reward coins once")
	var paid := Progression.get_coins()
	mara._respond_extra(inventory)
	_check(Progression.get_coins() == paid, "Farm no double pay")

	var saved_quests := QuestLog.save_data()
	var saved_world := WorldState.save_data()
	QuestLog.reset()
	WorldState.reset()
	QuestLog.load_data(saved_quests)
	WorldState.load_data(saved_world)
	_check(QuestLog.is_completed(QUEST), "Farm quest reload")
	_check(WorldState.is_outcome(QUEST, WorldState.OUTCOME_COMPLETED), "Farm outcome reload")

	farmhouse.free()
	farm_barn.free()
	cider_mill.free()
	inventory.queue_free()
	_finish()


func _load_room(file_name: String) -> Node3D:
	var packed := load("res://features/world/interiors/rooms/" + file_name) as PackedScene
	if packed == null:
		return null
	var room := packed.instantiate() as Node3D
	add_child(room)
	return room


func _trigger(room: Node3D, objective_id: StringName) -> void:
	var step := room.find_child("FarmQuest_%s" % objective_id, true, false) as QuestlineStep
	_check(step != null, "step %s exists" % objective_id)
	if step != null:
		step.interact(room)


func _finish() -> void:
	print("FARM_MAIN_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("FARM_MAIN_QUEST_SMOKE_OK" if _failures == 0 else "FARM_MAIN_QUEST_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
