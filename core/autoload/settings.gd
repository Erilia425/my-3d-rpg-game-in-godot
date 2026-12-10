extends Node
## Persistent user settings stored in user://settings.cfg.
##
## Keys use the form "section/name", for example "audio/master_volume".
## See AGENTS.md section 4.4 for the service contract.

const SETTINGS_PATH := "user://settings.cfg"

const DEFAULTS := {
	"audio/master_volume": 0.8,
	"audio/music_volume": 0.8,
	"audio/ambience_volume": 0.8,
	"audio/sfx_volume": 1.0,
	"display/fullscreen": false,
	"input/deadzone": 0.15,
	"input/aim_assist": 0.35,
	"input/mouse_sensitivity": 1.0,
	"locale/language": LocaleText.DEFAULT_LANGUAGE,
}

## Actions the Controls screen may rebind. Keys are the Input Map names; the
## labels are for the screen.
const REBINDABLE: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"jump", &"crouch", &"interact", &"attack", &"block",
	&"toggle_camera", &"inventory", &"journal", &"map", &"field_notes",
	&"pause", &"cast_spell", &"cast_anchor", &"flashlight",
	&"dodge", &"heavy_attack", &"use_tool",
	&"quick_slot_1", &"quick_slot_2", &"quick_slot_3", &"quick_slot_4",
	# Laptop F-keys are often brightness/media keys, so these two need a
	# reachable alternative. Defaults stay F3/F4; only the screen changes.
	&"debug_toggle", &"debug_cheats",
]

var _config := ConfigFile.new()
## Defaults captured before any saved binding is applied, so Reset works.
var _default_events: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in REBINDABLE:
		if InputMap.has_action(action):
			_default_events[action] = InputMap.action_get_events(action).duplicate()
	load_settings()
	load_bindings()


func load_settings() -> void:
	var error := _config.load(SETTINGS_PATH)
	if error != OK:
		_config = ConfigFile.new()
		for key: String in DEFAULTS:
			_set_value(key, DEFAULTS[key])
		save_settings()
	else:
		for key: String in DEFAULTS:
			if not _has_value(key):
				_set_value(key, DEFAULTS[key])
	apply_all()


func save_settings() -> bool:
	var error := _config.save(SETTINGS_PATH)
	if error != OK:
		push_error("Settings: could not save %s (error %d)." % [SETTINGS_PATH, error])
		return false
	return true


func get_setting(key: StringName, default_value: Variant = null) -> Variant:
	return _config.get_value(_section_of(String(key)), _name_of(String(key)), default_value)


func set_setting(key: StringName, value: Variant) -> void:
	_set_value(String(key), value)
	Events.setting_changed.emit(key, value)


func apply_all() -> void:
	LocaleText.set_language(String(get_setting("locale/language", LocaleText.DEFAULT_LANGUAGE)))
	_apply_bus_volume("Master", float(get_setting("audio/master_volume", 0.8)))
	_apply_bus_volume("Music", float(get_setting("audio/music_volume", 0.8)))
	_apply_bus_volume("Ambience", float(get_setting("audio/ambience_volume", 0.8)))
	_apply_bus_volume("SFX", float(get_setting("audio/sfx_volume", 1.0)))

	if DisplayServer.get_name() == "headless":
		return

	var want_fullscreen := bool(get_setting("display/fullscreen", false))
	var current_mode := DisplayServer.window_get_mode()
	var is_fullscreen := (
		current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or current_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)
	if want_fullscreen != is_fullscreen:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if want_fullscreen
			else DisplayServer.WINDOW_MODE_WINDOWED
		)


# --- input bindings --------------------------------------------------------


func load_bindings() -> void:
	if not _config.has_section("input"):
		return
	for action in _config.get_section_keys("input"):
		apply_binding(StringName(action), _config.get_value("input", action))


