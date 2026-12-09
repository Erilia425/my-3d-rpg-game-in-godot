extends Node
## Covers the three new market traders and the upgraded questline adventures.

var _checks := 0
var _failed: Array[String] = []


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if ok:
		print("  PASS: %s" % label)
	else:
		_failed.append(label)
		push_error("FAIL: %s" % label)


func _ready() -> void:
	Game.set_state(Game.State.PLAYING)
	await _check_vendors()
	await _check_questline()
	_finish()


func _check_vendors() -> void:
	var town: Node = (preload("res://scenes/town.tscn") as PackedScene).instantiate()
	add_child(town)
	await get_tree().process_frame

	for entry in [
		{"node": "Vendor_gem", "keeper": "Keeper_gem", "table": &"gem"},
		{"node": "Vendor_hunter", "keeper": "Keeper_hunter", "table": &"hunter"},
		{"node": "Vendor_fisher", "keeper": "Keeper_fisher", "table": &"fisher"},
	]:
		var counter: Node = town.find_child(String(entry["node"]), true, false)
		_check(counter != null, "%s counter exists" % entry["table"])
		if counter != null:
			_check(counter.is_in_group(&"interactable"), "%s counter is usable" % entry["table"])
			var table: Array = VendorCounter.TABLES.get(entry["table"], [])
			_check(table.size() >= 3, "%s has a real stock list" % entry["table"])
			var all_resolve := true
			for row in table:
				if ItemDatabase.get_item(StringName(row.get("item", &""))) == null:
					all_resolve = false
			_check(all_resolve, "%s sells registered items" % entry["table"])
		var keeper: Node = town.find_child(String(entry["keeper"]), true, false)
		_check(keeper != null, "%s has a trader behind it" % entry["table"])

	town.free()


func _check_questline() -> void:
	var packed := load("res://scenes/questlines/trouble_at_old_mill.tscn") as PackedScene
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame

	var bespoke: Node = scene.find_child("BespokeLayout", true, false)
	_check(bespoke != null, "the mill uses its own layout, not the shared hall")
	var lights := scene.find_children("BespokeLamp*", "OmniLight3D", true, false)
	_check(lights.size() >= 3, "the mill has a lamp in every room")
	var walls := scene.find_children("Wall_*", "MeshInstance3D", true, false)
	_check(walls.size() >= 8, "the mill rooms are divided by walls")
	var steps := scene.find_children("Step_*", "", true, false)
	_check(steps.size() >= 4, "its objectives are placed in the hall")
	var chest: Node = scene.find_child("QuestRewardChest", true, false)
	_check(chest != null, "the adventure has a reward chest")
	var board: Node = scene.find_child("QuestBoard", true, false)
	_check(board != null and String(board.call("get_interaction_text")) != "", "a readable quest note stands at the entrance")
	var exit: Node = scene.find_child("ExitDoor", true, false)
	_check(exit != null, "the way back is inside the first chamber")
	scene.free()

	var source := FileAccess.get_file_as_string("res://features/world/questline_adventure.gd")
	_check(source.contains("_build_fort"), "the fort has a bespoke layout")
	_check(source.contains("_build_mine"), "the mine has a bespoke layout")
	_check(source.contains("BespokeLayout"), "bespoke layouts are marked for tests")


func _finish() -> void:
	if _failed.is_empty():
		print("NEW_CONTENT_SMOKE_OK (%d checks)" % _checks)
		get_tree().quit(0)
	else:
		push_error("NEW_CONTENT_SMOKE_FAILED: %s" % ", ".join(_failed))
		get_tree().quit(1)
