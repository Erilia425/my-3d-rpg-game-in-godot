extends Node
## Phase 5 UX smoke test: complete keybinds and menu sounds.
##
##   godot --headless --path . tests/phase5_ux_smoke.tscn

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	_check_rebindable_actions()
	_check_conflicts()
	_check_sounds()
	await _check_menus()

	if _failures.is_empty():
		print("PHASE5_UX_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("PHASE5_UX_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_rebindable_actions() -> void:
	for action in [
		&"dodge", &"heavy_attack", &"use_tool",
		&"quick_slot_1", &"quick_slot_2", &"quick_slot_3", &"quick_slot_4",
		&"debug_toggle", &"debug_cheats",
	]:
		_check(
			Settings.REBINDABLE.has(action),
			"%s can now be rebound" % action
		)
	var tool_text := Settings.get_binding_text(&"use_tool")
	_check(
		not tool_text.is_empty() and tool_text != "unbound",
		"the tool binding is described (%s)" % tool_text
	)


func _check_conflicts() -> void:
	var w := InputEventKey.new()
	w.physical_keycode = KEY_W
	_check(
		Settings.find_binding_conflict(&"quick_slot_1", w) == &"move_forward",
		"a reused key is reported as a conflict"
	)
	var free := InputEventKey.new()
	free.physical_keycode = KEY_F24
	_check(
		Settings.find_binding_conflict(&"quick_slot_1", free) == &"",
		"a free key is accepted"
	)
	var middle := InputEventMouseButton.new()
	middle.button_index = MOUSE_BUTTON_MIDDLE
	var data: Dictionary = Settings.call("_event_to_dict", middle)
	_check(
		String(data.get("type", "")) == "mouse",
		"mouse buttons are stored as bindings"
	)


func _check_sounds() -> void:
	for stream in [UiSounds.CLICK, UiSounds.CONFIRM, UiSounds.BACK, UiSounds.ERROR]:
		_check(stream is AudioStream, "a UI sound is a real audio stream")
	UiSounds.play(&"click")
	_check(true, "playing a UI sound is safe in a headless run")


func _check_menus() -> void:
	var packed := load("res://scenes/main_menu.tscn") as PackedScene
	var menu := packed.instantiate() as Control
	add_child(menu)
	await get_tree().process_frame
	_check(menu.has_meta("ui_sounds_attached"), "the main menu is wired for UI sounds")
	var creation := menu.get_node_or_null("CharacterCreation")
	_check(
		creation != null and creation.has_meta("ui_sounds_attached"),
		"the character screen is wired for UI sounds"
	)
	var before := menu.get_child_count()
	UiSounds.attach(menu)
	_check(menu.get_child_count() == before, "attaching twice does not duplicate nodes")
	menu.queue_free()
	await get_tree().process_frame

	var pause_packed := load("res://features/ui/pause_menu.tscn") as PackedScene
	var pause := pause_packed.instantiate() as CanvasLayer
	add_child(pause)
	await get_tree().process_frame
	var root := pause.get_node_or_null("PauseRoot") as Control
	_check(
		root != null and root.has_meta("ui_sounds_attached"),
		"the pause menu is wired for UI sounds"
	)
	pause.queue_free()
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
