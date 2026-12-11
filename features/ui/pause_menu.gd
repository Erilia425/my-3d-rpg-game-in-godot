extends CanvasLayer
## Pause overlay. Visible only while Game.state is PAUSED.
##
## Saving and loading live here because pausing is the safe moment to touch the
## disk: no physics tick is mid-flight and the player has already stopped.

@onready var _root: Control = %PauseRoot
@onready var _status: Label = %StatusLabel
@onready var _slot_option: OptionButton = %SlotOption

var _selected_slot: int = Game.MANUAL_SLOT
var _rebind_screen: Control
var _character_screen: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.visible = false

	Events.game_state_changed.connect(_on_game_state_changed)
	%ResumeButton.pressed.connect(_on_resume_pressed)
	%SaveButton.pressed.connect(_on_save_pressed)
	%LoadButton.pressed.connect(_on_load_pressed)
	%AutosaveButton.pressed.connect(_on_autosave_pressed)
	%MainMenuButton.pressed.connect(_on_main_menu_pressed)
	%QuitButton.pressed.connect(_on_quit_pressed)
	_slot_option.item_selected.connect(_on_slot_selected)

	_fill_slots()
	_refresh_load_state()
	_build_sound_rows()
	_build_input_rows()
	_build_character_button()
	_build_controls_button()
	_build_controller_hint()
	_apply_shared_style()
	_apply_texts()
	UiSounds.attach(_root)


## Applies the shared menu palette to the shipped buttons and panel. The pause
## scene keeps its layout and every `%UniqueName`; only overrides are added.
func _apply_shared_style() -> void:
	var panel := _root.get_node_or_null("Center/Panel") as Control
	if panel != null:
		UiStyle.apply_panel(panel)
	for button in [
		%ResumeButton, %SaveButton, %LoadButton, %AutosaveButton,
		%MainMenuButton, %QuitButton,
	]:
		UiStyle.apply_button(button)
	var title := _root.get_node_or_null("Center/Panel/Margin/VBox/Title") as Label
	if title != null:
		title.add_theme_color_override("font_color", UiStyle.C_TITLE)


func _apply_texts() -> void:
	var title := _root.get_node_or_null("Center/Panel/Margin/VBox/Title") as Label
	if title != null:
		title.text = LocaleText.get_text(&"pause.title")
	var hint := _root.get_node_or_null("Center/Panel/Margin/VBox/Hint") as Label
	if hint != null:
		hint.text = LocaleText.get_text(&"pause.hint")
	var slot_label := _root.get_node_or_null("Center/Panel/Margin/VBox/SlotLabel") as Label
	if slot_label != null:
		slot_label.text = LocaleText.get_text(&"pause.slot")
	%ResumeButton.text = LocaleText.get_text(&"pause.resume")
	%SaveButton.text = LocaleText.get_text(&"pause.save")
	%LoadButton.text = LocaleText.get_text(&"pause.load")
	%AutosaveButton.text = LocaleText.get_text(&"pause.autosave")
	%MainMenuButton.text = LocaleText.get_text(&"pause.main_menu")
	%QuitButton.text = LocaleText.get_text(&"pause.quit")
	var character := _root.get_node_or_null(
		"Center/Panel/Margin/VBox/CharacterButton"
	) as Button
	if character != null:
		character.text = LocaleText.get_text(&"pause.character", "Character Creation")
	var controls := _root.get_node_or_null(
		"Center/Panel/Margin/VBox/ControlsButton"
	) as Button
	if controls != null:
		controls.text = LocaleText.get_text(&"pause.controls")


