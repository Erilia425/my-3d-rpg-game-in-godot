class_name ControllerHint
extends HBoxContainer
## A row of controller glyphs with short labels, built from Input Map action
## names. It hides itself when no controller is connected, so keyboard players
## keep the written hints already in each menu.
##
## Usage:
##     var hint := ControllerHint.new()
##     hint.set_hints([[&"ui_accept", "Select"], [&"ui_cancel", "Close"]])
##     parent.add_child(hint)

@export var always_visible := false

var _pairs: Array = []
var _ready_done := false


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	_ready_done = true
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_refresh()


func set_hints(pairs: Array) -> void:
	_pairs = pairs.duplicate(true)
	if _ready_done:
		_refresh()


func get_hint_count() -> int:
	return _pairs.size()


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	_refresh()


func _refresh() -> void:
	for child in get_children():
		child.queue_free()

	var pad := not Input.get_connected_joypads().is_empty()
	visible = pad or always_visible
	if not visible:
		return

	for pair in _pairs:
		if not (pair is Array) or pair.size() < 2:
			continue
		var action := StringName(pair[0])
		var text := String(pair[1])
		var glyph := ControllerGlyphs.for_action(action)
		if glyph != null:
			var icon := TextureRect.new()
			icon.texture = glyph
			icon.custom_minimum_size = Vector2(22, 22)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(icon)
		var label := Label.new()
		label.text = text
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", UiStyle.C_TEXT)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
