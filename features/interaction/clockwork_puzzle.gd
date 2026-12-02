class_name ClockworkPuzzle
extends StaticBody3D
## A small machine in the Lower Works. Time pauses while Rowan works on it.
##
## Three gears each rotate through four positions. The target changes with
## practice, and a jam is a clue rather than a dead end.

const TARGETS := [
	[1, 3, 2],
	[3, 2, 1],
	[2, 1, 3],
]
const GEAR_NAMES := ["Drive", "Pump", "Vane"]

var _player: PlayerController
var _layer: CanvasLayer
var _info: Label
var _angles := [0, 0, 0]
var _open := false


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 1.6, 0.9)
	shape.shape = box
	add_child(shape)


func get_interaction_text() -> String:
	return "Repair the Lower Works"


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
	_angles = [0, 0, 0]
	_refresh()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "ClockworkUI"
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(500, 280)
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
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)
	vbox.add_child(UiStyle.heading("The Lower Works", 26))
	_info = UiStyle.note("")
	vbox.add_child(_info)
	var row := HBoxContainer.new()
	vbox.add_child(row)
	for i in GEAR_NAMES.size():
		var button := Button.new()
		button.text = GEAR_NAMES[i]
		UiStyle.apply_button(button)
		button.pressed.connect(_turn.bind(i))
		row.add_child(button)
	var leave := Button.new()
	leave.text = "Leave"
	UiStyle.apply_button(leave)
	leave.pressed.connect(close)
	vbox.add_child(leave)


func _target() -> Array:
	var done := mini(WorldState.get_counter(&"activity.clockwork.repairs"), TARGETS.size() - 1)
	return TARGETS[done]


func _refresh() -> void:
	var target: Array = _target()
	_info.text = "Turn each gear to the marked notch.\n%s   %s   %s\n\nRepairs %d  ·  Jams %d" % [
		"%d → %d" % [_angles[0], target[0]],
		"%d → %d" % [_angles[1], target[1]],
		"%d → %d" % [_angles[2], target[2]],
		WorldState.get_counter(&"activity.clockwork.repairs"),
		WorldState.get_counter(&"activity.clockwork.jams"),
	]


func _turn(index: int) -> void:
	_angles[index] = (_angles[index] + 1) % 4
	if _angles == _target():
		WorldState.add_counter(&"activity.clockwork.repairs", 1)
		WorldState.set_fact(&"fact.lower_works.repaired", true)
		if is_instance_valid(_player):
			_player.call("add_item", ItemDatabase.get_item(&"item.brass_gear"), 1)
		Events.dialogue_requested.emit(
			"The Lower Works", "A machine remembers",
			PackedStringArray([
				"The pump turns. Water drains from a passage the village had forgotten was there.",
			])
		)
		_angles = [0, 0, 0]
		_refresh()
		return
	if _angles[0] == 3 and _angles[1] == 3 and _angles[2] == 3:
		WorldState.add_counter(&"activity.clockwork.jams", 1)
		WorldState.set_fact(&"fact.lower_works.hidden_mechanism", true)
		_info.text = "It jams. Behind the plate is a mechanism nobody fitted."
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
