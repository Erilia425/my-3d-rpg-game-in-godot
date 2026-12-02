extends Node
## Stage-1 smoke test for The Web Below. Runs the real cave scene in memory:
## room blockout, two-key skeleton, wand/fuel rewards and the tripwire.
## Prints WEB_BELOW_SMOKE_OK on success.

const SCENE := "res://features/world/cave/web_below.tscn"
const KEY_ONE := &"item.cave_key_one"
const KEY_TWO := &"item.cave_key_two"

var _failures: PackedStringArray = []
var _cave: Node3D


func _ready() -> void:
	await get_tree().process_frame
	QuestLog.reset()

	var packed := load(SCENE) as PackedScene
	_check(packed != null, "the Web Below scene loads")
	if packed == null:
		_finish()
		return

	_cave = packed.instantiate() as Node3D
	add_child(_cave)
	await get_tree().process_frame
	await get_tree().process_frame

	_check_build()
	_check_input()
	_check_items()
	await _check_silk()
	_check_doors()
	await _check_trapdoors()
	_check_tripwire()
	await _check_boss()
	_finish()


func _check_input() -> void:
	_check(InputMap.has_action(&"use_tool"), "the tool action exists")
	if not InputMap.has_action(&"use_tool"):
		return
	var events := InputMap.action_get_events(&"use_tool")
	_check(not events.is_empty(), "the tool action has a binding")
	var middle := false
	for event in events:
		var mouse := event as InputEventMouseButton
		if mouse != null and mouse.button_index == MOUSE_BUTTON_MIDDLE:
			middle = true
	_check(middle, "the tool action is bound to the middle mouse button")


func _check_build() -> void:
	_check(_cave.get_room_count() == 9, "the dungeon has nine rooms (%d)" % _cave.get_room_count())
	for name in ["Old Foundations", "Listening Tunnel", "Burrow Hall",
			"Equipment Store", "Silkworks", "Webbed Chasm",
			"Last Threshold", "The Nest", "Quiet Chamber"]:
		_check(_cave.has_room(name), "room exists: %s" % name)
	_check(_cave.get_node_or_null("Player") != null, "the cave has a player")
	_check(_cave.get_node_or_null("HUD") != null, "the cave has a HUD")
	_check(_cave.get_node_or_null("Shell") != null, "the cave has blockout geometry")
	_check(_cave.get_node_or_null("CaveEnvironment") != null, "the cave is lit by an environment")
	var lights := 0
	for child in _cave.get_children():
		if String(child.name).begins_with("RoomLight"):
			lights += 1
	_check(lights == 9, "every room has a lamp (%d)" % lights)
	var foundations := _cave.get_node_or_null("Shell/OldFoundations")
	_check(foundations != null, "the entrance room has walls")
	if foundations != null:
		var north_pieces := 0
		for child in foundations.get_children():
			var child_name := String(child.name)
			if child_name.begins_with("WallN") and not child_name.ends_with("Lintel"):
				north_pieces += 1
		_check(
			north_pieces == 2,
			"the entrance has a doorway leading north into the cave (%d)" % north_pieces
		)
	_check(_cave.get_node_or_null("FoundationsNote") != null, "the entrance note is placed")
	_check(_cave.get_node_or_null("ThresholdNote") != null, "the threshold note is placed")


func _check_items() -> void:
	_check(ItemDatabase.get_item(KEY_ONE) != null, "Key One has an item definition")
	_check(ItemDatabase.get_item(KEY_TWO) != null, "Key Two has an item definition")
	_check(ItemDatabase.get_item(&"item.cinder_wand") != null, "the Cinder Wand has an item definition")
	_check(ItemDatabase.get_item(&"item.cinder_fuel") != null, "Cinder fuel has an item definition")
	var wand_def := ItemDatabase.get_item(&"item.cinder_wand")
	if wand_def != null:
		_check(wand_def.equip_slot == 3, "the Cinder Wand equips in the tool slot")
		_check(wand_def.icon != null, "the Cinder Wand has its own icon")
	for id in [&"item.cinder_fuel", &"item.cave_key_one", &"item.cave_key_two",
			&"item.wand_fuel_pouch", &"item.wand_ember_core", &"item.wand_long_nozzle",
			&"item.childs_spindle", &"item.spindle_cloak"]:
		var def := ItemDatabase.get_item(id)
		_check(def != null and def.icon != null, "%s has its own icon" % id)
	_check(
		RecipeDatabase.get_recipe(&"recipe.spindle_cloak") != null,
		"the Child's Spindle makes the Spindle Cloak"
	)
	# The bench lives in the seamstress layout. Instantiating the whole cottage
	# here would fire its exit gate under the cave player, so check the source.
	var room_script := FileAccess.open(
		"res://features/world/interiors/interior_room.gd", FileAccess.READ
	)
	_check(room_script != null, "the interior layout script is readable")
	if room_script != null:
		var source := room_script.get_as_text()
		room_script.close()
		_check(
			source.contains("CinderBench.new()"),
			"the attunement bench is built in the seamstress house"
		)

	var ground_wand := _pickup_for(&"item.cinder_wand")
	if ground_wand != null:
		_check(
			ground_wand.get("sprite_texture") != null,
			"the ground wand shows its art"
		)
	_check(_key_dropper() != null, "the last trapdoor spider carries Key One")
	_check(_pickup_for(KEY_ONE) == null, "Key One is hidden until the spider is defeated")
	_check(_pickup_for(KEY_TWO) != null, "Key Two is in the world")
	_check(
		_pickup_for(&"item.cinder_wand") != null,
		"the Cinder Wand waits in the equipment store"
	)
	var fuel := 0
	for child in _cave.get_children():
		if String(child.name).begins_with("save_cave_fuel"):
			fuel += 1
	_check(fuel >= 1, "at least one fuel refill is placed (%d)" % fuel)


