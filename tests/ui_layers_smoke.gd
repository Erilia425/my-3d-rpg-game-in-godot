extends Node
## HUD layering: full-screen panels must not cover each other in the wrong
## order, and the clock stack must not overlap itself.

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
	var root := Node3D.new()
	add_child(root)
	var player: Node = (preload("res://features/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	var hud: Node = (preload("res://features/ui/hud.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	await get_tree().process_frame
	await get_tree().process_frame
	hud.call("_refresh_clock")

	var map: Node = hud.get_node_or_null("MapScreen")
	var inventory: Node = hud.get_node_or_null("InventoryPanel")
	var journal: Node = hud.get_node_or_null("QuestJournal")
	var notes: Node = hud.get_node_or_null("FieldNotes")
	_check(map != null, "the HUD has a map")
	for pair in [
		{"panel": inventory, "name": "inventory"},
		{"panel": journal, "name": "journal"},
		{"panel": notes, "name": "field notes"},
	]:
		var panel: Node = pair["panel"]
		_check(panel != null, "the HUD has %s" % pair["name"])
		if map != null and panel != null:
			_check(
				map.get_index() < panel.get_index(),
				"the %s draws above the map" % pair["name"]
			)

	var time_label: Node = hud.find_child("TimeLabel", true, false) as Control
	var season: Node = hud.find_child("SeasonLabel", true, false) as Control
	var bounty: Node = hud.find_child("BountyLabel", true, false) as Control
	_check(time_label != null and season != null and bounty != null, "the clock stack exists")
	if time_label != null and season != null and bounty != null:
		_check(
			season.offset_top >= time_label.offset_bottom,
			"the season line sits below the clock"
		)
		_check(
			bounty.offset_top >= season.offset_bottom,
			"the bounty line sits below the season"
		)
		_check(
			season.offset_bottom <= bounty.offset_top + 1.0,
			"season and bounty do not overlap"
		)
	root.queue_free()
	_finish()


func _finish() -> void:
	if _failed.is_empty():
		print("UI_LAYERS_SMOKE_OK (%d checks)" % _checks)
		get_tree().quit(0)
	else:
		push_error("UI_LAYERS_SMOKE_FAILED: %s" % ", ".join(_failed))
		get_tree().quit(1)
