extends Node
## A click inside gameplay restores released mouse capture without triggering
## any other verb. Menu release/acquisition remains owned by Game and UiPause.
## OS capture itself needs a real display; headless tests check the pure rule.

var _checks := 0
var _failures := 0

func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)
	else:
		print("PASS: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	Game.state = Game.State.PLAYING
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var player := PlayerController.new()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true

	_check(player._should_restore_mouse_capture(click), "left click restores captured mouse in gameplay")

	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	_check(not player._should_restore_mouse_capture(right_click), "right click does not hijack other verbs")

	var release_click := InputEventMouseButton.new()
	release_click.button_index = MOUSE_BUTTON_LEFT
	release_click.pressed = false
	_check(not player._should_restore_mouse_capture(release_click), "mouse release does not recapture")

	# Closing the last soft-paused panel must return the cursor to the crosshair.
	# Headless Godot has no OS cursor to capture, so only check this in a window.
	if DisplayServer.get_name() != "headless":
		UiPause.reset()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		player.set_ui_blocked(false)
		_check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "closing UI recaptures the mouse")

		UiPause.reset()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		UiPause.push(null)
		UiPause.pop()
		_check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "the last soft pause recaptures the mouse")

	player.queue_free()
	print("MOUSE_CAPTURE_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("MOUSE_CAPTURE_SMOKE_OK" if _failures == 0 else "MOUSE_CAPTURE_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
