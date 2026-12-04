extends Node
## Second lore batch smoke test: Woldings, Desirecap, Delay Protocol and the
## seven liminal crossings.
##
##   godot --headless --path . tests/lore_batch2_smoke.tscn

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	await _check_town()
	_check_keeper()
	_check_bakery()
	await _check_delay_protocol()

	if _failures.is_empty():
		print("LORE_BATCH2_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("LORE_BATCH2_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_town() -> void:
	var packed := load("res://scenes/town.tscn") as PackedScene
	if packed == null:
		_check(false, "the town scene loads")
		return
	var town := packed.instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame

	var wolding := town.get_node_or_null("Realm/WoldingWarning") as CaveNote
	_check(wolding != null, "a Wolding leaves a warning at the forest edge")
	if wolding != null:
		_check(_has(wolding.lines, "salt"), "the warning explains the offering")
		_check(_no_year(wolding.lines), "the warning names no year")

	var names := [
		"BrambleSpan", "SplitRail", "HoneyedWay", "Rootpath",
		"ParishWell", "SeamstressWell", "OrchardSink",
	]
	var rules: Dictionary = {}
	for name in names:
		var crossing := town.get_node_or_null("Realm/%s" % name) as LiminalCrossing
		_check(crossing != null, "%s enforces its rule" % name)
		if crossing != null:
			rules[int(crossing.get("rule"))] = true
			_check(crossing.rule_lines.size() >= 2, "%s explains its rule" % name)
		var rule_note := town.get_node_or_null("Realm/%sRule" % name) as CaveNote
		_check(rule_note != null, "%s has a readable rule note" % name)
		_check(
			town.get_node_or_null("Realm/%sLabel" % name) != null,
			"%s is marked in the world" % name
		)
	_check(rules.size() == 7, "all seven crossing rules are distinct (%d)" % rules.size())

	var borrowed := town.get_node_or_null("Realm/SplitRailRule") as CaveNote
	_check(
		borrowed != null and String(borrowed.get("sets_fact")) == "crossing.split.borrowed",
		"reading the Split Rail rule records the borrowed item"
	)
	town.free()


func _check_keeper() -> void:
	var packed := load("res://features/world/interiors/rooms/keeper_office.tscn") as PackedScene
	if packed == null:
		return
	var room := packed.instantiate() as Node3D
	var note := room.get_node_or_null("WoldingNote") as CaveNote
	_check(note != null, "the keeper's office has a Wolding bestiary page")
	if note != null:
		_check(_has(note.lines, "Loose Shadows"), "the page names Loose Shadows")
	room.free()


func _check_bakery() -> void:
	var packed := load("res://features/world/interiors/bakery_interior.tscn") as PackedScene
	if packed == null:
		return
	var room := packed.instantiate() as Node3D
	var note := room.get_node_or_null("DesirecapPantry") as CaveNote
	_check(note != null, "Bell's private pantry has a Desirecap note")
	if note != null:
		_check(_has(note.lines, "through the skull"), "the note states the cost of giving in")
		_check(_no_year(note.lines), "the note names no year")
	room.free()

	var town_packed := load("res://scenes/town.tscn") as PackedScene
	var town := town_packed.instantiate() as Node3D
	var bell := town.get_node_or_null("Villagers/AuntieBell")
	var greetings: PackedStringArray = bell.get("greeting_lines") if bell != null else PackedStringArray()
	_check(_has(greetings, "through the skull"), "Bell warns about Desirecaps herself")
	town.free()


func _check_delay_protocol() -> void:
	var packed := load("res://features/world/cave/deep_network.tscn") as PackedScene
	if packed == null:
		_check(false, "the Deep Network scene loads")
		return
	var cave := packed.instantiate() as Node3D
	add_child(cave)
	await get_tree().process_frame
	var cache := cave.get_node_or_null("DeepCacheDelayProtocol") as ThreadCache
	_check(cache != null, "the Delay Protocol waits in the fourth room")
	if cache != null:
		_check(
			_has(cache.memory_lines, "DESIGNATION ASSIGNED: FERN"),
			"the protocol names Fern without answering the First Child"
		)
		_check(_has(cache.memory_lines, "Bone Accountants"), "the memory names the Accountants")
		_check(
			_has(cache.memory_lines, "not written here"),
			"the reveal stays deliberately open"
		)
	cave.queue_free()


func _has(lines: PackedStringArray, needle: String) -> bool:
	for line in lines:
		if line.contains(needle):
			return true
	return false


func _no_year(lines: PackedStringArray) -> bool:
	for line in lines:
		for year in ["1974", "1894", "1904", "1871", "1874"]:
			if line.contains(year):
				return false
	return true


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
