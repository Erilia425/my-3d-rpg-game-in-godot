extends Node
## The testing house's scattered mushrooms are retained in source but hidden so
## they cannot clip through its shell. No mesh, collider, or scene content is removed.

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
	var packed := load("res://scenes/test_room.tscn") as PackedScene
	_check(packed != null, "testing room scene loads")
	if packed == null:
		_finish()
		return
	var room := packed.instantiate() as Node3D
	add_child(room)
	await get_tree().process_frame

	var mushrooms := room.find_child("Mushrooms", true, false)
	_check(mushrooms != null, "original Mushrooms node retained, not deleted")
	if mushrooms != null:
		_check(not mushrooms.visible, "Mushrooms root hidden")
		_check(not mushrooms.is_visible_in_tree(), "mushroom meshes cannot render into clipping positions")
		var child_mesh_count := 0
		for child in mushrooms.find_children("*", "MeshInstance3D", true, false):
			child_mesh_count += 1
		_check(child_mesh_count > 0, "mushroom art retained for later safe placement")

	_finish()


func _finish() -> void:
	print("MUSHROOMS_CLIPPING_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("MUSHROOMS_CLIPPING_SMOKE_OK" if _failures == 0 else "MUSHROOMS_CLIPPING_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
