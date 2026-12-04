extends Control
## Full-screen Controls editor. Opened from the pause menu.
##
## Each action has its current binding and a Rebind button. Pressing Rebind arms
## the screen; the next key or controller button becomes the action's binding.
## Escape cancels. Bindings are written through `Settings` to
## `user://settings.cfg` and applied to the Input Map immediately, so a change
## works without a restart and survives one.

signal closed

var _waiting: StringName = &""
var _hint: Label
var _rows: VBoxContainer
var _gauge: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	UiSounds.attach(self)


func open() -> void:
	visible = true
	_waiting = &""
	if _gauge != null:
		_gauge.set(&"deadzone", float(Settings.get_setting(&"input/deadzone", 0.15)))
	_refresh()


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.025, 0.03, 0.94)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 520)
	UiStyle.apply_panel(panel)
	centre.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)

	column.add_child(UiStyle.heading(LocaleText.get_text(&"controls.title"), 26))

	_hint = UiStyle.note(LocaleText.get_text(&"controls.hint"))
	column.add_child(_hint)

	var gauge_row := HBoxContainer.new()
	gauge_row.add_theme_constant_override("separation", 14)
	column.add_child(gauge_row)

	var probe := load("res://features/ui/stick_gauge.gd") as Script
	if probe != null:
		_gauge = probe.new() as Control
		if _gauge != null:
			_gauge.custom_minimum_size = Vector2(104, 104)
			_gauge.set(&"deadzone", float(Settings.get_setting(&"input/deadzone", 0.15)))
			gauge_row.add_child(_gauge)

	var gauge_hint := Label.new()
	gauge_hint.text = LocaleText.get_text(&"controls.gauge")
	gauge_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gauge_hint.add_theme_color_override("font_color", UiStyle.C_MUTED)
	gauge_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gauge_row.add_child(gauge_hint)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 360)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)

	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 4)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)

	column.add_child(UiStyle.rule())

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	column.add_child(actions)

	var reset := Button.new()
	reset.text = LocaleText.get_text(&"controls.reset")
	UiStyle.apply_button(reset)
	reset.pressed.connect(_on_reset)
	actions.add_child(reset)

	var close := Button.new()
	close.text = LocaleText.get_text(&"controls.close")
	UiStyle.apply_button(close, true)
	close.pressed.connect(_on_close)
	actions.add_child(close)


func _refresh() -> void:
	for child in _rows.get_children():
		child.queue_free()

	for action in Settings.REBINDABLE:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_rows.add_child(row)

		var label := Label.new()
		label.text = String(action).replace("_", " ").capitalize()
		label.custom_minimum_size = Vector2(170, 0)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_color_override("font_color", UiStyle.C_TEXT)
		row.add_child(label)

		var value := Label.new()
		value.text = (
			LocaleText.get_text(&"controls.press_key")
			if _waiting == action
			else Settings.get_binding_text(action)
		)
		value.custom_minimum_size = Vector2(160, 0)
		value.add_theme_color_override("font_color", UiStyle.C_ACCENT)
		row.add_child(value)

		var glyph := ControllerGlyphs.for_action(action)
		if glyph != null:
			var icon := TextureRect.new()
			icon.texture = glyph
			icon.custom_minimum_size = Vector2(26, 26)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(icon)

		var button := Button.new()
		button.text = LocaleText.get_text(&"controls.rebind")
		UiStyle.apply_button(button)
		button.disabled = _waiting != &""
		button.pressed.connect(_start_rebind.bind(action))
		row.add_child(button)


func _start_rebind(action: StringName) -> void:
	_waiting = action
	_hint.text = LocaleText.get_text(&"controls.waiting") % (
		String(action).replace("_", " ").capitalize()
	)
	_refresh()


func _input(event: InputEvent) -> void:
	if not visible or _waiting.is_empty():
		return
	# The captured key belongs to this screen alone for the moment.
	get_viewport().set_input_as_handled()

	if event is InputEventKey:
		var key := event as InputEventKey
		if key.echo:
			return
		if key.physical_keycode == KEY_ESCAPE:
			_waiting = &""
			_hint.text = LocaleText.get_text(&"controls.cancelled")
			_refresh()
			get_viewport().set_input_as_handled()
			return
		if key.pressed:
			_bind_event(event)
		return

	# Middle mouse and the other buttons are real bindings too (use_tool is
	# middle mouse by default), so the screen must be able to capture them.
	if event is InputEventMouseButton:
		if (event as InputEventMouseButton).pressed:
			_bind_event(event)
		return

	if event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if button.pressed:
			_bind_event(event)
		return

	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if absf(motion.axis_value) >= 0.5:
			_bind_event(event)


func _bind_event(event: InputEvent) -> void:
	var conflict := Settings.find_binding_conflict(_waiting, event)
	if not conflict.is_empty():
		_hint.text = LocaleText.get_text(&"controls.conflict") % (
			String(conflict).replace("_", " ").capitalize()
		)
		_refresh()
		get_viewport().set_input_as_handled()
		return
	Settings.save_binding(_waiting, event)
	_finish_bind()


func _finish_bind() -> void:
	_waiting = &""
	_hint.text = LocaleText.get_text(&"controls.saved")
	_refresh()
	get_viewport().set_input_as_handled()


func _on_reset() -> void:
	Settings.reset_bindings()
	_hint.text = LocaleText.get_text(&"controls.defaults")
	_refresh()


func _on_close() -> void:
	visible = false
	_waiting = &""
	closed.emit()
