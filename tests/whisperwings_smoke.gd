extends Node
## The seven named Whisperwing family spirits appear at the forest edge.

var _checks := 0
var _failures := 0

const NAMES: Array[String] = [
	"Amberglint", "Moonveil", "Violetthread", "Silverwhisper",
	"Honeytrace", "Shadowthread", "Glimmerpin",
]


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	_check(Whisperwings.count() == 7, "seven family members are named in lore")
	for i in Whisperwings.count():
		var member := Whisperwings.get_member(i)
		_check(String(member["name"]) == NAMES[i], "member %d is canonical" % i)
		_check(String(member["role"]).length() > 0, "%s has a role" % NAMES[i])
		_check(String(member["note"]).length() > 0, "%s has lore" % NAMES[i])

	var glade := WhisperwingGlade.new()
	add_child(glade)
	await get_tree().process_frame
	var motes := glade.get_motes()
	_check(motes.size() == 7, "the glade shows all seven")
	var colours: Dictionary = {}
	for mote in motes:
		var glow := (mote as Node3D).find_child("Glow", true, false) as MeshInstance3D
		_check(glow != null, "%s has a glow" % mote.name)
		if glow != null:
			var mat := glow.material_override as StandardMaterial3D
			_check(mat != null, "%s has a colour" % mote.name)
			if mat != null:
				colours[mat.albedo_color.to_html()] = true
	_check(colours.size() == 7, "each Whisperwing has its own colour")
	var before: Vector3 = (motes[0] as Node3D).position
	glade.advance(3.0)
	_check(not (motes[0] as Node3D).position.is_equal_approx(before), "the spirits drift")

	var town := (load("res://scenes/town.tscn") as PackedScene).instantiate()
	add_child(town)
	for i in 4:
		await get_tree().process_frame
	var realm := town.find_child("Realm", true, false)
	_check(realm.find_child("WhisperwingGlade", true, false) != null, "the town has a whispering glade")
	var note := realm.find_child("WhisperwingFamilyNote", true, false) as CaveNote
	_check(note != null, "the family is explained in a readable note")
	if note != null:
		_check(StringName(note.get("sets_fact")) == &"lore.whisperwings", "reading it records the lore fact")
	_finish()


func _finish() -> void:
	print("WHISPERWINGS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("WHISPERWINGS_SMOKE_OK" if _failures == 0 else "WHISPERWINGS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
