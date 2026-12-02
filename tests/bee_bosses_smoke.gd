extends Node
## Stage check for the two flying bee bosses and their new grove location.

const SCENE := "res://features/world/bee/bee_groves.tscn"

var _failures: PackedStringArray = []
var _grove: Node3D


func _ready() -> void:
	await get_tree().process_frame
	QuestLog.reset()
	var packed := load(SCENE) as PackedScene
	_check(packed != null, "the bee grove scene loads")
	if packed == null:
		_finish()
		return
	_grove = packed.instantiate() as Node3D
	add_child(_grove)
	await get_tree().process_frame
	await get_tree().process_frame

	var matriarch := _grove.get_node_or_null("WaxenMatriarch") as Node3D
	var stinger := _grove.get_node_or_null("ThornStinger") as Node3D
	_check(matriarch != null, "the Waxen Matriarch waits in the hive grove")
	_check(stinger != null, "the Thorn-Stinger waits in the flowering grove")
	_check(_grove.get_node_or_null("GroveEnvironment") != null, "the grove is outdoors")
	_check(_grove.get_node_or_null("GroveSun") != null, "the grove has daylight")
	_check(_grove.get_node_or_null("HiveGrove") != null, "the hive arena exists")
	_check(_grove.get_node_or_null("ThornGrove") != null, "the flowering arena exists")
	if matriarch != null:
		_check(matriarch.get("boss_kind") == 0, "the Matriarch is the defensive boss")
	if stinger != null:
		_check(stinger.get("boss_kind") == 1, "the Thorn-Stinger is the aggressive boss")
		_check(stinger.get("attack_interval") < 3.0, "the aggressive boss is faster")

	var source_file := FileAccess.open(
		"res://features/world/town/town_realm.gd", FileAccess.READ
	)
	if source_file != null:
		var src := source_file.get_as_text()
		source_file.close()
		_check(src.contains("BeeGroveGate"), "a gate from town leads to the groves")

	await _check_smoker(matriarch)
	await _defeat(matriarch, "bee.matriarch", &"item.crownwax_heart", "Crownwax HeartDrop")
	await _defeat(stinger, "bee.thorn", &"item.hollowglass_stinger", "Hollowglass StingerDrop")
	_finish()


func _check_smoker(boss: Node3D) -> void:
	if boss == null:
		return
	var player := _grove.get_node_or_null("Player") as Node3D
	if player == null:
		return
	var inventory: InventoryComponent = (
		player.call("get_inventory_component") as InventoryComponent
	)
	var smoker := ItemDatabase.get_item(&"item.bee_smoker")
	_check(smoker != null, "Thatch's smoker exists")
	if smoker == null or inventory == null:
		return
	inventory.add_item(smoker, 2)
	player.global_position = boss.global_position + Vector3(0, 0, 3.0)
	boss.call("_engage")
	_check(bool(player.call("use_item", &"item.bee_smoker")), "the smoker is used from the bag")
	_check(bool(boss.get("calmed")), "the smoker calms the bee")
	var health := boss.get_node_or_null("HealthComponent") as HealthComponent
	if health != null:
		var before := health.get_health()
		health.take_damage(10.0)
		var lost := before - health.get_health()
		_check(lost >= 14.0, "a calmed bee takes extra damage (%.1f)" % lost)
	var remaining: int = inventory.get_amount(&"item.bee_smoker")
	print("SMOKER REMAINING: ", remaining)
	_check(remaining == 1, "one smoke charge was spent (%d)" % remaining)


func _defeat(boss: Node3D, sid: String, material_id: StringName, drop_name: String) -> void:
	if boss == null:
		return
	var health := boss.get_node_or_null("HealthComponent") as HealthComponent
	_check(health != null, "%s has a health pool" % sid)
	if health == null:
		return
	health.take_damage(9999.0)
	await get_tree().process_frame
	_check(bool(boss.get("defeated")), "%s can be defeated" % sid)
	_check(
		QuestLog.has_flag(StringName("bee.%s.defeated" % sid)),
		"%s defeat is remembered" % sid
	)
	var honey: Node = null
	var rare: Node = null
	for child in _grove.get_children():
		var child_name := String(child.name)
		if child_name == "save_bee_%s_honey" % sid.replace(".", "_"):
			honey = child
		if child_name == drop_name.replace(" ", "_"):
			rare = child
	_check(honey != null, "%s drops ordinary hive honey" % sid)
	if rare == null:
		for child in _grove.get_children():
			if child.get("item_id") == material_id:
				rare = child
				break
	_check(rare != null, "%s drops its rare craft material" % sid)
	if rare != null:
		_check(
			(rare as Node3D).global_position.y < 1.2,
			"%s drop is on the ground, not lost in the air" % sid
		)


func _finish() -> void:
	if _failures.is_empty():
		print("BEE_BOSSES_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("BEE_BOSSES_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
