extends Node
## Lore-pass smoke test: canon text that is now readable in the world.
##
##   godot --headless --path . tests/lore_pass_smoke.tscn

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	_check_exploration_lines()
	await _check_town_notes()
	await _check_interior_notes()
	_check_thatch_honeys()
	_check_mossy_and_oak()

	if _failures.is_empty():
		print("LORE_PASS_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("LORE_PASS_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_exploration_lines() -> void:
	for id in [&"place.farm", &"place.cider_mill", &"place.lavender_field"]:
		_check(
			ExplorationLog.LINES.has(id),
			"%s has a written Field Notes line" % id
		)
		_check(
			not String(ExplorationLog.get_line(id)).is_empty(),
			"%s reads through the service" % id
		)


func _check_town_notes() -> void:
	var packed := load("res://scenes/town.tscn") as PackedScene
	var town := packed.instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame

	var lantern := town.get_node_or_null("Realm/ProjectLanternNote") as CaveNote
	_check(lantern != null, "a Project Lantern slip waits at the lavender field")
	if lantern != null:
		_check(
			_has(lantern.lines, "LTR-HOL-Δ"),
			"the slip names the task force without a year"
		)
		_check(_has(lantern.lines, "Do not answer it"), "the slip carries the field warning")
		_check(_no_year(lantern.lines), "the slip names no year")

	var ruins_notes := [
		"RuinsNameBoard", "RuinsLedgerPage", "RuinsPaleHoneyNote",
	]
	for node_name in ruins_notes:
		var note := town.get_node_or_null("Realm/%s" % node_name) as CaveNote
		_check(note != null, "%s tells the old settlement's story" % node_name)
		if note != null:
			_check(note.lines.size() >= 2, "%s has more than one line" % node_name)
			_check(_no_year(note.lines), "%s names no year" % node_name)
	# The physical traces are MeshInstance3D children of Realm and are merged
	# into batches by TownParts.merge_children, so only the sign survives by
	# name. Its label marks the site for the player.
	_check(
		town.get_node_or_null("Realm/OldSettlementSignLabel") != null,
		"the ruins are named on a sign"
	)
	_check(
		_has(
			PackedStringArray([ExplorationLog.get_line(&"place.ruins")]),
			"house-shaped gap"
		),
		"Field Notes describes what the forest cannot remember"
	)

	var whisper := town.get_node_or_null("Realm/WhisperingGroundNote") as CaveNote
	_check(whisper != null, "the Whispering Ground has a warning note")
	_check(
		town.get_node_or_null("Realm/WhisperingGroundSignLabel") != null,
		"the Whispering Ground has a sign"
	)
	if whisper != null:
		_check(_has(whisper.lines, "Listener Below"), "the note names the Listener Below")
		_check(_no_year(whisper.lines), "the note names no year")

	var realm := town.get_node_or_null("Realm")
	_check(realm != null, "the realm is present")
	_check(TownBuilding.HOUSE_SPRITES.size() == 3, "houses share the three painted cabin cuts")
	_check(
		ResourceLoader.exists("res://assets/models/dark_stone_cottage_02.glb"),
		"the dark stone cottage GLB is in the project"
	)
	_check(
		ResourceLoader.exists("res://features/world/structures/dark_stone_cottage_02.tscn"),
		"the dark stone cottage scene is in the project"
	)
	_check(
		ResourceLoader.exists("res://assets/models/house1_thatch_cottage.glb"),
		"the baked house-1 GLB is in the project"
	)
	var glb_houses := 0
	var remaining_house1 := 0
	var remaining_cottage_b := 0
	var buildings := town.get_node_or_null("Buildings")
	if buildings != null:
		for child in buildings.get_children():
			if child is TownBuilding:
				var building := child as TownBuilding
				var style := int(building.get("style"))
				if (style == TownBuilding.Style.COTTAGE or style == TownBuilding.Style.LONGHOUSE):
					if building.resolved_sprite_choice() == 1:
						remaining_cottage_b += 1
					if building.resolved_sprite_choice() == 0:
						remaining_house1 += 1
			elif child.get_node_or_null("Model") != null:
				glb_houses += 1
	_check(glb_houses >= 5, "all antler/dark-roof houses use the GLB")
	_check(
		buildings.get_node_or_null("BeeCottage") != null
		and buildings.get_node_or_null("BeeCottage").get_node_or_null("Model") != null,
		"Bee Cottage at (54.5, -31.5) is the GLB house"
	)
	_check(
		buildings.get_node_or_null("BeekeeperCottage") != null
		and buildings.get_node_or_null("BeekeeperCottage").get_node_or_null("Model") != null,
		"the Beekeeper's house uses the GLB instead of its PNG facade"
	)
	_check(
		buildings.get_node_or_null("HiveTower") != null
		and buildings.get_node_or_null("HiveTower").get_node_or_null("Model") != null,
		"the hive tower the user pointed at is the GLB"
	)
	_check(
		town.get_node_or_null("Gates/HiveTowerDoor") != null,
		"the hive tower door still leads inside"
	)
	_check(remaining_cottage_b == 0, "no antler facade remains on a cottage")
	_check(remaining_house1 == 0, "no green-thatch PNG facade remains on a cottage")
	var extras := 0
	for child in realm.get_children():
		if String(child.name).begins_with("House1Extra"):
			extras += 1
	_check(extras == 4, "four extra house-1 cottages stand in the villages")
	_check(
		town.get_node_or_null("Buildings/ChapelCottage") is TownBuilding,
		"other painted cottages keep their individual art"
	)
	for landmark in ["BellTower", "OldLoomTower", "AbandonedRuin", "RuinsB"]:
		_check(
			town.get_node_or_null("Buildings/" + landmark) is TownBuilding,
			landmark + " keeps its original art"
		)
	var house := town.get_node_or_null("Buildings/RowansHouse") as Node3D
	_check(
		ResourceLoader.exists("res://features/world/structures/hollow_woodland_cottage.tscn"),
		"the woodland cottage scene is in the project"
	)
	_check(house != null, "Rowan's house keeps its node name")
	if house != null:
		_check(house.get_node_or_null("Model") != null, "Rowan's house is the imported GLB cottage")
		_check(house.get_node_or_null("Collision") is StaticBody3D, "the replacement cottage is solid")
		_check(house.get_node_or_null("DoorAnchor") != null, "the cottage keeps a door anchor")
		var gate := town.get_node_or_null("Gates/RowansHouseDoor") as Node3D
		_check(
			gate != null and absf(gate.global_position.z - (house.global_position.z - 1.9)) < 1.0,
			"the interior door gate sits at the new doorstep"
		)
	var tree_art := town.find_children("TreeArt", "Sprite3D", true, false)
	if not tree_art.is_empty():
		var tree: Sprite3D = tree_art[0]
		var size: Vector3 = tree.get_parent().get("size")
		_check(tree.position.y < size.y * 0.48, "roadside trees sit down on the ground")
	if realm != null:
		var outlying := realm.find_children("AshfallHouse*", "Node3D", true, false)
		_check(not outlying.is_empty(), "Ashfall still has its houses")
		var painted_ok := true
		for outlier in outlying:
			var painted := outlier as TownBuilding
			if painted != null and painted.resolved_sprite_choice() > 2:
				painted_ok = false
		_check(painted_ok, "Ashfall painted houses use the three cabin cuts")
		_check(
			realm.get_node_or_null("CiderMillAutumnGround") != null,
			"the mill has its own permanent autumn ground"
		)
		_check(realm.get_node_or_null("AutumnSignLabel") != null, "the autumn pocket is signed")
		var mill := realm.get_node_or_null("CiderMillDoorGate") as Node3D
		_check(
			mill != null and mill.global_position.x < -200.0,
			"the cider mill moved beyond the western tree line"
		)
		var field := realm.get_node_or_null("LavenderFieldEarth") as Node3D
		_check(
			field != null and field.global_position.x < -350.0,
			"the lavender field moved out to the Hollow boundary"
		)
		var trees: Array = realm.get("_tree_entries")
		var autumn_trees := 0
		for entry in trees:
			var tint: Color = entry.get("tint", Color.WHITE)
			for shade in TownRealm.AUTUMN_TINTS:
				var target: Color = shade
				if (
					absf(tint.r - target.r) < 0.001
					and absf(tint.g - target.g) < 0.001
					and absf(tint.b - target.b) < 0.001
				):
					autumn_trees += 1
					break
		_check(autumn_trees > 10, "autumn trees grow around the mill (%d)" % autumn_trees)
		_check(
			ResourceLoader.exists("res://assets/audio/sfx/leaf_step_a.wav")
			and ResourceLoader.exists("res://assets/audio/sfx/leaf_step_b.wav"),
			"both leaf-step clips exist"
		)
		_check(
			realm.get_node_or_null("AutumnLeafAudio") != null,
			"the autumn pocket still has its own crunch emitter"
		)

	_check(town.get_node_or_null("Player/FootstepAudio") != null, "the player has a footstep component")
	_check(
		ResourceLoader.exists("res://assets/audio/sfx/step_wood.wav")
		and ResourceLoader.exists("res://assets/audio/sfx/step_stone.wav")
		and ResourceLoader.exists("res://assets/audio/sfx/step_grass.wav"),
		"wood, stone and grass step clips exist"
	)

	town.queue_free()
	await get_tree().process_frame


func _check_interior_notes() -> void:
	await _check_note_in(
		"res://features/world/interiors/rooms/keeper_office.tscn",
		"FailureStatesNote", ["Freeze", "Bloom", "Correction"]
	)
	await _check_note_in(
		"res://features/world/interiors/rooms/old_loom_tower.tscn",
		"ElsbysKnots", ["Elsby Mooring", "Ledger scraps"]
	)


func _check_note_in(path: String, node_name: String, needles: Array) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		_check(false, "%s loads" % path.get_file())
		return
	var room := packed.instantiate() as Node3D
	add_child(room)
	await get_tree().process_frame
	var note := room.get_node_or_null(node_name) as CaveNote
	_check(note != null, "%s is readable in %s" % [node_name, path.get_file()])
	if note != null:
		for needle in needles:
			_check(_has(note.lines, String(needle)), "%s mentions %s" % [node_name, needle])
		_check(_no_year(note.lines), "%s names no year" % node_name)
	room.queue_free()
	await get_tree().process_frame


func _check_thatch_honeys() -> void:
	for path in [
		"res://scenes/town.tscn",
		"res://features/world/interiors/rooms/beekeeper_cottage.tscn",
	]:
		var packed := load(path) as PackedScene
		if packed == null:
			continue
		var holder := packed.instantiate() as Node3D
		var thatch := holder.get_node_or_null("Villagers/Thatch")
		if thatch == null:
			thatch = holder.get_node_or_null("Thatch")
		var lines: PackedStringArray = thatch.get("greeting_lines") if thatch != null else PackedStringArray()
		_check(_has(lines, "Mourning Gold"), "Thatch in %s knows Mourning Gold" % path.get_file())
		_check(_has(lines, "Lanternshine"), "Thatch in %s knows Lanternshine" % path.get_file())
		holder.free()


func _check_mossy_and_oak() -> void:
	var packed := load("res://scenes/town.tscn") as PackedScene
	var town := packed.instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame

	var mossy := town.get_node_or_null("Villagers/Fern/LittleMade") as LittleMade
	_check(mossy != null, "the Little-Made travels with Fern")
	if mossy != null:
		_check(mossy.is_in_group(&"interactable"), "Mossy can be looked at")
		_check(_has(mossy.lines, "Elsby"), "Mossy's note names Elsby's knot")
		_check(_has(mossy.lines, "without belonging"), "Mossy is not a servant")
		_check(_no_year(mossy.lines), "Mossy's lines name no year")

	var oak := town.get_node_or_null("Realm/HollowOakNote") as CaveNote
	_check(oak != null, "the Hollow Oak has a readable note")
	_check(
		town.get_node_or_null("Realm/HollowOakSignLabel") != null,
		"the Hollow Oak is named by a sign"
	)
	var posts := 0
	for child in town.get_node("Realm").get_children():
		if child.name.begins_with("OakPavilionPost"):
			posts += 1
	_check(posts >= 8, "a pavilion stands around the oak (%d posts)" % posts)
	if oak != null:
		_check(_has(oak.lines, "strongest hives"), "the note remembers the oak's bees")
		_check(_has(oak.lines, "Yew-lined Path"), "the note places the Wyrdwood path")
		_check(_no_year(oak.lines), "the oak note names no year")

	_check(
		ExplorationLog.LINES.has(&"place.hollow_oak"),
		"the Hollow Oak has a Field Notes line"
	)

	var mossy_villager := town.get_node_or_null("Villagers/MossyVillager")
	_check(
		mossy_villager != null and String(mossy_villager.get("npc_name")) == "Bell's Helper",
		"the café NPC is no longer called Mossy"
	)
	town.queue_free()
	await get_tree().process_frame

	var bakery := (load("res://features/world/interiors/bakery_interior.tscn") as PackedScene).instantiate()
	var helper := bakery.get_node_or_null("MossyVillager")
	_check(
		helper != null and String(helper.get("npc_name")) == "Bell's Helper",
		"the bakery placement uses the new name too"
	)
	bakery.free()


func _has(lines: PackedStringArray, needle: String) -> bool:
	for line in lines:
		if line.contains(needle):
			return true
	return false


func _no_year(lines: PackedStringArray) -> bool:
	for line in lines:
		if line.contains("1974") or line.contains("1894") or line.contains("1904"):
			return false
	return true


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
