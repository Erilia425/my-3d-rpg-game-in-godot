extends Node
## World-location registry smoke test.
##
##   godot --headless --path . tests/world_locations_smoke.tscn

var _failures: PackedStringArray = []
var _town_scene: Node3D = null


func _ready() -> void:
	await get_tree().process_frame
	QuestLog.reset()
	LoreDatabase.reset()
	WorldLocations.reset()

	_check_registry()
	await _check_redmere()
	await _check_briarbank()
	_check_discovery()

	QuestLog.reset()
	LoreDatabase.reset()
	WorldLocations.reset()
	# The town scene is intentionally left to the process teardown: closing the
	# map starts a coroutine in MapScreen, and freeing it here would interrupt
	# that await during a headless test.
	if _failures.is_empty():
		print("WORLD_LOCATIONS_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("WORLD_LOCATIONS_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_redmere() -> void:
	var found := false
	for definition in TownRealm.VILLAGES:
		if StringName(definition["kind"]) == &"redmere":
			found = true
			_check(
				String(definition["interiors"][0]).ends_with("redmere_burial_house.tscn"),
				"Redmere's doors lead to its own interior"
			)
	_check(found, "Redmere is a built settlement in the realm")

	var interior_path := "res://features/world/interiors/rooms/redmere_burial_house.tscn"
	_check(ResourceLoader.exists(interior_path), "Redmere's burial house exists")
	var interior := (load(interior_path) as PackedScene).instantiate() as Node3D
	add_child(interior)
	await get_tree().process_frame
	var note := interior.get_node_or_null("RedmereBoundaryNote") as CaveNote
	_check(note != null, "the boundary promise is readable indoors")
	if note != null:
		_check(
			String(note.get("lore_entry")) == "lore.redmere.peacekeepers",
			"reading it records the Peacekeeper lore"
		)
	remove_child(interior)
	interior.queue_free()

	var town := load("res://scenes/town.tscn") as PackedScene
	var scene := town.instantiate() as Node3D
	add_child(scene)
	await get_tree().process_frame
	_check(scene.get_node_or_null("Realm/RedmereWell") != null, "Redmere has its own well")
	_check(
		scene.get_node_or_null("Realm/HiddenMemoryRedmereBone") != null,
		"a hidden bone memory waits at Redmere"
	)
	_check(
		scene.get_node_or_null("Realm/Redmere_ossa_marrow") != null,
		"Ossa Marrow lives in Redmere"
	)
	_town_scene = scene


func _check_briarbank() -> void:
	var found := false
	for definition in TownRealm.VILLAGES:
		if StringName(definition["kind"]) == &"briarbank":
			found = true
			_check(
				String(definition["interiors"][0]).ends_with("briarbank_market_house.tscn"),
				"Briarbank's doors lead to its own interior"
			)
	_check(found, "Briarbank is a built settlement in the realm")

	var interior_path := "res://features/world/interiors/rooms/briarbank_market_house.tscn"
	_check(ResourceLoader.exists(interior_path), "Briarbank's market house exists")
	var interior := (load(interior_path) as PackedScene).instantiate() as Node3D
	var note := interior.get_node_or_null("BriarbankContract") as CaveNote
	_check(note != null, "the two-mark contract is readable indoors")
	interior.free()

	if is_instance_valid(_town_scene):
		_check(_town_scene.get_node_or_null("Realm/BriarbankWell") != null, "Briarbank has its own well")
		_check(
			_town_scene.get_node_or_null("Realm/HiddenMemoryBriarbankCrate") != null,
			"an unclaimed crate memory waits at Briarbank"
		)
		_check(
			_town_scene.get_node_or_null("Realm/Briarbank_tamsin_knead") != null,
			"Tamsin Knead lives in Briarbank"
		)


func _check_registry() -> void:
	_check(WorldLocations.LOCATIONS.size() == 48, "48 planned markers are registered")
	var expected := {
		WorldLocations.Category.SETTLEMENT: 7,
		WorldLocations.Category.WILDERNESS: 9,
		WorldLocations.Category.LANDMARK: 9,
		WorldLocations.Category.CROSSING: 7,
		WorldLocations.Category.SPECIAL: 2,
		WorldLocations.Category.VILLAGE: 14,
	}
	for category in expected:
		_check(
			WorldLocations.get_by_category(category).size() == int(expected[category]),
			"category %d has its planned count" % category
		)
	_check(
		WorldLocations.has_travel_scene(&"loc.mycelgrove"),
		"the Hollow has a real travel destination"
	)
	_check(
		not WorldLocations.has_travel_scene(&"loc.redmere"),
		"Redmere is a story marker until a region exists"
	)


func _check_discovery() -> void:
	_check(not WorldLocations.is_discovered(&"loc.briarbank"), "markers start unknown")
	LoreDatabase.discover(&"lore.briarbank.markets")
	_check(
		WorldLocations.is_discovered(&"loc.briarbank"),
		"finding Briarbank's lore reveals its marker"
	)
	LoreDatabase.discover(&"lore.redmere.burial")
	_check(
		WorldLocations.is_discovered(&"loc.redmere"),
		"finding Redmere's lore reveals its marker"
	)
	_check(
		HistoricalTimeline.get_timelines().has(&"timeline.redmere_burial"),
		"Redmere has its own timeline"
	)

	var blob := WorldLocations.save_data()
	WorldLocations.reset()
	_check(not WorldLocations.is_discovered(&"loc.briarbank"), "reset clears markers")
	WorldLocations.load_data(blob)
	_check(WorldLocations.is_discovered(&"loc.briarbank"), "markers survive a save")

	var save := SaveManager.build_save_dict({}, {})
	_check(save.get("world", {}).has("locations"), "the save carries a locations block")
	WorldLocations.reset()
	SaveManager.apply_save(save)
	_check(
		WorldLocations.is_discovered(&"loc.briarbank"),
		"markers survive a full save and load"
	)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
