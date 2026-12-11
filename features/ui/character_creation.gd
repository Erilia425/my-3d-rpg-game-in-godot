extends Control
## The New Game character screen: a name, a look and a build.
##
## Lore stays intact — the default is Rowan and this never changes his history,
## relationships or any dialogue text. It only sets the name shown on the HUD
## and the colours/scale of his body. Built in code and attached by the main
## menu, so `scenes/main_menu.tscn` keeps its existing nodes and unique names.

var _main_buttons: Control
var _name_edit: LineEdit
var _selected_look: StringName = CharacterProfile.DEFAULT_LOOK
var _selected_build: StringName = CharacterProfile.DEFAULT_BUILD
var _selected_hair_style: StringName = CharacterProfile.DEFAULT_HAIR_STYLE
var _look_buttons: Dictionary = {}
var _build_buttons: Dictionary = {}
var _hair_style_option: OptionButton
var _hair_color_picker: ColorPickerButton
var _eye_color_picker: ColorPickerButton
var _edit_only := false
var _restore_main_buttons := true


func setup(main_buttons: Control, restore_main_buttons: bool = true, edit_only: bool = false) -> void:
	_main_buttons = main_buttons
	_restore_main_buttons = restore_main_buttons
	_edit_only = edit_only
	_build()
	UiSounds.attach(self)
	visible = false


func open() -> void:
	_selected_look = CharacterProfile.get_look()
	_selected_build = CharacterProfile.get_build()
	_selected_hair_style = CharacterProfile.get_hair_style()
	_name_edit.text = CharacterProfile.get_display_name()
	_hair_color_picker.color = CharacterProfile.get_hair_color()
	_eye_color_picker.color = CharacterProfile.get_eye_color()
	_refresh_selection()
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_name_edit.grab_focus()


