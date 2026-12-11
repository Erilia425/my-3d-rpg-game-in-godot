extends Node
## Lore-named landmarks in all seven outer regions of the town realm.

var _checks := 0
var _failures := 0

const SITES: Array[Dictionary] = [
	{"name": "MarrowWoodMark", "words": "MARROW WOOD", "fact": &"discover.marrow_wood"},
	{"name": "BloodForestMark", "words": "BLOOD FOREST", "fact": &"discover.blood_forest"},
	{"name": "RootCrownedMark", "words": "THE ROOT-CROWNED MOTHER", "fact": &"discover.root_crowned_mother"},
	{"name": "NightMarketMark", "words": "A THRESHOLD, NOT A PLACE", "fact": &"discover.night_market_threshold"},
	{"name": "LavenderMark", "words": "LAVENDER FIELD", "fact": &"discover.lavender_field"},
	{"name": "WesternFordMark", "words": "WESTERN RIVER FORD", "fact": &"discover.western_river"},
	{"name": "BrambleValleyMark", "words": "BRAMBLED RIVER VALLEY", "fact": &"discover.brambled_valley"},
	{"name": "AshfallRoadMark", "words": "ASHFALL", "fact": &"discover.ashfall_road"},
	{"name": "SilentForestMark", "words": "SILENT FOREST", "fact": &"discover.silent_forest"},
	{"name": "StonebridgeRoadMark", "words": "STONEBRIDGE", "fact": &"discover.stonebridge_road"},
	{"name": "BriarwellRoadMark", "words": "BRIARWELL", "fact": &"discover.briarwell_road"},
	{"name": "FarmRoadMark", "words": "THE FARM", "fact": &"discover.farm"},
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

	for site in SITES:
		var name_text := String(site["name"])
		var label := town.find_child(name_text + "Label", true, false) as Label3D
		_check(label != null, "%s sign exists" % name_text)
		if label != null:
			_check(String(label.text) == String(site["words"]), "%s names the lore site" % name_text)
		var note := town.find_child(name_text + "Note", true, false) as CaveNote
		_check(note != null, "%s note exists" % name_text)
		if note != null:
			_check(StringName(note.get("sets_fact")) == StringName(site["fact"]), "%s records a discovery fact" % name_text)
			var lines: Variant = note.get("lines")
			_check(lines is PackedStringArray and (lines as PackedStringArray).size() >= 2, "%s note has lore text" % name_text)

	# The landmarks belong in the outer regions, not on top of the village square.
	var wrong_place := 0
	for site in SITES:
		var label := town.find_child(String(site["name"]) + "Label", true, false) as Label3D
		if label == null:
			continue
		var p: Vector3 = label.position
		if absf(p.x) < 175.0 and absf(p.z) < 175.0:
			wrong_place += 1
	_check(wrong_place == 0, "landmarks sit in the outer regions")
	_finish()


func _finish() -> void:
	print("BIOME_LANDMARKS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("BIOME_LANDMARKS_SMOKE_OK" if _failures == 0 else "BIOME_LANDMARKS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
