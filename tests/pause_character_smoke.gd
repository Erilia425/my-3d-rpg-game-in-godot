extends Node
## Esc (the `pause` action) resumes the game; the Character Creation panel must
## not stay on screen over live gameplay.

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	var packed := load("res://features/ui/pause_menu.tscn") as PackedScene
	_check(packed != null, "pause menu loads")
	if packed == null:
		_finish()
		return
	var pause := packed.instantiate() as CanvasLayer
	add_child(pause)
	await get_tree().process_frame

	Game.set_state(Game.State.PAUSED)
	await get_tree().process_frame
	_check(get_tree().paused, "pause menu pauses the tree")

	var creation := pause.find_child("CharacterCreation", true, false) as Control
	_check(creation != null, "character creation is attached")
	if creation == null:
		_finish()
		return
	creation.call("open")
	await get_tree().process_frame
	_check(creation.visible, "character creation opens")

	# This is what pressing Esc does while the creation panel is open.
	Game.resume_game()
	await get_tree().process_frame
	_check(not creation.visible, "character creation hides when the game resumes")
	_check(Game.state == Game.State.PLAYING, "game is playing after resume")
	_check(not get_tree().paused, "tree is unpaused after resume")

	Game.set_state(Game.State.MAIN_MENU)
	_finish()


func _finish() -> void:
	print("PAUSE_CHARACTER_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("PAUSE_CHARACTER_SMOKE_OK" if _failures == 0 else "PAUSE_CHARACTER_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