## The action that already owns `event`, or an empty name when the slot is free.
## The Controls screen uses this to refuse a double binding before it is saved;
## keyboard, mouse and pad events are compared within their own kind.
func find_binding_conflict(action: StringName, event: InputEvent) -> StringName:
	for other in REBINDABLE:
		if other == action:
			continue
		for bound in InputMap.action_get_events(other):
			if _same_event(bound, event):
				return other
	return &""


func _same_event(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		var ka := a as InputEventKey
		var kb := b as InputEventKey
		return ka.physical_keycode != 0 and ka.physical_keycode == kb.physical_keycode
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion:
		var ma := a as InputEventJoypadMotion
		var mb := b as InputEventJoypadMotion
		return ma.axis == mb.axis and signf(ma.axis_value) == signf(mb.axis_value)
	return false


## Replaces one action's events with `event` and writes it to disk.
func save_binding(action: StringName, event: InputEvent) -> bool:
	var data := _event_to_dict(event)
	if data.is_empty() or not InputMap.has_action(action):
		return false
	if not _config.has_section("input"):
		_config.add_section("input")
	_config.set_value("input", String(action), data)
	save_settings()
	apply_binding(action, data)
	return true


func apply_binding(action: StringName, data: Variant) -> void:
	if not InputMap.has_action(action) or not (data is Dictionary):
		return
	var event: Variant = _dict_to_event(data)
	if event == null:
		return
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)


func reset_bindings() -> void:
	if _config.has_section("input"):
		_config.erase_section("input")
		save_settings()
	for action in _default_events:
		InputMap.action_erase_events(action)
		for event in _default_events[action]:
			InputMap.action_add_event(action, event)


## What the Controls screen shows beside an action.
func get_binding_text(action: StringName) -> String:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return "unbound"
	return _event_label(events[0])


func _event_to_dict(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		return {"type": "key", "code": int((event as InputEventKey).physical_keycode)}
	if event is InputEventJoypadButton:
		return {"type": "joy", "code": int((event as InputEventJoypadButton).button_index)}
	if event is InputEventMouseButton:
		return {"type": "mouse", "code": int((event as InputEventMouseButton).button_index)}
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		return {"type": "axis", "axis": int(motion.axis), "value": float(motion.axis_value)}
	return {}


func _dict_to_event(data: Dictionary):
	match String(data.get("type", "")):
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = int(data.get("code", 0))
			return key
		"joy":
			var button := InputEventJoypadButton.new()
			button.button_index = int(data.get("code", 0))
			return button
		"mouse":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = int(data.get("code", 0))
			return mouse
		"axis":
			var motion := InputEventJoypadMotion.new()
			motion.axis = int(data.get("axis", 0))
			motion.axis_value = float(data.get("value", 0.5))
			return motion
	return null


func _event_label(event: InputEvent) -> String:
	if event is InputEventKey:
		return OS.get_keycode_string((event as InputEventKey).physical_keycode)
	if event is InputEventJoypadButton:
		return "Pad button %d" % (event as InputEventJoypadButton).button_index
	if event is InputEventMouseButton:
		return "Mouse %d" % (event as InputEventMouseButton).button_index
	if event is InputEventJoypadMotion:
		return "Pad axis %d" % (event as InputEventJoypadMotion).axis
	return "?"


func _apply_bus_volume(bus_name: String, volume: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return

	var clamped := clampf(volume, 0.0, 1.0)
	if clamped <= 0.001:
		AudioServer.set_bus_mute(bus_index, true)
	else:
		AudioServer.set_bus_mute(bus_index, false)
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(clamped))


func _set_value(key: String, value: Variant) -> void:
	_config.set_value(_section_of(key), _name_of(key), value)


func _has_value(key: String) -> bool:
	return _config.has_section_key(_section_of(key), _name_of(key))


func _section_of(key: String) -> String:
	var separator := key.find("/")
	return "settings" if separator < 0 else key.substr(0, separator)


func _name_of(key: String) -> String:
	var separator := key.find("/")
	return key if separator < 0 else key.substr(separator + 1)
