extends Node
## Shipped Blender GLBs are imported as town dressing.

var _checks := 0
var _failures := 0

const PLACEMENTS: Array[String] = [
	"GlbWovenBasket", "GlbHerbBundle", "GlbPotion",
	"GlbWildflowersApiary", "GlbWildflowersGreen",
	"GlbGhostSpider", "GlbMushroomForest",
]


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	var packed := load("res://scenes/town.tscn") as PackedScene
	_check(packed != null, "town scene loads")
	if packed == null:
		_finish()
		return
	var town := packed.instantiate()
	add_child(town)
	for i in 5:
		await get_tree().process_frame
	var realm := town.find_child("Realm", true, false)
	_check(realm != null, "town realm exists")
	if realm == null:
		_finish()
		return

	for name_text in PLACEMENTS:
		var node := realm.find_child(name_text, true, false) as Node3D
		_check(node != null, "%s is placed" % name_text)
		if node != null:
			_check(node.scale.x > 0.0, "%s has a usable scale" % name_text)
			var meshes := node.find_children("*", "MeshInstance3D", true, false)
			_check(meshes.size() > 0, "%s carries real GLB geometry" % name_text)

	# Missing GLBs stay absent: no placeholder is invented for them.
	for absent in ["GlbDoor", "GlbCart", "GlbDesk", "GlbGuest", "GlbWell"]:
		_check(realm.find_child(absent, true, false) == null, "%s is not faked" % absent)
	_finish()


func _finish() -> void:
	print("GLB_DRESSING_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("GLB_DRESSING_SMOKE_OK" if _failures == 0 else "GLB_DRESSING_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
