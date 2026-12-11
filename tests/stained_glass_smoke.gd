extends Node
## Eight chapel windows, one per verified Mycelgrove pantheon figure.

var _checks := 0
var _failures := 0

const FIGURES: Array[Dictionary] = [
	{"id": "CandleEyed", "name": "THE CANDLE-EYED GOD"},
	{"id": "SpiderMother", "name": "THE SPIDER MOTHER"},
	{"id": "TheGuest", "name": "THE GUEST"},
	{"id": "TheSister", "name": "THE WHISPERED SISTER"},
	{"id": "Thatch", "name": "THE HIVE SPIRIT"},
	{"id": "Seamstress", "name": "THE LOOM GUARDIAN"},
	{"id": "WhisperRabbit", "name": "THE WHISPER RABBIT"},
	{"id": "SilasGraye", "name": "THE DEBT COLLECTOR"},
]


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	var packed := load("res://features/world/interiors/rooms/chapel.tscn") as PackedScene
	_check(packed != null, "chapel interior loads")
	if packed == null:
		_finish()
		return
	var chapel := packed.instantiate()
	add_child(chapel)
	for i in 3:
		await get_tree().process_frame

	var colours: Dictionary = {}
	for figure in FIGURES:
		var id_text := String(figure["id"])
		var glass := chapel.find_child("StainedGlass" + id_text, true, false) as MeshInstance3D
		_check(glass != null, "%s window exists" % id_text)
		if glass != null:
			var mat := glass.material_override as StandardMaterial3D
			_check(mat != null and mat.albedo_color.a > 0.0, "%s has coloured glass" % id_text)
			if mat != null:
				colours[mat.albedo_color.to_html()] = true
		var label := chapel.find_child("StainedName" + id_text, true, false) as Label3D
		_check(label != null, "%s name plate exists" % id_text)
		if label != null:
			_check(String(label.text) == String(figure["name"]), "%s names the canon figure" % id_text)
	_check(colours.size() == FIGURES.size(), "each window has its own colour")

	var note := chapel.find_child("StainedGlassNote", true, false) as CaveNote
	_check(note != null, "the lectern leaflet exists")
	if note != null:
		_check(StringName(note.get("sets_fact")) == &"lore.chapel.windows", "reading it records the lore fact")
		var lines: Variant = note.get("lines")
		_check(lines is PackedStringArray and (lines as PackedStringArray).size() >= FIGURES.size() + 1, "the leaflet explains all eight figures")
	_finish()


func _finish() -> void:
	print("STAINED_GLASS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("STAINED_GLASS_SMOKE_OK" if _failures == 0 else "STAINED_GLASS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
