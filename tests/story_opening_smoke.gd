extends Node
## Opening-scene and Fern-speech smoke test.
##
##   godot --headless --path . tests/story_opening_smoke.tscn

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	_check_intro_text()
	_check_intro_node()
	_check_fern_speech()

	if _failures.is_empty():
		print("STORY_OPENING_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("STORY_OPENING_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_intro_text() -> void:
	_check(FernDoor.NIGHTS.size() == 3, "Fern comes back on three nights")
	var lines: PackedStringArray = FernDoor.NIGHTS[0]["lines"]
	_check(lines.size() >= 5, "the first night has a real conversation")
	_check(_has(lines, "Dark already"), "the scene begins in the evening")
	_check(_has(lines, "Knock"), "someone knocks at the door")
	_check(_has(lines, "house"), "the inherited house is part of the scene")
	_check(
		String(FernDoor.NIGHTS[0]["bad"]).contains("not welcome"),
		"a bad answer can turn Fern away"
	)
	_check(not Game.pending_intro, "no intro is pending outside a new game")


func _check_intro_node() -> void:
	var packed := load("res://features/world/interiors/rooms/rowans_house.tscn") as PackedScene
	if packed == null:
		_check(false, "Rowan's house loads")
		return
	var house := packed.instantiate() as Node3D
	var intro := house.get_node_or_null("FernDoorIntro")
	_check(intro != null, "the door scene lives in the inherited house")
	house.free()


func _check_fern_speech() -> void:
	var packed := load("res://scenes/town.tscn") as PackedScene
	if packed == null:
		_check(false, "the town scene loads")
		return
	var town := packed.instantiate() as Node3D
	var fern := town.get_node_or_null("Villagers/Fern")
	_check(fern != null, "Fern is still in the town")
	if fern == null:
		return

	var greetings: PackedStringArray = fern.get("greeting_lines")
	_check(_has(greetings, "I walk"), "her street greeting uses short, simple words")
	var offer: PackedStringArray = fern.get("offer_lines")
	_check(_has(offer, "Wind give"), "her quest offer keeps the halting voice")
	var waiting: PackedStringArray = fern.get("waiting_lines")
	_check(_has(waiting, "I keep dry"), "her waiting line keeps the halting voice")
	var high: PackedStringArray = fern.get("trust_high_lines")
	_check(_has(high, "Wind like you"), "her warm manner keeps the halting voice")
	var low: PackedStringArray = fern.get("trust_low_lines")
	_check(_has(low, "I know way out"), "her cold manner keeps the halting voice")
	town.free()


func _has(lines: PackedStringArray, needle: String) -> bool:
	for line in lines:
		if line.contains(needle):
			return true
	return false


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
