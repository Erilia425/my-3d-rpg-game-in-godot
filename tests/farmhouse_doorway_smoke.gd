extends Node
## Farmhouse has a usable bed without putting furniture in the only entrance.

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
	var packed := load("res://features/world/interiors/rooms/farmhouse.tscn") as PackedScene
	_check(packed != null, "farmhouse scene loads")
	if packed == null:
		_finish()
		return

	var room := packed.instantiate() as Node3D
	add_child(room)
	await get_tree().process_frame

	var bed := room.find_child("Bed", true, false) as StaticBody3D
	_check(bed != null, "farmhouse has a Bed")
	_check(bed != null and bed.has_method("interact"), "Bed is usable")

	var shape_node := bed.get_node_or_null("Collision") as CollisionShape3D if bed != null else null
	var box := shape_node.shape as BoxShape3D if shape_node != null else null
	_check(box != null, "Bed has collision geometry")
	if bed == null or shape_node == null or box == null:
		_finish()
		return

	var bed_center := bed.global_position + shape_node.position
	var bed_half := box.size * 0.5
	# Farmhouse's authored room size; no generated scene changes are needed.
	var room_half := Vector2(8.4, 7.2) * 0.5

	# Entrance is on +Z at x=0. Check a conservative strip through its middle.
	var doorway_min_x := -0.7
	var doorway_max_x := 0.7
	var doorway_min_z := room_half.y - 1.0
	var doorway_max_z := room_half.y
	var bed_min_x := bed_center.x - bed_half.x
	var bed_max_x := bed_center.x + bed_half.x
	var bed_min_z := bed_center.z - bed_half.z
	var bed_max_z := bed_center.z + bed_half.z
	var x_overlap := bed_max_x > doorway_min_x and bed_min_x < doorway_max_x
	var z_overlap := bed_max_z > doorway_min_z and bed_min_z < doorway_max_z
	_check(not (x_overlap and z_overlap), "Bed collision does not block the farmhouse entrance")

	_finish()


func _finish() -> void:
	print("FARMHOUSE_DOORWAY_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("FARMHOUSE_DOORWAY_SMOKE_OK" if _failures == 0 else "FARMHOUSE_DOORWAY_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
