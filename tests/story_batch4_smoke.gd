extends Node
## Fourth story batch smoke test: walking, choices, reputation, door, pie, water.
##
##   godot --headless --path . tests/story_batch4_smoke.tscn

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	WorldState.reset()
	Ledger.reset()

	_check_walk()
	await _check_choices()
	_check_reputation()
	await _check_house()
	_check_water()

	WorldState.reset()
	Ledger.reset()
	if _failures.is_empty():
		print("STORY_BATCH4_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("STORY_BATCH4_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_walk() -> void:
	# Build a bare NPC without the billboard art so the primitive limbs exist.
	var npc := Npc.new()
	npc.call("_build_model")
	npc.call("_collect_walk_parts")
	var parts: Array = npc.get("_walk_parts")
	_check(parts.size() > 0, "an NPC has collectable walk limbs (%d)" % parts.size())
	npc.free()


func _check_choices() -> void:
	var packed := load("res://features/dialogue/dialogue_window.tscn") as PackedScene
	var window := packed.instantiate() as Control
	add_child(window)
	await get_tree().process_frame
	var choices: Array[Dictionary] = [
		{"text": "Welcome", "id": &"test.good"},
		{"text": "Reject", "id": &"test.bad"},
	]
	window.call(
		"open_dialogue_with_choices", "Fern", "At the door",
		PackedStringArray(["One line."]), choices
	)
	window.call("advance")
	var box := window.get_node_or_null("Panel/Margin/VBox/ChoiceBox") as VBoxContainer
	_check(box != null, "the choice buttons appear after the last line")
	if box != null:
		_check(box.get_child_count() == 2, "two choices are offered")
		var chosen: Array[StringName] = []
		window.choice_selected.connect(func(id: StringName) -> void: chosen.append(id))
		(box.get_child(1) as Button).pressed.emit()
		_check(chosen.size() == 1 and chosen[0] == &"test.bad", "pressing a choice reports its id")
		_check(not window.visible, "choosing closes the window")
	window.queue_free()
	await get_tree().process_frame


func _check_reputation() -> void:
	_check(StoryConsequences.get_good() == 0, "no good answers at the start")
	StoryConsequences.apply_choice(&"npc.fern", &"fern.reject", false)
	_check(StoryConsequences.get_bad() == 1, "a bad answer is counted")
	_check(StoryConsequences.get_pie_baker() == &"bell", "Bell takes the oven after a bad answer")
	_check(not StoryConsequences.is_pie_safe(), "the pie is not safe")
	StoryConsequences.apply_choice(&"npc.fern", &"fern.welcome", true)
	StoryConsequences.apply_choice(&"npc.fern", &"fern.welcome", true)
	_check(StoryConsequences.get_pie_baker() == &"fern", "kindness gives the oven back to Fern")
	_check(StoryConsequences.is_pie_safe(), "the pie is safe again")
	_check(StoryConsequences.mishap_due() == false, "one bad answer is not enough for a mishap")


func _check_house() -> void:
	var pending_was := Game.pending_intro
	Game.pending_intro = false
	WorldState.set_fact(&"intro.fern_nights_done", false)
	WorldState.set_counter(&"intro.fern_nights", 0)
	var packed := load("res://features/world/interiors/rooms/rowans_house.tscn") as PackedScene
	if packed == null:
		return
	var house := packed.instantiate() as Node3D
	var door := house.get_node_or_null("FernDoor") as FernDoor
	_check(door != null, "the front door is interactable")
	if door != null:
		_check(FernDoor.NIGHTS.size() == 3, "Fern returns on three nights")
		_check(
			door.get_interaction_text() == "Leave the house",
			"a silent front door still offers the way out"
		)
		_check(
			String(FernDoor.NIGHTS[2]["bad"]).contains("do not want you"),
			"the last night still allows a bad answer"
		)
	var pie := house.get_node_or_null("KitchenPie")
	_check(
		pie != null and String(pie.get("item_id")) == "item.pie",
		"the pie waits on the kitchen table"
	)
	var note := house.get_node_or_null("KitchenPieNote") as PieNote
	_check(note != null, "the frantic note waits beside it")
	if note != null:
		_check(_has(note.safe_lines, "~~Do not~~"), "the safe note has crossed-out words")
		_check(_has(note.unsafe_lines, "~~eat~~"), "the unsafe note has crossed-out words")
	house.free()
	Game.pending_intro = pending_was

	_check(ItemDatabase.get_item(&"item.pie") != null, "the pie is a real item")


func _check_water() -> void:
	var wade := RiverWade.new()
	_check(wade.stamina_drain_per_second > 0.0, "wading drains stamina")
	_check(not wade.deep_message.is_empty(), "deep water has its own line")
	wade.free()

	var town_packed := load("res://scenes/town.tscn") as PackedScene
	var town := town_packed.instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame
	var realm := town.get_node_or_null("Realm")
	var materials: Array = realm.get("_water_materials")
	_check(materials.size() > 0, "the realm animates its water materials (%d)" % materials.size())
	town.free()


func _has(lines: PackedStringArray, needle: String) -> bool:
	for line in lines:
		if line.contains(needle):
			return true
	return false


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
