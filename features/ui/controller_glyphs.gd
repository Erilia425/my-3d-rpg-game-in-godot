class_name ControllerGlyphs
extends RefCounted
## Maps a pad button or trigger axis to one of the small SVG glyph textures in
## `assets/icons/controller/`. Unknown buttons return null and callers fall back
## to text.

const DIR := "res://assets/icons/controller/"


static func for_event(event: InputEvent) -> Texture2D:
	if event is InputEventJoypadButton:
		return _button((event as InputEventJoypadButton).button_index)
	if event is InputEventJoypadMotion:
		match (event as InputEventJoypadMotion).axis:
			JOY_AXIS_TRIGGER_LEFT:
				return _load("lt")
			JOY_AXIS_TRIGGER_RIGHT:
				return _load("rt")
	return null


static func for_action(action: StringName) -> Texture2D:
	var events := InputMap.action_get_events(action)
	for event in events:
		var glyph := for_event(event)
		if glyph != null:
			return glyph
	return null


static func _button(index: int) -> Texture2D:
	var name := ""
	match index:
		JOY_BUTTON_A:
			name = "a"
		JOY_BUTTON_B:
			name = "b"
		JOY_BUTTON_X:
			name = "x"
		JOY_BUTTON_Y:
			name = "y"
		JOY_BUTTON_LEFT_SHOULDER:
			name = "lb"
		JOY_BUTTON_RIGHT_SHOULDER:
			name = "rb"
		JOY_BUTTON_START:
			name = "menu"
		JOY_BUTTON_BACK:
			name = "view"
	return _load(name) if not name.is_empty() else null


static func _load(name: String) -> Texture2D:
	var path := DIR + name + ".svg"
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D
