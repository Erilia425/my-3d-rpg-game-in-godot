class_name DeathScreen
extends Control
## The end of a run: the world stops, the player is told, and the only ways on
## are the newest save or the main menu. No new autoload, no new input action.
##
## `Hud` owns one of these in every gameplay scene. `PlayerCombat` no longer
## teleports the player back after death; it blocks input and lets this screen
## decide what happens next.

const TITLE := "You died"
const BODY := "The Hollow keeps what it takes. Reload the last save, or start again."

var _title: Label
var _body: Label
var _load_button: Button
var _menu_button: Button
var _showing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()


func _build() -> void:
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color(0.03, 0.02, 0.03, 0.86)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(460.0, 0.0)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	_title = Label.new()
	_title.name = "Title"
	_title.text = TITLE
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 40)
	_title.add_theme_color_override("font_color", Color(0.86, 0.72, 0.6))
	vbox.add_child(_title)

	_body = Label.new()
	_body.name = "Body"
	_body.text = BODY
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_theme_color_override("font_color", Color(0.78, 0.76, 0.74))
	vbox.add_child(_body)

	_load_button = Button.new()
	_load_button.name = "LoadButton"
	_load_button.text = "Load last save"
	_load_button.custom_minimum_size = Vector2(300, 46)
	_load_button.pressed.connect(_on_load_pressed)
	vbox.add_child(_load_button)

	_menu_button = Button.new()
	_menu_button.name = "MenuButton"
	_menu_button.text = "Return to main menu"
	_menu_button.custom_minimum_size = Vector2(300, 46)
	_menu_button.pressed.connect(_on_menu_pressed)
	vbox.add_child(_menu_button)


func show_death() -> void:
	if _showing:
		return
	_showing = true
	visible = true
	_load_button.disabled = not Game.has_any_save()
	_load_button.text = "Load last save" if Game.has_any_save() else "No save to load"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UiPause.push(self)


func hide_death() -> void:
	if not _showing:
		return
	_showing = false
	visible = false
	UiPause.pop()


func is_showing() -> bool:
	return _showing


func _on_load_pressed() -> void:
	# Unpause before the load so the load coroutine runs on a live tree.
	hide_death()
	get_tree().paused = false
	if not Game.quick_load():
		show_death()


func _on_menu_pressed() -> void:
	hide_death()
	get_tree().paused = false
	Game.quit_to_menu()


func _input(event: InputEvent) -> void:
	# Escape is the same as choosing the menu rather than a silent soft-lock.
	if _showing and event.is_action_pressed("ui_cancel"):
		_on_menu_pressed()
		get_viewport().set_input_as_handled()
