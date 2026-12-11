extends Node
## The Bone Creature (and Underrooter) use the saveable contract, so they must
## join the `saveable` group and restore both their state and their corpse look.

var _checks := 0
var _failures := 0

const BONE_ID := &"enemy.test.bone.persist"
const ROOT_ID := &"enemy.test.underrooter.persist"


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _model(scene: Node) -> Node3D:
	return scene.find_child("BoneModel", true, false) as Node3D


func _ready() -> void:
	await get_tree().process_frame
	var packed := load("res://features/combat/bone_creature.tscn") as PackedScene
	_check(packed != null, "bone creature scene loads")
	if packed == null:
		_finish()
		return

	var bone := packed.instantiate() as BoneCreature
	bone.set("save_id", BONE_ID)
	add_child(bone)
	await get_tree().process_frame
	_check(bone.is_in_group(&"saveable"), "bone creature joins the saveable group")

	var health := bone.get_node_or_null("HealthComponent") as HealthComponent
	_check(health != null, "bone creature has health")
	if health != null:
		health.take_damage(1000.0)
	await get_tree().process_frame
	_check(bool(bone.save_data().get("dead", false)), "bone creature is dead")
	var model := _model(bone)
	_check(model != null and not model.visible, "dead bone creature is hidden")

	var collected := SaveManager.collect_saveables()
	_check(collected.has(String(BONE_ID)), "the save collector sees the bone creature")
	var saved: Dictionary = collected.get(String(BONE_ID), {})
	_check(bool(saved.get("dead", false)), "the save records the death")

	var copy := packed.instantiate() as BoneCreature
	copy.set("save_id", BONE_ID)
	add_child(copy)
	await get_tree().process_frame
	copy.load_data(saved)
	await get_tree().process_frame
	_check(bool(copy.save_data().get("dead", false)), "a loaded copy is still dead")
	var copy_model := _model(copy)
	_check(copy_model != null and not copy_model.visible, "a loaded corpse stays hidden")
	copy.load_data({"dead": false})
	await get_tree().process_frame
	_check(not bool(copy.save_data().get("dead", false)), "an alive save revives the copy")
	if copy_model != null:
		_check(copy_model.visible, "a revived copy is visible again")

	bone.queue_free()
	copy.queue_free()
	await get_tree().process_frame

	var root_packed := load("res://features/combat/underrooter.tscn") as PackedScene
	_check(root_packed != null, "underrooter scene loads")
	if root_packed != null:
		var root := root_packed.instantiate() as Underrooter
		root.set("save_id", ROOT_ID)
		add_child(root)
		await get_tree().process_frame
		_check(root.is_in_group(&"saveable"), "underrooter joins the saveable group")
		var root_health := root.get_node_or_null("HealthComponent") as HealthComponent
		if root_health != null:
			root_health.take_damage(1000.0)
		await get_tree().process_frame
		var root_model := _model(root)
		_check(root_model != null and not root_model.visible, "dead underrooter is hidden")
		root.queue_free()

	_finish()


func _finish() -> void:
	for child in get_children():
		child.free()
	print("BONE_CREATURE_PERSISTENCE_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print(
		"BONE_CREATURE_PERSISTENCE_SMOKE_OK"
		if _failures == 0 else "BONE_CREATURE_PERSISTENCE_SMOKE_FAILED"
	)
	get_tree().quit(1 if _failures > 0 else 0)