func _key_dropper() -> Node:
	for child in _cave.get_children():
		if String(child.name).begins_with("Trapdoor") and child.get("drops_item") == KEY_ONE:
			return child
	return null


func _pickup_for(id: StringName) -> Node:
	for child in _cave.get_children():
		if String(child.name).begins_with("save_cave_") and child.get("item_id") == id:
			return child
	return null


func _check_stalkers() -> void:
	_check(_cave.get_stalker_count() == 2, "two Threadstalkers watch from the ceiling")
	var stalker: Node = _cave.get_node_or_null("Threadstalker1") as Node
	if stalker == null:
		return
	_check(stalker.is_in_group(&"enemy"), "a Threadstalker is a real enemy")
	_check(stalker.get("state") == 0, "it starts in the watching state")
	var health := stalker.get_node_or_null("HealthComponent") as HealthComponent
	if health == null:
		return
	health.take_damage(999.0)
	await get_tree().process_frame
	_check(bool(stalker.get("state") == 3), "it dies when defeated")
	_check(
		QuestLog.has_flag(&"web_below.stalker.cave.stalker.1"),
		"the stalker's death is remembered"
	)


func _check_reward_room() -> void:
	var cave_art := _cave.get_node_or_null("CaveArt")
	_check(cave_art != null, "cave art is placed")
	if cave_art != null:
		var floating := 0
		for child in cave_art.get_children():
			if String(child.name).begins_with("GhostSpider"):
				floating += 1
		_check(floating == 0, "no ghost spiders float in the air (%d)" % floating)

	var room := _cave.get_node_or_null("QuietChamber")
	_check(room != null, "the Quiet Chamber sits beyond the Nest")
	if room == null:
		return
	_check(room.get_node_or_null("CradleBase") != null, "an abandoned cradle waits there")
	_check(room.get_node_or_null("SealedContainer") != null, "a sealed memory container waits there")
	_check(room.get_node_or_null("LiraelNote") != null, "the old writing names Lirael Marrow")
	var nozzle: Node = null
	for child in room.get_children():
		if child.get("item_id") == &"item.wand_long_nozzle":
			nozzle = child
	_check(nozzle != null, "the long nozzle token is findable in the Quiet Chamber")
	_check(room.get_node_or_null("QuietChamberExit") != null, "the chamber has a route back out")
	for id in [&"item.missing_button", &"item.spider_silk_bundle",
			&"item.cave_keepers_token", &"item.memory_resin"]:
		var def := ItemDatabase.get_item(id)
		_check(def != null, "reward item exists: %s" % id)
		if id == &"item.missing_button" and def != null:
			_check(def.icon != null, "the unclaimed button has art")
		var pickup: Node = null
		for child in room.get_children():
			if child.get("item_id") == id:
				pickup = child
				break
		_check(pickup != null, "reward item is in the chamber: %s" % id)
		if pickup != null:
			_check(pickup.is_in_group(&"interactable"), "reward can be picked up: %s" % id)

	# The visible bundle must be a real pickup the player can interact with.
	var bundle: Node = room.get_node_or_null("save_cave_silk_bundle")
	_check(bundle != null, "the silk bundle the player sees is interactable")
	if bundle != null:
		var player := _cave.get_node_or_null("Player") as Node3D
		var inventory: InventoryComponent = (
			player.call("get_inventory_component") as InventoryComponent
			if player != null else null
		)
		if inventory != null:
			var before: int = inventory.get_amount(&"item.spider_silk_bundle")
			bundle.call("interact", player)
			_check(
				inventory.get_amount(&"item.spider_silk_bundle") == before + 1,
				"the silk bundle goes into the bag when collected"
			)


