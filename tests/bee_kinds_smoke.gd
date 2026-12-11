extends Node
## The apiary cycle shows the lore bee kinds as distinct flying bees.

var _checks := 0
var _failures := 0

const IDS: Array[StringName] = [&"bee.echobee", &"bee.honeybee", &"bee.cosmic"]


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	_check(BeeKinds.count() == 3, "three ambient bee kinds are named in lore")
	for id in IDS:
		var kind := BeeKinds.find(id)
		_check(not kind.is_empty(), "%s is defined" % String(id))
		if not kind.is_empty():
			_check(String(kind["name"]).length() > 0, "%s has a name" % String(id))
			_check(String(kind["note"]).length() > 0, "%s has lore" % String(id))

	var cycle := BeeCycle.new()
	cycle.bee_count = 6
	cycle.flower_points = [Vector2(2, 0), Vector2(-2, 1), Vector2(0, -3)]
	cycle.hive_points = [Vector3(0, 1, 0), Vector3(1, 1, 0)]
	add_child(cycle)
	await get_tree().process_frame

	var bees := cycle.get_bees()
	_check(bees.size() == 6, "the apiary cycle has six bees")
	var seen: Dictionary = {}
	for i in bees.size():
		var kind_id := cycle.get_kind(i)
		_check(IDS.has(kind_id), "bee %d has a lore kind" % i)
		seen[kind_id] = true
		var body := (bees[i] as Node3D).find_child("Body", true, false) as MeshInstance3D
		if body != null:
			var mat := body.material_override as StandardMaterial3D
			_check(mat != null, "bee %d has its kind colour" % i)
	_check(seen.size() == IDS.size(), "all three kinds appear among the bees")

	# The two lore-compatible bee bosses are still separate game content.
	_check(ResourceLoader.exists("res://features/world/bee/waxen_matriarch.tscn"), "Waxen Matriarch boss exists")
	_check(ResourceLoader.exists("res://features/world/bee/thorn_stinger.tscn"), "Thorn Stinger boss exists")
	_finish()


func _finish() -> void:
	print("BEE_KINDS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("BEE_KINDS_SMOKE_OK" if _failures == 0 else "BEE_KINDS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
