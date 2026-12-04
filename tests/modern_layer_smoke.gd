extends Node
## Full-modern-layer first slice smoke test.
##
##   godot --headless --path . tests/modern_layer_smoke.tscn
##
## Scenes are instantiated but not added to the tree: the facts under test are
## authored node names and exported text, and adding a second player to the tree
## can make a gate or exit fire a real scene change mid-test.

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	_check_office()
	await _check_gate()
	await _check_cellar()
	_check_doorway()
	await _check_common_table()

	if _failures.is_empty():
		print("MODERN_LAYER_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("MODERN_LAYER_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_office() -> void:
	var packed := load("res://features/world/interiors/rooms/boundary_office.tscn") as PackedScene
	if packed == null:
		_check(false, "the boundary office scene loads")
		return
	var room := packed.instantiate() as Node3D

	for node_name in ["Agent047", "AgentVale"]:
		var agent := room.get_node_or_null(node_name)
		_check(agent != null, "%s stands in the office" % node_name)
		if agent != null:
			_check(
				String(agent.get("npc_name")).begins_with("Agent"),
				"%s is a Lantern agent" % node_name
			)

	var dossier := room.get_node_or_null("LanternDossier") as CaveNote
	_check(dossier != null, "the restricted dossier is readable")
	if dossier != null:
		_check(
			String(dossier.note_title).contains("LTR-HOL-Δ"),
			"the dossier uses a yearless file reference"
		)
		_check(_has(dossier.lines, "FERN"), "the dossier lists Fern as a subject")
		_check(_no_year(dossier.lines), "the dossier names no year")

	var notice := room.get_node_or_null("MissingNotice") as CaveNote
	_check(notice != null, "the missing-person notice is readable")
	if notice != null:
		_check(_has(notice.lines, "not necessarily"), "the notice explains the return rule")
		_check(_no_year(notice.lines), "the notice names no year")

	for report_name in ["Report047", "ReportVale"]:
		var report := room.get_node_or_null(report_name) as CaveNote
		_check(report != null, "%s is filed in the office" % report_name)
		if report != null:
			_check(
				String(report.note_title).contains("Agent"),
				"%s is a named agent report" % report_name
			)
			_check(_no_year(report.lines), "%s names no year" % report_name)
	room.free()


func _check_gate() -> void:
	var packed := load("res://scenes/town.tscn") as PackedScene
	if packed == null:
		_check(false, "the town scene loads")
		return
	var town := packed.instantiate() as Node3D
	# The gate is built in TownRealm._ready, so the scene must enter the tree.
	add_child(town)
	await get_tree().process_frame
	var gate := town.get_node_or_null("Realm/BoundaryOfficeGate") as Area3D
	_check(gate != null, "a gate leads from the Lavender Field to the office")
	if gate != null:
		_check(
			String(gate.get("target_scene")).ends_with("boundary_office.tscn"),
			"the gate points at the boundary office"
		)
		_check(bool(gate.get("interior")), "the gate records a doorstep")
	_check(
		town.get_node_or_null("Realm/BoundaryOfficeLabel") != null,
		"the office door is named"
	)

	var doorway_gate := town.get_node_or_null("Realm/KansasDoorwayGate") as Area3D
	_check(doorway_gate != null, "a second gate leads to the Kansas threshold")
	if doorway_gate != null:
		_check(
			String(doorway_gate.get("target_scene")).ends_with("kansas_doorway.tscn"),
			"the doorway gate points at the threshold"
		)
	_check(
		town.get_node_or_null("Realm/KansasDoorwayLabel") != null,
		"the threshold marker is named"
	)
	town.free()


func _check_cellar() -> void:
	var packed := load("res://features/world/interiors/rooms/cider_mill.tscn") as PackedScene
	if packed == null:
		_check(false, "the Cider Mill scene loads")
		return
	var room := packed.instantiate() as Node3D
	add_child(room)
	await get_tree().process_frame
	var note := room.get_node_or_null("SealedCellarNote") as CaveNote
	_check(note != null, "the sealed cellar has a note in the Cider Mill")
	if note != null:
		_check(_has(note.lines, "Cider-Dew"), "the note remembers Cider-Dew")
		_check(_has(note.lines, "reaches for something"), "the note says the thing below reaches")
		_check(_no_year(note.lines), "the cellar note names no year")

	var home_chest := room.get_node_or_null("HomeChest")
	_check(home_chest != null, "the mill has a painted home chest")
	if home_chest != null:
		_check(home_chest.get("loot_id") == &"item.fallmemory", "the mill chest holds Fallmemory")
		_check(bool(home_chest.get("use_sprite")), "the home chest uses the painted chest art")
	_check(room.get_node_or_null("ShelfItem") != null, "the mill has a shelf with an item")

	var fallmemory := room.get_node_or_null("FallmemoryLedger") as CaveNote
	_check(fallmemory != null, "the mill explains Fallmemory in writing")
	if fallmemory != null:
		_check(_has(fallmemory.lines, "season made portable"), "Fallmemory is a portable season")
		_check(_no_year(fallmemory.lines), "the Fallmemory note names no year")

	var first := room.get_node_or_null("FirstCiderLabel") as CaveNote
	_check(first != null, "the mill keeps a warning about the First Cider")
	if first != null:
		_check(_has(first.lines, "Hearth-Silk"), "the First Cider seal is named")
		_check(_no_year(first.lines), "the First Cider note names no year")

	var flask := room.get_node_or_null("FallmemoryFlask")
	_check(flask != null, "a Fallmemory flask waits in the mill")
	if flask != null:
		_check(flask.get("item_id") == &"item.fallmemory", "the flask holds Fallmemory")
		_check(not String(flask.get("save_id")).is_empty(), "the flask has a stable save id")
	_check(ItemDatabase.has_item(&"item.fallmemory"), "Fallmemory is a defined item")
	var fall_item := ItemDatabase.get_item(&"item.fallmemory")
	_check(
		fall_item != null and fall_item.restore_mana > 0.0,
		"Fallmemory restores memory when used"
	)
	room.free()


func _check_doorway() -> void:
	var packed := load("res://features/world/interiors/rooms/kansas_doorway.tscn") as PackedScene
	if packed == null:
		_check(false, "the Kansas doorway scene loads")
		return
	var room := packed.instantiate() as Node3D

	var threshold := room.get_node_or_null("KansasThreshold") as KansasThreshold
	_check(threshold != null, "a lone threshold stands in the lavender")
	if threshold != null:
		_check(_has(threshold.lines, "does not resemble"), "the door opens onto an unfamiliar forest")
		_check(
			String(threshold.get_interaction_text()).contains("Look"),
			"the doorway can be looked at"
		)
		_check(_no_year(threshold.lines), "the doorway names no year")

	var record := room.get_node_or_null("DoorwayNote") as CaveNote
	_check(record != null, "the doorway has a threshold record")
	if record != null:
		_check(_has(record.lines, "not the Hollow's Fog Surge"), "the record separates the two fogs")
		_check(_no_year(record.lines), "the record names no year")

	var log := room.get_node_or_null("ObservationLog") as CaveNote
	_check(log != null, "the lost observation team has a log")
	if log != null:
		_check(_has(log.lines, "Only one"), "the log records the single survivor")
		_check(_no_year(log.lines), "the log names no year")

	_check(
		ExplorationLog.ROOM_TITLES.has("kansas_doorway"),
		"Field Notes can name the new room"
	)
	room.free()


func _check_common_table() -> void:
	var packed := load("res://features/world/cave/deep_network.tscn") as PackedScene
	if packed == null:
		_check(false, "the Deep Network scene loads")
		return
	var cave := packed.instantiate() as Node3D
	add_child(cave)
	await get_tree().process_frame
	var cache := cave.get_node_or_null("DeepCacheCommonTable") as ThreadCache
	_check(cache != null, "the Common Table memory waits in the fourth room")
	if cache != null:
		_check(cache.save_id == &"deep.cache.common_table", "the memory has a stable id")
		_check(_has(cache.memory_lines, "no stopping point"), "the memory warns the repair has no brake")
	cave.queue_free()


func _has(lines: PackedStringArray, needle: String) -> bool:
	for line in lines:
		if line.contains(needle):
			return true
	return false


func _no_year(lines: PackedStringArray) -> bool:
	for line in lines:
		for year in ["1974", "1871", "1874", "1981", "1990", "2004"]:
			if line.contains(year):
				return false
	return true


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
