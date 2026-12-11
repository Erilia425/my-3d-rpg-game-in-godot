extends Node
## Extended, reusable character customization. Original name/look/build remain
## intact; hair, eyes, colors, persistence and anytime access are checked.

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	CharacterProfile.reset()

	_check(CharacterProfile.get_hair_style_list().size() >= 10, "ten or more hair styles are offered")
	var style_ids := []
	for entry in CharacterProfile.get_hair_style_list():
		style_ids.append(entry[&"id"])
	for wanted in [&"short", &"long", &"wavy", &"braids", &"bun", &"topknot", &"curly", &"crop", &"half_shave", &"mohawk", &"afro", &"bald"]:
		_check(wanted in style_ids, String(wanted) + " hair style exists")

	var hair_color := Color(0.83, 0.42, 0.12)
	var eye_color := Color(0.18, 0.55, 0.72)
	CharacterProfile.set_profile("Rowan", &"rowan", &"natural", &"braids", hair_color, eye_color)
	_check(CharacterProfile.get_hair_style() == &"braids", "hair style is kept")
	_check(CharacterProfile.get_hair_color() == hair_color, "hair color is kept")
	_check(CharacterProfile.get_eye_color() == eye_color, "eye color is kept")
	_check(CharacterProfile.get_look() == &"rowan", "original look remains")
	_check(CharacterProfile.get_build() == &"natural", "original build remains")

	var saved := CharacterProfile.save_data()
	var json := JSON.stringify(saved)
	var restored := JSON.parse_string(json) as Dictionary
	CharacterProfile.reset()
	CharacterProfile.load_data(restored)
	_check(CharacterProfile.get_hair_style() == &"braids", "hair style survives JSON")
	_check(CharacterProfile.get_hair_color().is_equal_approx(hair_color), "hair color survives JSON")
	_check(CharacterProfile.get_eye_color().is_equal_approx(eye_color), "eye color survives JSON")

	CharacterProfile.reset()
	CharacterProfile.load_data({"name": "Rowan", "look": "rowan", "build": "natural"})
	_check(CharacterProfile.get_hair_style() == CharacterProfile.DEFAULT_HAIR_STYLE, "old saves receive default hair")
	_check(CharacterProfile.get_hair_color() == CharacterProfile.DEFAULT_HAIR_COLOR, "old saves receive default hair color")
	_check(CharacterProfile.get_eye_color() == CharacterProfile.DEFAULT_EYE_COLOR, "old saves receive default eye color")

	CharacterProfile.set_profile("Rowan", &"rowan", &"natural", &"not-a-style", hair_color, eye_color)
	_check(CharacterProfile.get_hair_style() == CharacterProfile.DEFAULT_HAIR_STYLE, "unknown hair style falls back")
	_check(CharacterProfile.clean_color(Color(-1.0, 2.0, 0.5)) == Color(0.0, 1.0, 0.5), "colors are clamped")

	var player_scene := load("res://features/player/player.tscn") as PackedScene
	var player := player_scene.instantiate() as Node3D
	add_child(player)
	await get_tree().process_frame
	CharacterProfile.set_profile("Rowan", &"rowan", &"natural", &"braids", hair_color, eye_color)
	player.call("apply_character_profile")
	var model := player.get_node("Visual/Model") as Node3D
	_check(model.find_child("CustomHair", true, false) != null, "hair root is built")
	_check(model.find_child("CustomCap", true, false) != null, "hair style geometry is built")
	var eye_l := model.find_child("CustomEyeL", true, false) as MeshInstance3D
	var eye_r := model.find_child("CustomEyeR", true, false) as MeshInstance3D
	_check(eye_l != null and eye_r != null, "two custom eyes are built")
	if eye_l != null:
		var eye_material := eye_l.material_override as StandardMaterial3D
		_check(eye_material != null and eye_material.albedo_color == eye_color, "left eye color applies")
	if eye_r != null:
		var eye_material := eye_r.material_override as StandardMaterial3D
		_check(eye_material != null and eye_material.albedo_color == eye_color, "right eye color applies")
	var cap := model.find_child("CustomCap", true, false) as MeshInstance3D
	if cap != null:
		var hair_material := cap.material_override as StandardMaterial3D
		_check(hair_material != null and hair_material.albedo_color == hair_color, "hair color applies")

	CharacterProfile.set_profile("Rowan", &"rowan", &"natural", &"bald", hair_color, eye_color)
	player.call("apply_character_profile")
	_check(model.find_child("CustomCap", true, false) == null, "switching to bald removes hair")
	_check(model.find_child("CustomEyeL", true, false) != null, "switching hair keeps eyes")
	player.free()

	var pause_scene := load("res://features/ui/pause_menu.tscn") as PackedScene
	var pause := pause_scene.instantiate()
	add_child(pause)
	await get_tree().process_frame
	_check(pause.find_child("CharacterButton", true, false) != null, "pause menu offers Character Creation anytime")
	var creation := pause.find_child("CharacterCreation", true, false)
	_check(creation != null, "reusable character screen is attached")
	if creation != null:
		_check(creation.get("_edit_only"), "pause screen saves instead of starting a new game")
		creation.call("open")
		_check(creation.visible, "pause screen opens")
		_check(creation.find_child("HairStyleOption", true, false) != null, "anytime screen exposes hair styles")
		_check(creation.find_child("HairColorPicker", true, false) != null, "anytime screen exposes hair color")
		_check(creation.find_child("EyeColorPicker", true, false) != null, "anytime screen exposes eye color")
		creation.call("close")
	pause.free()

	print("CHARACTER_CREATION_EXTENDED_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("CHARACTER_CREATION_EXTENDED_SMOKE_OK" if _failures == 0 else "CHARACTER_CREATION_EXTENDED_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
