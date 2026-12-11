extends Node
## The Underrooter: a lore regular enemy with its own root/fungal silhouette.

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	var packed := load("res://features/combat/underrooter.tscn") as PackedScene
	_check(packed != null, "underrooter scene loads")
	if packed == null:
		_finish()
		return
	var creature := packed.instantiate() as Underrooter
	_check(creature != null, "underrooter is typed")
	if creature == null:
		_finish()
		return
	add_child(creature)
	await get_tree().process_frame

	_check(creature.is_in_group(&"enemy"), "underrooter is an enemy")
	var model := creature.find_child("BoneModel", true, false) as Node3D
	_check(model != null, "underrooter has its own model")
	if model != null:
		for part in ["Stem", "Cap", "CapGlow", "Root", "RootTip", "Arm", "FungusNode"]:
			_check(model.find_child(part, true, false) != null, "root part %s" % part)
		_check(model.find_child("Skull", true, false) == null, "it is not a bone creature model")
		_check(model.find_child("Femur", true, false) == null, "no reused bone parts")

	var health := creature.get_node_or_null("HealthComponent") as HealthComponent
	_check(health != null and is_equal_approx(health.get_max_health(), 40.0), "underrooter has its own health pool")
	if health != null:
		health.take_damage(1000.0)
	await get_tree().process_frame
	_check(bool(creature.save_data().get("dead", false)), "underrooter can die")
	var dropped := 0
	for child in get_tree().current_scene.get_children():
		var item_id: Variant = child.get("item_id")
		if item_id != null and String(item_id) == "item.bone_shard":
			dropped += 1
	_check(dropped == 0, "it leaves no bones behind")

	var town := (load("res://scenes/town.tscn") as PackedScene).instantiate()
	add_child(town)
	for i in 4:
		await get_tree().process_frame
	var realm := town.find_child("Realm", true, false)
	var placed := realm.find_child("UnderrooterRuins", true, false) as Node3D
	_check(placed != null, "an underrooter grows among the ruins")
	if placed != null:
		_check(String(placed.get("save_id")) == "enemy.town.underrooter.ruins", "stable id")
	_finish()


func _finish() -> void:
	print("UNDERROOTER_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("UNDERROOTER_SMOKE_OK" if _failures == 0 else "UNDERROOTER_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
