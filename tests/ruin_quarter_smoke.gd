extends Node
## The CC0 ruin pieces form a forgotten quarter around the old settlement.

const PIECES := {
	"ForgottenCathedral": "res://assets/models/ruins/cathedral_ruin.glb",
	"ForgottenArch": "res://assets/models/ruins/ruin_arch.glb",
	"ForgottenStones": "res://assets/models/ruins/speaking_stones.glb",
	"ForgottenTemple": "res://assets/models/ruins/temple_ruin.glb",
}

var _checks := 0
var _failed := 0


func _ready() -> void:
	_check_assets()
	await _check_world()
	print("RUIN_CHECKS=%d FAILED=%d" % [_checks, _failed])
	print("RUIN_QUARTER_SMOKE_OK" if _failed == 0 else "RUIN_QUARTER_SMOKE_FAILED")
	get_tree().quit(1 if _failed > 0 else 0)


func _check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		push_error("FAIL: %s" % label)


func _check_assets() -> void:
	for path in PIECES.values():
		_check("%s exists" % path, ResourceLoader.exists(path))
		var scene := load(path) as PackedScene
		_check("%s loads as a scene" % path, scene != null)


func _check_world() -> void:
	var town := (load("res://scenes/town.tscn") as PackedScene).instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame
	var realm := town.get_node_or_null("Realm") as Node3D
	_check("the realm is present", realm != null)
	if realm == null:
		return

	for name in PIECES.keys():
		var holder := realm.get_node_or_null(String(name)) as Node3D
		_check("%s stands outside town" % name, holder != null)
		if holder == null:
			continue
		var model := holder.get_node_or_null("Model") as Node3D
		_check("%s has an imported model" % name, model != null)
		var meshes := holder.find_children("*", "MeshInstance3D", true, false)
		_check("%s draws stone geometry (%d)" % [name, meshes.size()], not meshes.is_empty())

	var note := realm.get_node_or_null("ForgottenQuarterNote")
	_check("the quarter has one readable note", note != null)
	_check("the note is an interactable", note != null and note.is_in_group(&"interactable"))
	var line := ExplorationLog.get_line(&"place.ruins")
	_check("Field Notes remembers the unnamed quarter", line.contains("quarter") and line.contains("nothing at all"))

	town.queue_free()
	await get_tree().process_frame