## Sound lives in the pause menu rather than a separate screen: it is the one
## place a player already pauses, and turning ambience down is the most likely
## reason to open a settings page in a game this quiet.
##
## The rows are built in code and inserted above Resume, so the shipped scene
## layout (and every `%UniqueName` in it) is untouched.
func _build_sound_rows() -> void:
	var vbox := %ResumeButton.get_parent() as VBoxContainer
	if vbox == null:
		return

	var index := %ResumeButton.get_index()
	var heading := UiStyle.section(LocaleText.get_text(&"pause.sound"))
	heading.name = "SoundHeading"
	vbox.add_child(heading)
	vbox.move_child(heading, index)
	index += 1

	for row in [
		{"key": &"audio/music_volume", "label": "Music", "text": &"pause.music"},
		{"key": &"audio/ambience_volume", "label": "Ambience", "text": &"pause.ambience"},
		{"key": &"audio/sfx_volume", "label": "Effects", "text": &"pause.effects"},
	]:
		var holder := HBoxContainer.new()
		holder.name = "%sRow" % String(row["label"])
		holder.add_theme_constant_override("separation", 12)

		var label := Label.new()
		label.text = LocaleText.get_text(row["text"], String(row["label"]))
		label.custom_minimum_size = Vector2(110, 0)
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", UiStyle.C_TEXT)
		holder.add_child(label)

		var slider := HSlider.new()
		slider.name = "%sSlider" % String(row["label"])
		slider.min_value = 0.0
		slider.max_value = 100.0
		slider.step = 1.0
		slider.value = float(Settings.get_setting(row["key"], 0.8)) * 100.0
		slider.custom_minimum_size = Vector2(210, 24)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiStyle.apply_slider(slider)
		holder.add_child(slider)

		var value := Label.new()
		value.text = "%d%%" % int(round(slider.value))
		value.custom_minimum_size = Vector2(52, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.add_theme_font_size_override("font_size", 14)
		value.add_theme_color_override("font_color", UiStyle.C_ACCENT)
		holder.add_child(value)

		var key: StringName = row["key"]
		slider.value_changed.connect(
			func(raw: float) -> void:
				value.text = "%d%%" % int(round(raw))
				Settings.set_setting(key, raw / 100.0)
				Settings.save_settings()
				Settings.apply_all()
		)

		vbox.add_child(holder)
		vbox.move_child(holder, index)
		index += 1

	# Put a rule between the sound rows and the buttons, and a heading above them.
	var rule := UiStyle.rule()
	rule.name = "SoundRule"
	vbox.add_child(rule)
	vbox.move_child(rule, %ResumeButton.get_index())


## Controller feel lives beside Sound and Controls: deadzone and aim assist are
## the two numbers a pad player actually adjusts. Sliders are built in code so
## the shipped pause scene is untouched.
func _build_input_rows() -> void:
	var vbox := %ResumeButton.get_parent() as VBoxContainer
	if vbox == null:
		return

	var index := %ResumeButton.get_index()
	var heading := UiStyle.section(LocaleText.get_text(&"pause.controller"))
	heading.name = "InputHeading"
	vbox.add_child(heading)
	vbox.move_child(heading, index)
	index += 1

	for row in [
		{
			"key": &"input/deadzone", "label": "Stick deadzone",
			"text": &"pause.deadzone", "max": 60.0,
		},
		{
			"key": &"input/aim_assist", "label": "Aim assist",
			"text": &"pause.aim_assist", "max": 100.0,
		},
		{
			"key": &"input/mouse_sensitivity", "label": "Mouse sensitivity",
			"text": &"pause.mouse_sensitivity", "max": 250.0,
		},
	]:
		var holder := HBoxContainer.new()
		holder.name = "%sRow" % String(row["label"]).replace(" ", "")
		holder.add_theme_constant_override("separation", 12)

		var label := Label.new()
		label.text = LocaleText.get_text(row["text"], String(row["label"]))
		label.custom_minimum_size = Vector2(110, 0)
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", UiStyle.C_TEXT)
		holder.add_child(label)

		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = float(row["max"])
		slider.step = 1.0
		slider.value = float(Settings.get_setting(row["key"], 0.0)) * 100.0
		slider.custom_minimum_size = Vector2(210, 24)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiStyle.apply_slider(slider)
		holder.add_child(slider)

		var value := Label.new()
		value.text = "%d%%" % int(round(slider.value))
		value.custom_minimum_size = Vector2(52, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.add_theme_font_size_override("font_size", 14)
		value.add_theme_color_override("font_color", UiStyle.C_ACCENT)
		holder.add_child(value)

		var key: StringName = row["key"]
		slider.value_changed.connect(
			func(raw: float) -> void:
				value.text = "%d%%" % int(round(raw))
				Settings.set_setting(key, raw / 100.0)
				Settings.save_settings()
				for node in get_tree().get_nodes_in_group(&"player"):
					if node.has_method(&"apply_mouse_sensitivity"):
						node.call(&"apply_mouse_sensitivity", raw / 100.0)
		)

		vbox.add_child(holder)
		vbox.move_child(holder, index)
		index += 1

	var rule := UiStyle.rule()
	rule.name = "InputRule"
	vbox.add_child(rule)
	vbox.move_child(rule, %ResumeButton.get_index())


## A Controls button above Resume opens the full-screen rebinding editor. The
## button and the editor are built in code, so the shipped pause scene keeps its
## layout and every `%UniqueName`.
## Character customization is no longer limited to New Story. Changes apply to
## the current player immediately and persist to autosave, never a manual slot.
func _build_character_button() -> void:
	var vbox := %ResumeButton.get_parent() as VBoxContainer
	if vbox == null:
		return
	var index := %ResumeButton.get_index()
	var button := Button.new()
	button.name = "CharacterButton"
	button.text = LocaleText.get_text(&"pause.character", "Character Creation")
	UiStyle.apply_button(button)
	vbox.add_child(button)
	vbox.move_child(button, index)

	var script := load("res://features/ui/character_creation.gd") as Script
	if script == null:
		return
	var screen := script.new() as Control
	if screen == null:
		return
	screen.name = "CharacterCreation"
	screen.visible = false
	add_child(screen)
	_character_screen = screen
	screen.call("setup", null, false, true)
	button.pressed.connect(func() -> void: screen.call("open"))


func _build_controls_button() -> void:
	var vbox := %ResumeButton.get_parent() as VBoxContainer
	if vbox == null:
		return

	var index := %ResumeButton.get_index()
	var button := Button.new()
	button.name = "ControlsButton"
	button.text = LocaleText.get_text(&"pause.controls")
	UiStyle.apply_button(button)
	button.pressed.connect(_open_controls)
	vbox.add_child(button)
	vbox.move_child(button, index)

	var script := load("res://features/ui/rebind_screen.gd") as Script
	if script == null:
		return
	var screen := script.new() as Control
	if screen == null:
		return
	screen.name = "RebindScreen"
	screen.visible = false
	add_child(screen)
	_rebind_screen = screen


## Controller glyphs for the menu itself: A activates the focused row and B or
## Start resumes. Hidden when no pad is connected.
func _build_controller_hint() -> void:
	var vbox := %ResumeButton.get_parent() as VBoxContainer
	if vbox == null:
		return
	var hint := ControllerHint.new()
	hint.name = "ControllerHint"
	hint.set_hints([
		[&"ui_accept", LocaleText.get_text(&"pause.select")],
		[&"ui_cancel", LocaleText.get_text(&"pause.resume")],
		[&"pause", LocaleText.get_text(&"pause.resume")],
	])
	hint.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(hint)


func _open_controls() -> void:
	if _rebind_screen != null:
		_rebind_screen.call("open")


func _on_game_state_changed(_previous_state: int, current_state: int) -> void:
	_root.visible = current_state == Game.State.PAUSED
	if not _root.visible:
		if _rebind_screen != null:
			_rebind_screen.visible = false
		if _character_screen != null:
			_character_screen.visible = false
		return

	_status.text = ""
	_fill_slots()
	_refresh_load_state()
	%ResumeButton.grab_focus()


## One row per manual slot, with the real save timestamp so two slots are easy
## to tell apart. Slot 1 stays out of the list because it belongs to autosave.
func _fill_slots() -> void:
	_slot_option.clear()
	var index := 0
	for slot in Game.MANUAL_SLOTS:
		_slot_option.add_item(_slot_label(slot), slot)
		if slot == _selected_slot:
			_slot_option.select(index)
		index += 1


func _slot_label(slot: int) -> String:
	var label := "Slot %d" % slot
	if slot == Game.MANUAL_SLOT:
		label += " — quick"
	var stamp := SaveManager.get_saved_at(slot)
	if stamp.is_empty():
		return "%s (empty)" % label
	return "%s — %s" % [label, stamp.substr(0, 16).replace("T", " ")]


func _on_slot_selected(index: int) -> void:
	_selected_slot = _slot_option.get_item_id(index)
	_refresh_load_state()


## A slot that was never saved has nothing to load.
func _refresh_load_state() -> void:
	%LoadButton.disabled = not SaveManager.has_slot(_selected_slot)
	%AutosaveButton.disabled = not SaveManager.has_slot(Game.AUTOSAVE_SLOT)


func _on_resume_pressed() -> void:
	Game.resume_game()


func _on_save_pressed() -> void:
	if Game.save_game(_selected_slot):
		_status.text = "Saved to slot %d." % _selected_slot
	else:
		_status.text = "Save failed: %s" % SaveManager.get_last_error()
	_fill_slots()
	_refresh_load_state()


func _on_load_pressed() -> void:
	_load_slot(_selected_slot)


func _on_autosave_pressed() -> void:
	_load_slot(Game.AUTOSAVE_SLOT)


func _load_slot(slot: int) -> void:
	if not SaveManager.has_slot(slot):
		_status.text = "No save in slot %d." % slot
		return

	_status.text = "Loading..."
	# Fire and forget on purpose: the coroutine belongs to the `Game` autoload,
	# so it finishes safely even though this menu is replaced by the loaded
	# scene halfway through.
	Game.load_game(slot)


func _on_main_menu_pressed() -> void:
	Game.quit_to_menu()


func _on_quit_pressed() -> void:
	get_tree().quit()
