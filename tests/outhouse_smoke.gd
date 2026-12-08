extends Node
## Original standalone Outhouse room, retained alongside every shipped room.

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
	var packed := load("res://features/world/interiors/rooms/outhouse.tscn") as PackedScene
	_check(packed != null, "Outhouse scene loads")
	if packed == null:
		_finish()
		return
	var room := packed.instantiate() as Node3D
	add_child(room)
	await get_tree().process_frame

	_check(room.get("layout") == &"outhouse", "Outhouse layout")
	_check(room.find_child("Floor", true, false) != null, "floor")
	_check(room.find_children("*", "MeshInstance3D", true, false).size() > 4, "walls and room art")
	_check(room.find_children("*", "CollisionShape3D", true, false).size() > 4, "wall/floor collision")
	_check(room.find_child("ExitDoor", true, false) != null, "usable exit")
	_check(room.find_child("Player", true, false) != null, "player")
	_check(room.find_child("HUD", true, false) != null, "HUD")

	# Batching intentionally removes generated mesh names after merging; check
	# Outhouse construction before `_home_variation()` runs `merge_children()`.
	var shell_script: GDScript = load("res://features/world/interiors/interior_room.gd")
	var shell = shell_script.new() as Node3D
	shell._half = Vector2(1.7, 1.7)
	shell._materials()
	shell._outhouse()
	_check(shell.find_child("OuthouseSeatTop", true, false) != null, "usable seat construction")
	_check(shell.find_child("OuthouseSeatBack", true, false) != null, "seat back construction")
	_check(shell.find_child("OuthouseShelf", true, false) != null, "shelf construction")
	shell.free()

	room.free()

	# Reachable original placement on the shipped Farm, without changing any
	# existing door or scene id.
	var town_packed := load("res://scenes/town.tscn") as PackedScene
	if town_packed != null:
		var town := town_packed.instantiate()
		add_child(town)
		await get_tree().process_frame
		var door := town.get_node_or_null("Realm/OuthouseDoor") as Area3D
		_check(door != null, "OuthouseDoor reachable from Farm")
		if door != null:
			_check(String(door.get("target_scene")).ends_with("outhouse.tscn"), "OuthouseDoor targets Outhouse")
			_check(bool(door.get("interior")), "OuthouseDoor enters interior")
			var collision := door.get_node_or_null("Collision") as CollisionShape3D
			_check(collision != null and not collision.disabled, "OuthouseDoor collision")
		town.free()

	_finish()


func _finish() -> void:
	print("OUTHOUSE_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("OUTHOUSE_SMOKE_OK" if _failures == 0 else "OUTHOUSE_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
