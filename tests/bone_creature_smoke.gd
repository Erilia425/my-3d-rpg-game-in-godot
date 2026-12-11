extends Node
## Original bone creature: lore-based model, save state, and bone shard drop.

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	var packed := load("res://features/combat/bone_creature.tscn") as PackedScene
	_check(packed != null, "bone creature scene loads")
	if packed == null:
		_finish()
		return
	var creature := packed.instantiate() as BoneCreature
	_check(creature != null, "bone creature is typed")
	if creature == null:
		_finish()
		return
	add_child(creature)
	await get_tree().process_frame

	_check(creature.is_in_group(&"enemy"), "bone creature is an enemy")
	var health := creature.get_node_or_null("HealthComponent") as HealthComponent
	_check(health != null, "bone creature has health")
	var model := creature.find_child("BoneModel", true, false) as Node3D
	_check(model != null, "bone creature has its own model")
	if model != null:
		for part in ["Skull", "Jaw", "Vertebra", "Rib", "Pelvis", "Femur", "Humerus"]:
			_check(model.find_child(part, true, false) != null, "original part %s" % part)

	creature.set("save_id", &"enemy.test.bone")
	var saved: Dictionary = creature.save_data()
	_check(saved.has("dead") and saved.has("health"), "bone creature save data")
	_check(creature.get_save_id() == &"enemy.test.bone", "stable save id")

	if health != null:
		health.take_damage(1000.0)
	await get_tree().process_frame
	_check(bool(creature.save_data().get("dead", false)), "bone creature can die")
	var dropped := 0
	for child in get_tree().current_scene.get_children():
		var item_id: Variant = child.get("item_id")
		if item_id != null and String(item_id) == "item.bone_shard":
			dropped += 1
	_check(dropped == 1, "defeat drops one bone shard")

	var town := (load("res://scenes/town.tscn") as PackedScene).instantiate()
	add_child(town)
	for i in 4:
		await get_tree().process_frame
	var realm := town.find_child("Realm", true, false)
	var placed := realm.find_child("BoneCreatureCemetery", true, false) as Node3D
	_check(placed != null, "a bone creature walks the town cemetery")
	if placed != null:
		_check(String(placed.get("save_id")) == "enemy.town.bone_creature.cemetery", "cemetery creature has a stable id")
	_finish()


func _finish() -> void:
	print("BONE_CREATURE_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("BONE_CREATURE_SMOKE_OK" if _failures == 0 else "BONE_CREATURE_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
