extends Node
## A gate must not re-arm the moment the player steps just outside its box.
## That was the Bone Meadow loop: returning put the player a metre away, and the
## next step sent them back into the scene.

var _checks := 0
var _failed := 0


func _ready() -> void:
	await get_tree().process_frame

	var gate := Area3D.new()
	gate.set_script(load("res://features/world/area_gate.gd"))
	gate.name = "TestGate"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 2.4, 1.2)
	shape.shape = box
	gate.add_child(shape)
	add_child(gate)

	var body := CharacterBody3D.new()
	body.name = "TestPlayer"
	body.add_to_group(&"player")
	add_child(body)

	# One step outside the box but well inside arm_radius: still unarmed.
	body.global_position = Vector3(0, 0, 1.8)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check("a nearby return point does not arm the gate", not bool(gate.call("is_armed")))

	# Walk well away: the gate becomes usable again.
	body.global_position = Vector3(0, 0, 8.0)
	await get_tree().create_timer(0.35).timeout
	_check("the gate arms once the player is clear", bool(gate.call("is_armed")))

	print("CHECKS=%d FAILED=%d" % [_checks, _failed])
	if _failed == 0:
		print("AREA_GATE_REARM_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("AREA_GATE_REARM_SMOKE_FAILED")
		get_tree().quit(1)


func _check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		push_error("FAIL: %s" % label)
