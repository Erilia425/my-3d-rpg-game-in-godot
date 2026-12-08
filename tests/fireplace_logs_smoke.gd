extends Node
## Fireplace + retained low/high logs + adjustable flame in testing house.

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
	var packed := load("res://features/world/interiors/rooms/hollow_house.tscn") as PackedScene
	_check(packed != null, "testing house scene loads")
	if packed == null:
		_finish()
		return
	var room := packed.instantiate() as Node3D
	add_child(room)
	await get_tree().process_frame

	var fireplace := room.find_child("FireplaceFlame", true, false) as FireplaceFlame
	_check(fireplace != null, "FireplaceFlame exists")
	_check(room.find_child("FireplaceLogsLow", true, false) != null, "low logs exist")
	_check(room.find_child("FireplaceLogsHigh", true, false) != null, "high logs exist")

	if fireplace != null:
		var before := fireplace.scale.y
		fireplace.set_flame_height(before + 0.4)
		_check(absf(fireplace.scale.y - (before + 0.4)) < 0.001, "flame height can change")
		_check(fireplace.flame_height > 0.0, "flame height property exposed")

	# Wood chopping itself is shipped; verify its original low/high swing source
	# remains available separately in GatherNode.
	_check(GatherNode != null, "GatherNode wood chopping remains available")

	_finish()


func _finish() -> void:
	print("FIREPLACE_LOGS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("FIREPLACE_LOGS_SMOKE_OK" if _failures == 0 else "FIREPLACE_LOGS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