func close() -> void:
	visible = false
	if _restore_main_buttons and is_instance_valid(_main_buttons):
		_main_buttons.visible = true


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.03, 0.045, 0.92)
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	UiStyle.apply_panel(panel)
	center.add_child(panel)

	var page := VBoxContainer.new()
	page.custom_minimum_size = Vector2(620.0, 0.0)
	page.add_theme_constant_override("separation", 14)
	panel.add_child(page)

	page.add_child(UiStyle.heading(LocaleText.get_text(&"create.title"), 30))

	var note := UiStyle.note(LocaleText.get_text(&"create.intro"))
	note.custom_minimum_size = Vector2(0.0, 62.0)
	page.add_child(note)

	page.add_child(UiStyle.rule())

	# --- name -------------------------------------------------------------
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	page.add_child(name_row)
	var name_label := Label.new()
	name_label.text = LocaleText.get_text(&"create.name")
	name_label.custom_minimum_size = Vector2(92.0, 0.0)
	name_row.add_child(name_label)
	_name_edit = LineEdit.new()
	_name_edit.max_length = 20
	_name_edit.text = CharacterProfile.DEFAULT_NAME
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_name_edit)

	# --- look -------------------------------------------------------------
	page.add_child(_field_label(LocaleText.get_text(&"create.look")))
	var looks := HBoxContainer.new()
	looks.add_theme_constant_override("separation", 8)
	page.add_child(looks)
	for entry in CharacterProfile.get_look_list():
		var id := StringName(entry[&"id"])
		var button := Button.new()
		button.text = LocaleText.get_text(StringName("look.%s" % String(id)))
		button.custom_minimum_size = Vector2(0.0, 38.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_color_override("font_color", Color.WHITE)
		var tint: Color = entry[&"tint"]
		button.add_theme_stylebox_override(
			"normal", _swatch_style(tint * 0.5, UiStyle.C_EDGE)
		)
		button.add_theme_stylebox_override(
			"hover", _swatch_style(tint * 0.68, UiStyle.C_ACCENT)
		)
		button.add_theme_stylebox_override(
			"pressed", _swatch_style(tint * 0.78, UiStyle.C_ACCENT)
		)
		button.pressed.connect(_on_look_pressed.bind(id))
		looks.add_child(button)
		_look_buttons[id] = button

	# --- hair + eyes ------------------------------------------------------
	page.add_child(_field_label(LocaleText.get_text(&"create.hair_style", "Hair style")))
	_hair_style_option = OptionButton.new()
	_hair_style_option.name = "HairStyleOption"
	_hair_style_option.custom_minimum_size = Vector2(0.0, 40.0)
	_hair_style_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hair_style_option.item_selected.connect(_on_hair_style_pressed)
	for entry in CharacterProfile.get_hair_style_list():
		var id := StringName(entry[&"id"])
		_hair_style_option.add_item(String(entry[&"name"]))
		_hair_style_option.set_item_metadata(_hair_style_option.item_count - 1, id)
	page.add_child(_hair_style_option)

	var hair_color_row := HBoxContainer.new()
	hair_color_row.add_theme_constant_override("separation", 12)
	hair_color_row.add_child(_field_label(LocaleText.get_text(&"create.hair_color", "Hair color")))
	_hair_color_picker = ColorPickerButton.new()
	_hair_color_picker.name = "HairColorPicker"
	_hair_color_picker.color = CharacterProfile.get_hair_color()
	_hair_color_picker.edit_alpha = false
	_hair_color_picker.custom_minimum_size = Vector2(52.0, 38.0)
	_hair_color_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hair_color_row.add_child(_hair_color_picker)
	page.add_child(hair_color_row)

	var eye_color_row := HBoxContainer.new()
	eye_color_row.add_theme_constant_override("separation", 12)
	eye_color_row.add_child(_field_label(LocaleText.get_text(&"create.eye_color", "Eye color")))
	_eye_color_picker = ColorPickerButton.new()
	_eye_color_picker.name = "EyeColorPicker"
	_eye_color_picker.color = CharacterProfile.get_eye_color()
	_eye_color_picker.edit_alpha = false
	_eye_color_picker.custom_minimum_size = Vector2(52.0, 38.0)
	_eye_color_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eye_color_row.add_child(_eye_color_picker)
	page.add_child(eye_color_row)

	# --- build ------------------------------------------------------------
	page.add_child(_field_label(LocaleText.get_text(&"create.build")))
	var builds := HBoxContainer.new()
	builds.add_theme_constant_override("separation", 8)
	page.add_child(builds)
	for entry in CharacterProfile.get_build_list():
		var id := StringName(entry[&"id"])
		var button := Button.new()
		button.text = LocaleText.get_text(StringName("build.%s" % String(id)))
		button.custom_minimum_size = Vector2(0.0, 38.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_build_pressed.bind(id))
		builds.add_child(button)
		_build_buttons[id] = button

	page.add_child(UiStyle.rule())

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	actions.alignment = BoxContainer.ALIGNMENT_END
	page.add_child(actions)
	var back := Button.new()
	back.text = LocaleText.get_text(&"create.back")
	back.custom_minimum_size = Vector2(110.0, 42.0)
	UiStyle.apply_button(back)
	back.pressed.connect(close)
	actions.add_child(back)
	var begin := Button.new()
	begin.text = LocaleText.get_text(&"create.save", "Save") if _edit_only else LocaleText.get_text(&"create.begin")
	begin.custom_minimum_size = Vector2(150.0, 42.0)
	UiStyle.apply_button(begin, true)
	begin.pressed.connect(_on_begin)
	actions.add_child(begin)


func _field_label(text: String) -> Label:
	return UiStyle.section(text)


func _swatch_style(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	return style


func _on_look_pressed(id: StringName) -> void:
	_selected_look = id
	_refresh_selection()


func _on_hair_style_pressed(index: int) -> void:
	if index < 0 or index >= _hair_style_option.item_count:
		return
	_selected_hair_style = StringName(_hair_style_option.get_item_metadata(index))
	_refresh_selection()


func _on_build_pressed(id: StringName) -> void:
	_selected_build = id
	_refresh_selection()


## Pressed state is the selection indicator; the swatches keep their own colours.
func _refresh_selection() -> void:
	for id in _look_buttons:
		var button: Button = _look_buttons[id]
		button.toggle_mode = true
		button.button_pressed = id == _selected_look
	for id in _build_buttons:
		var button: Button = _build_buttons[id]
		button.toggle_mode = true
		button.button_pressed = id == _selected_build
	if _hair_style_option != null:
		for i in _hair_style_option.item_count:
			if StringName(_hair_style_option.get_item_metadata(i)) == _selected_hair_style:
				_hair_style_option.select(i)
				break


func _on_begin() -> void:
	var hair_style := _selected_hair_style
	if _hair_style_option != null and _hair_style_option.selected >= 0:
		hair_style = StringName(_hair_style_option.get_selected_metadata())
	CharacterProfile.set_profile(
		_name_edit.text, _selected_look, _selected_build,
		hair_style, _hair_color_picker.color, _eye_color_picker.color,
	)
	if _edit_only:
		for player in get_tree().get_nodes_in_group(&"player"):
			if player.has_method(&"apply_character_profile"):
				player.call(&"apply_character_profile")
		# Persist only to autosave; manual save slots are never silently replaced.
		Game.save_game(Game.AUTOSAVE_SLOT)
		close()
		return
	visible = false
	Game.new_game(0)
