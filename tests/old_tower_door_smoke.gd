extends Node
## Old Loom Tower stands on ground; outer and inner doors are real, not partial.

var _checks := 0
var _failures := 0

func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)
	else:
		print("PASS: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	var packed := load("res://scenes/town.tscn") as PackedScene
	if packed == null:
		_check(false, "town scene loads")
		_finish()
		return
	var town := packed.instantiate()
	add_child(town)
	await get_tree().process_frame

	var tower := town.get_node_or_null("Buildings/OldLoomTower") as Node3D
	_check(tower != null, "OldLoomTower exists")
	if tower != null:
		_check(absf(tower.global_position.y) < 0.001, "tower is not floating above ground")
		_check(tower.find_child("DoorPlate", true, false) != null, "tower has a door plate")
		_check(tower.find_child("Footing", true, false) != null or tower.get_child_count() > 0, "tower retained base art")

	var door := town.get_node_or_null("Gates/OldLoomTowerDoor") as Area3D
	_check(door != null, "OldLoomTowerDoor gate exists")
	if door != null:
		_check(String(door.get("target_scene")).ends_with("old_loom_tower.tscn"), "outer door targets OldLoomTower")
		var collision := door.get_node_or_null("Collision") as CollisionShape3D
		_check(collision != null, "outer door has collision")
		_check(collision == null or not collision.disabled, "outer door collision enabled")
		_check(bool(door.get("interior")), "outer door enters an interior")

	var interior_packed := load("res://features/world/interiors/rooms/old_loom_tower.tscn") as PackedScene
	if interior_packed != null:
		var interior := interior_packed.instantiate() as Node3D
		add_child(interior)
		await get_tree().process_frame
		_check(interior.find_child("ExitDoor", true, false) != null, "inner exit trigger")
		_check(interior.find_child("LoomStation", true, false) != null, "old tower interior content retained")
		interior.free()

	# `_shell()` adds these; `merge_children()` later folds them into anonymous
	# batches. Check construction before batching rather than expecting names.
	var shell_script: GDScript = load("res://features/world/interiors/interior_room.gd")
	var shell = shell_script.new() as Node3D
	shell._half = Vector2(2.2, 2.2)
	shell._materials()
	shell._shell()
	_check(shell.find_child("DoorPanel", true, false) != null, "inner door panel")
	_check(shell.find_child("DoorFrameL", true, false) != null, "inner left door frame")
	_check(shell.find_child("DoorFrameR", true, false) != null, "inner right door frame")
	_check(shell.find_child("DoorKnob", true, false) != null, "inner door knob")
	_check(shell.find_child("DoorLintel", true, false) != null, "inner door lintel")
	shell.free()

	town.free()
	_finish()


func _finish() -> void:
	print("OLD_TOWER_DOOR_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("OLD_TOWER_DOOR_SMOKE_OK" if _failures == 0 else "OLD_TOWER_DOOR_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