func _check_parkour() -> void:
	var chasm := _cave.get_node_or_null("Shell/Chasm")
	_check(chasm != null, "the Webbed Chasm has a chasm")
	if chasm == null:
		return
	var islands := 0
	for child in chasm.get_children():
		if String(child.name).begins_with("Island"):
			islands += 1
	_check(islands == 4, "four broken platforms cross the chasm (%d)" % islands)
	_check(chasm.get_node_or_null("NearLedge") != null, "the near ledge exists")
	_check(chasm.get_node_or_null("FarLedge") != null, "the far ledge exists")
	_check(chasm.get_node_or_null("RecoveryLedge") != null, "a lower ledge catches falls")
	_check(chasm.get_node_or_null("FallRecovery") != null, "falls return to the near ledge")
	_check(chasm.get_node_or_null("ChasmTripwire") != null, "a hanging strand is a trap")
	var threadlings := 0
	for child in _cave.get_children():
		if String(child.name).begins_with("Threadling"):
			threadlings += 1
	_check(threadlings >= 3, "pale spiders are real hostiles now (%d)" % threadlings)
	var strands := 0
	for child in chasm.get_children():
		if String(child.name).begins_with("HangingSilk"):
			strands += 1
	_check(strands == 2, "two hanging silk strands are visible (%d)" % strands)
	var key_two := _pickup_for(KEY_TWO)
	_check(key_two != null, "Key Two waits at the far side")
	if key_two != null and key_two is Node3D:
		_check(
			(key_two as Node3D).global_position.z < -95.0,
			"Key Two is beyond the jump, not on the near ledge"
		)


func _check_silk() -> void:
	await _check_stalkers()
	_check_reward_room()
	_check_parkour()
	_check(_cave.get_burnable_count() == 2, "two ordinary silk curtains block the route")
	var silk := _cave.get_node_or_null("SilkworksFrame")
	_check(silk != null, "the Silkworks frame has a burnable curtain")
	if silk == null:
		return
	_check(not bool(silk.get("burned")), "the curtain starts intact")
	var player := _cave.get_node_or_null("Player") as PlayerController
	if player == null:
		return
	var inventory := player.get_inventory_component()
	_check(not player.use_tool(), "without the wand the tool does nothing")
	var wand := ItemDatabase.get_item(&"item.cinder_wand")
	var fuel := ItemDatabase.get_item(&"item.cinder_fuel")
	_check(inventory.add_item(wand, 1) == 1, "the wand is obtained")
	var fuel_before := inventory.get_amount(&"item.cinder_fuel")
	_check(not player.use_tool(), "without fuel the tool still does nothing")
	_check(inventory.add_item(fuel, 3) == 3, "charcoal fuel is obtained")
	player.global_position = silk.global_position + Vector3(0, 0, 2.0)
	_check(player.use_tool(), "the wand burns silk in reach")
	_check(bool(silk.get("burned")), "the curtain is burned away")
	_check(
		inventory.get_amount(&"item.cinder_fuel") == fuel_before + 2,
		"one fuel charge was spent, not three"
	)
	_check(not player.use_tool(), "a burned curtain cannot burn twice")
	_check(
		inventory.get_amount(&"item.cinder_fuel") == fuel_before + 2,
		"a refused burn costs no fuel"
	)


func _check_doors() -> void:
	var equipment := _cave.get_node_or_null("EquipmentDoor")
	var nest := _cave.get_node_or_null("NestDoor")
	_check(equipment != null, "the equipment store has a locked door")
	_check(nest != null, "the nest has a locked door")
	if equipment != null:
		_check(equipment.get("required_item") == KEY_ONE, "the equipment door needs Key One")
	if nest != null:
		_check(nest.get("required_item") == KEY_TWO, "the nest door needs Key Two")
	if equipment != null:
		_check(bool(equipment.get("consume_key")), "a spent equipment key is removed")
	if nest != null:
		_check(bool(nest.get("consume_key")), "a spent nest key is removed")


