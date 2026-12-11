extends Node
## The four outlying settlements are populated and use original 2D portraits.

var _checks := 0
var _failures := 0

const EXPECTED: Dictionary = {
	"Briarbank": ["Tamsin Knead", "Hollis Bramble", "Nell Ledger"],
	"Redmere": ["Ossa Marrow", "Warden Redd", "Sext Marrow"],
	"Ashfall": ["Maren Ash", "Pell", "Furnace Tender", "Copper Wire"],
	"Thornridge": ["Bryn Thorne", "Sable", "Gem Seller", "Hunter"],
}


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
	var real := 0
	for town_name in EXPECTED.keys():
		var names: Array = EXPECTED[town_name]
		var found := 0
		for child in realm.get_children():
			if not child.name.begins_with(String(town_name) + "_"):
				continue
			found += 1
			real += 1
			_check(child.has_method("get_interaction_text") or child.has_method("interact"), "%s villager is interactable" % child.name)
			_check(child.get("sprite_texture") != null, "%s uses a 2D portrait" % child.name)
			_check(String(child.get("npc_name")).length() > 0, "%s has a name" % child.name)
		_check(found >= names.size(), "%s has %d villagers" % [town_name, names.size()])
		for person_name in names:
			var wanted := String(town_name) + "_" + String(person_name).to_snake_case()
			_check(town.find_child(wanted, true, false) != null, "%s is present" % wanted)

	_check(real >= 14, "the outlying towns together have at least 14 villagers")
	_finish()


func _finish() -> void:
	print("OUTLYING_TOWNS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("OUTLYING_TOWNS_SMOKE_OK" if _failures == 0 else "OUTLYING_TOWNS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
