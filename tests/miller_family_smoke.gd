extends Node
## Part A verification for the Miller family integration (2026-12-11).
##
## Proves only the approved Part A facts:
##   1. `Trouble at the Old Mill` is offered by the world Oren Vale in each of his
##      placements, and the hub no longer spawns a generic copy of him.
##   2. The abandoned mill gate still exists, so the adventure stays reachable.
##   3. The reward cannot be collected twice.
##
## Nothing here creates a Farm NPC, names a character, or touches Part B.

const MILL := &"quest.trouble_at_old_mill"
const FARMHOUSE := "res://features/world/interiors/rooms/farmhouse.tscn"
const CIDER_MILL := "res://features/world/interiors/rooms/cider_mill.tscn"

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
	_check_definition()
	await _check_hub()
	await _check_placements()
	_check_single_payment()

	print("MILLER_FAMILY_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("MILLER_FAMILY_SMOKE_OK" if _failures == 0 else "MILLER_FAMILY_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)


## The questline definition now names Oren and marks him as world-placed.
func _check_definition() -> void:
	var definition := QuestlineExpansion.find_questline(MILL)
	_check(not definition.is_empty(), "the mill questline definition is registered")
	_check(String(definition.get("npc", "")) == "Oren Vale", "the giver is named Oren Vale")
	_check(bool(definition.get("giver_in_world", false)), "the giver is marked world-placed")
	_check(
		String(definition.get("summary", "")).begins_with("Oren Vale"),
		"the summary names Oren Vale"
	)
	_check(QuestLog.DEFS.has(MILL), "the quest stays registered in QuestLog")


## The hub builds one fewer NPC but the same number of gates.
func _check_hub() -> void:
	var town := (load("res://scenes/town.tscn") as PackedScene).instantiate()
	add_child(town)
	await get_tree().process_frame
	await get_tree().process_frame

	var hub := town.get_node_or_null("QuestlineHub")
	_check(hub != null, "the questline hub exists in the town")
	if hub == null:
		town.queue_free()
		await get_tree().process_frame
		return

	var hub_npcs := 0
	var hub_orens := 0
	var hub_mill_giver := false
	var gates := 0
	for child in hub.get_children():
		if child is AreaGate:
			gates += 1
		elif child is Npc:
			hub_npcs += 1
			if String(child.get("npc_name")) == "Oren Vale":
				hub_orens += 1
			if String(child.name).contains("trouble_at_old_mill"):
				hub_mill_giver = true

	_check(hub_orens == 0, "the hub spawns no generic Oren Vale")
	_check(not hub_mill_giver, "the hub spawns no copy of the mill giver")
	# Every definition still gets a gate: A4 keeps the abandoned mill reachable.
	_check(
		gates == QuestlineExpansion.QUESTLINE_DEFS.size(),
		"every questline gate still exists (%d of %d)" % [
			gates, QuestlineExpansion.QUESTLINE_DEFS.size()
		]
	)
	# Ten givers remain: eleven definitions minus the one placed in the world.
	_check(
		hub_npcs == QuestlineExpansion.QUESTLINE_DEFS.size() - 1,
		"the hub builds one fewer giver (%d)" % hub_npcs
	)

	# Oren appears exactly once in the town, from the runtime placement.
	var town_orens := 0
	for node in _all_nodes(town):
		if node is Npc and String(node.get("npc_name")) == "Oren Vale":
			town_orens += 1
	_check(town_orens == 1, "exactly one Oren Vale stands in the town (found %d)" % town_orens)

	town.queue_free()
	await get_tree().process_frame


## Both interior placements receive the errand from `attach_to_npc`.
func _check_placements() -> void:
	for path in [FARMHOUSE, CIDER_MILL]:
		var room := (load(path) as PackedScene).instantiate()
		add_child(room)
		await get_tree().process_frame

		var oren := _find_oren(room)
		_check(oren != null, "%s holds an Oren Vale" % path.get_file())
		if oren != null:
			var matches := 0
			for entry in oren.extra_quests:
				if StringName(entry.get("id", &"")) == MILL:
					matches += 1
			_check(
				matches == 1,
				"%s: Oren offers the mill errand exactly once (%d)" % [path.get_file(), matches]
			)

		room.queue_free()
		await get_tree().process_frame


## Completing the errand with Oren pays once and never again.
func _check_single_payment() -> void:
	QuestLog.reset()
	WorldState.reset()
	Progression.reset()

	var oren := QuestNpc.new()
	oren.npc_name = "Oren Vale"
	oren.extra_quests.append(QuestlineExpansion.MILL_QUEST_DEF.duplicate(true))
	var inventory := InventoryComponent.new()
	add_child(inventory)

	_check(QuestLog.start(MILL), "the mill errand can start")
	QuestlineExpansion.mark_speak(MILL)
	for objective in QuestlineExpansion.objective_list(MILL):
		var objective_id := StringName(objective.get("id", &""))
		if not QuestlineExpansion.objective_done(MILL, objective_id):
			QuestlineExpansion.mark_objective(MILL, objective_id)
	QuestlineExpansion.mark_return(MILL)
	_check(QuestlineExpansion.conditions_met(MILL), "every mill objective is met")

	oren._respond_extra(inventory)
	_check(QuestLog.is_completed(MILL), "Oren completes the mill errand")

	var coins := Progression.get_coins()
	_check(coins == 25, "Oren pays 25 coins once (got %d)" % coins)
	var trust := WorldState.get_trust(oren.get_person_id())

	oren._respond_extra(inventory)
	_check(Progression.get_coins() == coins, "a second turn-in pays no coins")
	_check(
		WorldState.get_trust(oren.get_person_id()) == trust,
		"a second turn-in adds no trust"
	)

	var saved := QuestLog.save_data()
	QuestLog.reset()
	QuestLog.load_data(saved)
	_check(QuestLog.is_completed(MILL), "the completion survives a save round trip")

	oren.free()
	inventory.free()


func _find_oren(root: Node) -> QuestNpc:
	for child in root.get_children():
		if child is QuestNpc and String(child.get("npc_name")) == "Oren Vale":
			return child
		var found := _find_oren(child)
		if found != null:
			return found
	return null


func _all_nodes(root: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child in root.get_children():
		result.append(child)
		result.append_array(_all_nodes(child))
	return result
