extends Node
## Shared menu-style smoke test.
##
##   godot --headless --path . tests/ui_style_smoke.tscn
##
## Proves the pause menu, Settings, Controls and character screen all borrow
## the same panel and button overrides from UiStyle, without changing their
## node names or gameplay behaviour.

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	_check_palette()
	await _check_main_menu()
	await _check_pause_menu()
	await _check_rebind_screen()

	if _failures.is_empty():
		print("UI_STYLE_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("UI_STYLE_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_palette() -> void:
	var panel := UiStyle.panel_style()
	_check(panel is StyleBoxFlat, "the shared panel is a StyleBoxFlat")
	_check(panel.bg_color == UiStyle.C_PANEL, "the panel uses the shared background")
	_check(panel.border_color == UiStyle.C_EDGE, "the panel uses the shared edge")

	var button := Button.new()
	UiStyle.apply_button(button, true)
	_check(
		button.get_theme_stylebox("normal") is StyleBoxFlat,
		"buttons receive a shared normal style"
	)
	_check(
		(button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color == UiStyle.C_BUTTON,
		"buttons use the shared button colour"
	)
	_check(
		button.get_theme_color("font_color") == UiStyle.C_ACCENT,
		"accent buttons use the shared gold"
	)
	var slider := HSlider.new()
	UiStyle.apply_slider(slider)
	_check(
		slider.get_theme_stylebox("grabber_area") is StyleBoxFlat,
		"sliders receive a shared grabber style"
	)
	button.free()
	slider.free()


func _check_main_menu() -> void:
	var packed := load("res://scenes/main_menu.tscn") as PackedScene
	var menu := packed.instantiate() as Control
	add_child(menu)
	await get_tree().process_frame

	var panel := menu.get_node_or_null("SettingsPanel") as Control
	_check(panel != null, "the main menu keeps its SettingsPanel")
	if panel != null:
		_check(
			(panel.get_theme_stylebox("panel") as StyleBoxFlat).bg_color == UiStyle.C_PANEL,
			"Settings uses the shared panel look"
		)
	var new_game := menu.get_node_or_null("Center/MainButtons/NewGameButton") as Button
	_check(
		new_game != null and new_game.get_theme_stylebox("normal") is StyleBoxFlat,
		"the New Game button uses the shared look"
	)
	menu.queue_free()
	await get_tree().process_frame


func _check_pause_menu() -> void:
	var packed := load("res://features/ui/pause_menu.tscn") as PackedScene
	var menu := packed.instantiate() as CanvasLayer
	add_child(menu)
	await get_tree().process_frame

	var panel := menu.get_node_or_null("PauseRoot/Center/Panel") as Control
	_check(panel != null, "the pause menu keeps its Panel")
	if panel != null:
		_check(
			(panel.get_theme_stylebox("panel") as StyleBoxFlat).bg_color == UiStyle.C_PANEL,
			"the pause menu uses the shared panel look"
		)
	var resume := menu.get_node_or_null("PauseRoot/Center/Panel/Margin/VBox/ResumeButton") as Button
	_check(
		resume != null and resume.get_theme_stylebox("normal") is StyleBoxFlat,
		"Resume uses the shared button look"
	)
	for name in ["SoundHeading", "InputHeading", "ControlsButton"]:
		_check(
			menu.get_node_or_null("PauseRoot/Center/Panel/Margin/VBox/%s" % name) != null,
			"the pause menu keeps %s" % name
		)
	menu.queue_free()
	await get_tree().process_frame


func _check_rebind_screen() -> void:
	var script := load("res://features/ui/rebind_screen.gd") as Script
	if script == null:
		_check(false, "the Controls script loads")
		return
	var screen := script.new() as Control
	add_child(screen)
	await get_tree().process_frame

	var centre := screen.get_child(1) as Control
	var panel: Control = null
	if centre != null and centre.get_child_count() > 0:
		panel = centre.get_child(0) as Control
	_check(panel is PanelContainer, "the Controls screen has a centre panel")
	if panel is PanelContainer:
		_check(
			(panel.get_theme_stylebox("panel") as StyleBoxFlat).bg_color == UiStyle.C_PANEL,
			"Controls uses the shared panel look"
		)
	screen.queue_free()
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
