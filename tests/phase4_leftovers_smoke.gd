extends Node
## Phase 4 leftover-content smoke test.
##
##   godot --headless --path . tests/phase4_leftovers_smoke.tscn
##
## Covers the two deferred Phase 4 pieces: advanced magic lessons and the wider
## shop economy (two more vendor counters plus day/mood restocking at the
## market machine).

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	_check_lessons()
	_check_counters()
	await _check_restock()

	if _failures.is_empty():
		print("PHASE4_LEFTOVERS_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("PHASE4_LEFTOVERS_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_lessons() -> void:
	_check(MagicLessons.get_total() == 22, "the four curricula hold 22 lessons")
	_check(
		MagicLessons.get_lesson_count(&"seamstress") == 7,
		"the Seamstress teaches seven lessons"
	)
	for curriculum in [&"thatch", &"corin", &"silas"]:
		_check(
			MagicLessons.get_lesson_count(curriculum) == 5,
			"%s teaches five lessons" % curriculum
		)
	_check(
		MagicLessons.get_lesson_title(&"thatch", 3) == "Smoke is a promise",
		"Thatch's advanced lesson teaches the smoker"
	)
	_check(
		MagicLessons.get_lesson(&"seamstress", 6).has("relieve"),
		"the Seamstress's advanced lesson quiets the Ledger"
	)
	_check(
		MagicLessons.get_lesson(&"corin", 3).has("silk"),
		"Corin's advanced lesson repairs silk"
	)
	_check(
		MagicLessons.get_lesson(&"silas", 4).has("memory"),
		"Silas's advanced lesson restores memory"
	)


func _check_counters() -> void:
	for id in [&"bell", &"thatch", &"orrin"]:
		_check(VendorCounter.TABLES.has(id), "a counter table exists for %s" % id)
		var offers: Array = VendorCounter.TABLES[id]
		_check(offers.size() >= 3, "%s sells at least three goods" % id)
		for offer in offers:
			_check(
				ItemDatabase.get_item(offer["item"]) != null,
				"%s sells a real item: %s" % [id, offer["item"]]
			)

	_verify_counter_scene(
		"res://features/world/interiors/rooms/beekeeper_cottage.tscn",
		"ThatchCounter", &"thatch", &"npc.thatch"
	)
	_verify_counter_scene(
		"res://features/world/interiors/rooms/thornridge_forge.tscn",
		"OrrinCounter", &"orrin", &"npc.master_orrin"
	)


func _verify_counter_scene(path: String, node_name: String, table: StringName, vendor: StringName) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		_check(false, "%s loads" % path.get_file())
		return
	var room := packed.instantiate() as Node3D
	add_child(room)
	await get_tree().process_frame
	var counter := room.get_node_or_null(node_name) as VendorCounter
	_check(counter != null, "%s stands in %s" % [node_name, path.get_file()])
	if counter != null:
		_check(counter.table_id == table, "%s uses its own price list" % node_name)
		_check(counter.vendor_id == vendor, "%s remembers the right seller" % node_name)
		_check(not counter.get_offers().is_empty(), "%s has offers" % node_name)
	room.queue_free()
	await get_tree().process_frame


func _check_restock() -> void:
	var packed := load("res://scenes/town.tscn") as PackedScene
	if packed == null:
		_check(false, "the town scene loads")
		return
	var town := packed.instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame
	var machine := town.get_node_or_null("VendingMachine") as VendingMachine
	_check(machine != null, "the market machine is in the town")
	if machine == null:
		town.queue_free()
		return

	WorldClock.set_day(1)
	WorldState.reset()
	machine.call("_restock_for_day")
	var day_one := machine.get_remaining(0)
	_check(machine.get_stock_day() == 1, "stock is stamped with the current day")
	_check(day_one == 4, "day one keeps the authored stock (%d)" % day_one)

	WorldClock.set_day(4)
	machine.call("_restock_for_day")
	var day_four := machine.get_remaining(0)
	_check(machine.get_stock_day() == 4, "a new day restocks the machine")
	_check(day_four != day_one, "a different day changes the shelf (%d)" % day_four)

	WorldState.add_mood(5)
	machine.call("_restock_for_day")
	_check(
		machine.save_data().get("stock_mood", 0) == 5,
		"a flourishing town is remembered in the stock"
	)

	var saved := machine.save_data()
	_check(saved.has("stock_day"), "the save carries the stock day")
	machine.load_data({"unlocked": false, "remaining": {}})
	machine.load_data(saved)
	_check(machine.get_stock_day() == 4, "the stock day survives a save round trip")

	WorldState.reset()
	WorldClock.set_day(1)
	machine.call("_restock_for_day")
	_check(machine.get_remaining(0) == day_one, "returning to day one restores the base stock")
	town.queue_free()
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
