extends Node
## Real town generated-flower density check; no existing flower asset/content is removed.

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
	var town := packed.instantiate()
	add_child(town)
	await get_tree().process_frame
	var realm := town.get_node("Realm")

	var ids: Array[int] = []
	ids.append(TownRealm.TEX_FLOWER.get_instance_id())
	for tex in TownRealm.TEX_FLOWER_CLUSTERS:
		ids.append(tex.get_instance_id())
	for tex in realm._flower_palette():
		ids.append(tex.get_instance_id())

	var flower_count := 0
	for entry in realm._ground_art:
		var tex: Texture2D = entry["texture"]
		if tex != null and ids.has(tex.get_instance_id()):
			flower_count += 1
	var total_count: int = realm._ground_art.size()
	var non_flower_count := total_count - flower_count

	_check(flower_count > 0, "flowers still generated")
	_check(flower_count < 5432, "generated flower count reduced from measured baseline")
	_check(flower_count <= 3000, "generated flower scatter is comfortably reduced")
	_check(non_flower_count == 355, "non-flower ground art count unchanged")

	print("FLOWER_GROUND_ART=%d GROUND_ART_TOTAL=%d NON_FLOWER=%d" % [flower_count, total_count, non_flower_count])
	print("FLOWER_DENSITY_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("FLOWER_DENSITY_SMOKE_OK" if _failures == 0 else "FLOWER_DENSITY_SMOKE_FAILED")
	town.free()
	get_tree().quit(1 if _failures > 0 else 0)
