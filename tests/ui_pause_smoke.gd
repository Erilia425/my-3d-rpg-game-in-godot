extends Node
## Verifies the soft-pause used by full-screen menus.
##
##   godot --headless --path . tests/ui_pause_smoke.tscn

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	Game.set_state(Game.State.PLAYING)

	UiPause.reset()
	_check(not UiPause.is_active(), "a fresh soft-pause is inactive")
	_check(not get_tree().paused, "a fresh soft-pause leaves the tree running")

	UiPause.push()
	_check(UiPause.is_active(), "push marks the soft-pause active")
	_check(get_tree().paused, "push freezes the world")

	UiPause.push()
	UiPause.pop()
	_check(UiPause.is_active(), "a nested panel keeps the world frozen")
	_check(get_tree().paused, "popping one nested panel stays paused")

	UiPause.pop()
	_check(not UiPause.is_active(), "the last pop clears the soft-pause")
	_check(not get_tree().paused, "the last pop lets the world run again")

	UiPause.pop()
	_check(not UiPause.is_active(), "an extra pop cannot go negative")

	Game.pause_game()
	_check_panel_over_pause_menu()
	UiPause.pop()
	_check(get_tree().paused, "the real pause menu keeps the tree frozen")
	Game.resume_game()

	UiPause.reset()
	Game.set_state(Game.State.MAIN_MENU)

	if _failures.is_empty():
		print("UI_PAUSE_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("UI_PAUSE_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


## A menu opened while the game is already paused must not be able to unpause
## it when it closes.
func _check_panel_over_pause_menu() -> void:
	UiPause.push()
	_check(get_tree().paused, "a panel over the pause menu stays paused")


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
