class_name MothCatching
extends StaticBody3D
## A scheduled night activity: attract moths with the right lantern colour.
## The catching itself is contained, so the world clock pauses.

const LIGHTS := ["Amber", "Blue", "Pale"]
const MOTHS := [
	{"name": "Amberwing", "light": 0, "note": "It comes to the warm lamp and settles at once."},
	{"name": "Glasswing", "light": 1, "note": "It will not approach a warm flame."},
	{"name": "Pale Watcher", "light": 2, "note": "It follows instead of landing. Something is written on its wings."},
]

var _player: PlayerController
var _layer: CanvasLayer
var _info: Label
var _buttons: Array[Button] = []
var _open := false
var _moth := 0
var _near := false
var _caught := false
var _message := ""


func _ready() -> void:
	# The panel pauses the world; Esc must still reach this node while paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 1.4, 1.6)
	shape.shape = box
	shape.position = Vector3(0.0, 0.7, 0.0)
	add_child(shape)
	_build_model()


## A lantern on a post beside the watch board: visible from the square at night.
func _build_model() -> void:
	var wood := TownParts.material(Color(0.38, 0.26, 0.16, 1))
	var iron := TownParts.material(Color(0.24, 0.23, 0.21, 1), 0.55)
	var glow := TownParts.material(Color(1.0, 0.8, 0.46, 1), 0.3, 1.1)
	TownParts.cylinder(self, "Post", Vector3(0, 0.9, 0), 0.07, 0.09, 1.8, wood)
	TownParts.box(self, "LanternArm", Vector3(0.3, 1.72, 0), Vector3(0.62, 0.06, 0.06), iron)
	TownParts.cylinder(self, "LanternGlass", Vector3(0.58, 1.45, 0), 0.15, 0.12, 0.34, glow)
	TownParts.box(self, "WatchBoard", Vector3(-0.45, 0.62, 0), Vector3(0.5, 0.9, 0.06), wood)
	var lamp := OmniLight3D.new()
	lamp.name = "LanternLight"
	lamp.light_color = Color(1.0, 0.76, 0.4, 1)
	lamp.light_energy = 0.65
	lamp.omni_range = 6.0
	lamp.position = Vector3(0.58, 1.45, 0)
	add_child(lamp)


func get_interaction_text() -> String:
	return "Watch for moths"


static func is_night() -> bool:
	var hour := WorldClock.get_hour()
	return hour >= 20.0 or hour < 6.0


func interact(interactor: Node) -> void:
	if _open:
		return
	_player = interactor as PlayerController
	if _player == null:
		return
	_open = true
	if _layer == null:
		_build_ui()
	_layer.show()
	UiPause.push(self)
	_player.set_ui_blocked(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_moth = -1
	for i in MOTHS.size():
		if not QuestLog.has_flag(StringName("moth.caught.%d" % i)):
			_moth = i
			break
	_near = false
	_caught = false
	_message = ""
	_refresh()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "MothUI"
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(520, 300)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	UiStyle.apply_panel(panel)
	_layer.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)
	vbox.add_child(UiStyle.heading("Moths at the Lantern", 26))
	_info = UiStyle.note("")
	vbox.add_child(_info)
	var lights := HBoxContainer.new()
	vbox.add_child(lights)
	for light in LIGHTS:
		var button := Button.new()
		button.text = light + " light"
		UiStyle.apply_button(button)
		button.pressed.connect(_set_light.bind(LIGHTS.find(light)))
		lights.add_child(button)
		_buttons.append(button)
	var slow := Button.new()
	slow.text = "Move slowly"
	UiStyle.apply_button(slow)
	slow.pressed.connect(_move_slowly)
	vbox.add_child(slow)
	_buttons.append(slow)
	var leave := Button.new()
	leave.text = "Leave"
	UiStyle.apply_button(leave)
	leave.pressed.connect(close)
	vbox.add_child(leave)


func _refresh() -> void:
	if _moth < 0:
		_info.text = "Every moth that came to this lantern has a name now. The light still warms the board."
		return
	var moth: Dictionary = MOTHS[_moth]
	if not is_night():
		_info.text = "The lantern has nothing to show in daylight. Come back after dusk."
		for button in _buttons:
			button.disabled = true
		return
	for button in _buttons:
		button.disabled = _caught
	if not _message.is_empty():
		_info.text = _message
		return
	if _caught:
		_info.text = "Caught: %s. %s" % [moth["name"], moth["note"]]
		return
	_info.text = (
		"A shape waits at the edge of the light.\n%s\n\nCaught %d of %d  ·  Startled %d"
		% [("It settles close." if _near else "It keeps its distance."),
		WorldState.get_counter(&"activity.moths.caught"),
		MOTHS.size(),
		WorldState.get_counter(&"activity.moths.startled")]
	)


func _set_light(index: int) -> void:
	if not is_night() or _caught or _moth < 0:
		return
	var moth: Dictionary = MOTHS[_moth]
	if index == int(moth["light"]):
		_near = true
		_message = moth["note"] + " Move slowly now."
	else:
		_near = false
		_message = "The wrong light sends it back into the dark."
	_refresh()


func _move_slowly() -> void:
	if not is_night() or _caught or _moth < 0:
		return
	if not _near:
		WorldState.add_counter(&"activity.moths.startled", 1)
		_message = "Too quick. It is gone for tonight."
		_refresh()
		return
	var data := ItemDatabase.get_item(&"item.moth_dust")
	var added := 0
	if data != null and is_instance_valid(_player):
		added = _player.add_item(data, 1)
	if added <= 0:
		_message = "There is no room in the bag for the dust. The moth waits."
		_refresh()
		return
	_caught = true
	var moth: Dictionary = MOTHS[_moth]
	WorldState.add_counter(&"activity.moths.caught", 1)
	QuestLog.set_flag(StringName("moth.caught.%d" % _moth))
	if _moth == 2 and not QuestLog.has_flag(&"moth.followed_home"):
		QuestLog.set_flag(&"moth.followed_home")
		WorldState.set_fact(&"fact.moth.hidden_place", true)
		Events.dialogue_requested.emit(
			"Moth Dancer", "A moth followed you",
			PackedStringArray([
				"It did not land. It came home with you instead. Some paths are shown by following, not by catching.",
			])
		)
	_message = "Caught: %s. %s" % [moth["name"], moth["note"]]
	_refresh()


func close() -> void:
	if not _open:
		return
	_open = false
	_layer.hide()
	UiPause.pop()
	if is_instance_valid(_player):
		_player.set_ui_blocked(false)
		_player = null
	if Game.state == Game.State.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if _open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