func _check_trapdoors() -> void:
	_check(_cave.get_trapdoor_count() == 3, "three trapdoor spiders wait in the hall")
	var spider := _key_dropper()
	if spider == null:
		return
	var player := _cave.get_node_or_null("Player") as Node3D
	_check(not spider.is_in_group(&"enemy"), "a hidden spider cannot be hit")
	if player != null:
		spider.call("_on_line_crossed", player)
	_check(spider.is_in_group(&"enemy"), "a sprung trapdoor spider can be fought")
	_check(
		spider.get("save_id") == &"cave.trapdoor.3",
		"the key carrier has a stable save id"
	)
	# Simulate the kill: the key must appear as a saveable world pickup.
	spider.call("_on_died")
	await get_tree().process_frame
	var dropped := _pickup_for(KEY_ONE)
	_check(dropped != null, "defeating the last spider drops Key One")
	if dropped != null:
		_check(
			dropped.is_in_group(&"saveable"),
			"the dropped key survives a save"
		)


func _check_tripwire() -> void:
	var wire := _cave.get_node_or_null("ListeningTripwire") as Area3D
	_check(wire != null, "the listening tunnel has a tripwire")
	if wire == null:
		return
	var player := _cave.get_node_or_null("Player") as Node3D
	if player != null:
		wire.call("_on_body_entered", player)
	_check(wire.call("is_triggered"), "the tripwire fires once")
	_check(
		QuestLog.has_flag(&"web_below.tunnel_tripwire"),
		"the tripwire remembers it fired"
	)


func _check_boss() -> void:
	var arena := _cave.get_node_or_null("Arena")
	_check(arena != null, "the Nest has an arena")
	if arena != null:
		var guards := 0
		for child in arena.get_children():
			if String(child.name).begins_with("NestGuard"):
				guards += 1
				_check(bool(child.get("guard_mode")), "the nest guard stands openly")
				_check(child.is_in_group(&"enemy"), "the nest guard fights")
		_check(guards == 2, "two guards face the player before the boss (%d)" % guards)

	var boss: Node = _cave.call("get_boss") as Node
	_check(boss != null, "the offspring waits in the Nest")
	if boss == null:
		return
	_check(boss.get_phase_name() == "Protected", "the boss starts behind ordinary silk")
	_check(boss.is_in_group(&"enemy"), "the boss is a fight, not scenery")
	var health := boss.get_node_or_null("HealthComponent") as HealthComponent
	_check(health != null, "the boss has a health pool")
	if health == null:
		return

	# Waking it arms the burnable outer web. Stand at the Nest door first so
	# the burn range check is honest rather than bypassed.
	var player := _cave.get_node_or_null("Player") as Node3D
	if player != null:
		player.global_position = boss.global_position + Vector3(0, 0, 2.5)
	boss.call("_engage")
	_check(boss.is_in_group(&"burnable_silk"), "the outer web can be burned once engaged")
	var before := health.get_health()
	health.take_damage(10.0)
	_check(
		is_equal_approx(health.get_health(), before),
		"blades cannot hurt the boss through the outer web"
	)
	_check(boss.call("try_burn", _cave.get_node("Player")), "fire exposes the knot")
	_check(boss.get_phase_name() == "Exposed", "the boss enters the exposed phase")
	_check(not boss.is_in_group(&"burnable_silk"), "the burned web cannot burn twice")
	health.take_damage(10.0)
	_check(health.get_health() < before, "the exposed knot takes ordinary damage")

	health.set_health(health.get_max_health() * 0.3)
	health.take_damage(1.0)
	_check(boss.get_phase_name() == "Unravelling", "low health unravels the boss")
	health.take_damage(999.0)
	await get_tree().process_frame
	_check(bool(boss.get("defeated")), "the boss can be defeated")
	_check(QuestLog.has_flag(&"web_below.child_defeated"), "the defeat is remembered")
	var reward := _cave.get_node_or_null("Arena/MemoryThreadDrop")
	_check(reward != null, "the Memory Thread is left behind")
	if reward != null:
		_check(
			reward.get("item_id") == &"item.memory_thread",
			"the reward is the story item"
		)
	var spindle := _cave.get_node_or_null("Arena/ChildSpindleDrop")
	if spindle != null:
		_check(
			(spindle as Node3D).global_position.distance_to(
				(boss as Node3D).global_position
			) < 3.0,
			"the spindle drop is beside the boss, not in another room"
		)
	_check(spindle != null, "the boss drops a crafting spindle too")
	if spindle != null:
		_check(
			spindle.get("item_id") == &"item.childs_spindle",
			"the spindle is a craft material"
		)
		_check(spindle.get("sprite_texture") != null, "the dropped spindle has art")


func _finish() -> void:
	if _failures.is_empty():
		print("WEB_BELOW_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("WEB_BELOW_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
