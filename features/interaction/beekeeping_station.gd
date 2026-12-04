class_name BeekeepingStation
extends StaticBody3D
## Thatch's hives as a returnable observation activity. World time advances.
##
## A colony's movement is a signal: circling means a flower source, knocking
## against the hive means disturbance, silence means something worse. The
## player learns the signals instead of being told a chart.

const SIGNALS := ["circling", "knocking", "silent"]
const ACTIONS := ["Follow the flight", "Check the nearby flowers", "Open the hive"]

var _player: PlayerController
var _layer: CanvasLayer
var _info: Label
var _buttons: Array[Button] = []
var _open := false
var _signal := ""


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 1.2, 1.6)
	shape.shape = box
	add_child(shape)


func get_interaction_text() -> String:
	return "Inspect Thatch's hives"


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
	_signal = SIGNALS[WorldState.get_counter(&"activity.beekeeping.inspections") % SIGNALS.size()]
	_refresh()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "BeekeepingUI"
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(520, 280)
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
	vbox.add_child(UiStyle.heading("Thatch's Hives", 26))
	_info = UiStyle.note("")
	vbox.add_child(_info)
	var row := HBoxContainer.new()
	vbox.add_child(row)
	for action in ACTIONS:
		var button := Button.new()
		button.text = action
		UiStyle.apply_button(button)
		button.pressed.connect(_act.bind(action))
		row.add_child(button)
		_buttons.append(button)
	var leave := Button.new()
	leave.text = "Leave"
	UiStyle.apply_button(leave)
	leave.pressed.connect(close)
	vbox.add_child(leave)


func _refresh() -> void:
	var sight := "The bees circle one patch of flowers." if _signal == "circling" else (
		"Bees keep striking the hive wall." if _signal == "knocking" else "The hive is silent."
	)
	_info.text = "%s\nInspections %d  ·  Honey harvests %d" % [
		sight,
		WorldState.get_counter(&"activity.beekeeping.inspections"),
		WorldState.get_counter(&"activity.beekeeping.harvests"),
	]
	for button in _buttons:
		button.disabled = _signal.is_empty()


func _act(action: String) -> void:
	if not _open or _signal.is_empty():
		return
	WorldClock.advance(5.0)
	WorldState.add_counter(&"activity.beekeeping.inspections", 1)

	var correct := (
		(action == "Follow the flight" and _signal == "circling")
		or (action == "Check the nearby flowers" and _signal == "knocking")
		or (action == "Open the hive" and _signal == "silent")
	)
	if correct:
		if _signal == "silent":
			QuestLog.set_flag(&"beekeeping.silent_hive")
			Events.dialogue_requested.emit(
				"Thatch", "The silent hive",
				PackedStringArray([
					"That one has stopped answering. Leave it quiet; it is guarding something.",
				])
			)
		else:
			WorldState.add_counter(&"activity.beekeeping.harvests", 1)
			if is_instance_valid(_player):
				_player.call("add_item", ItemDatabase.get_item(&"item.honey"), 1)
			WorldState.remember(&"npc.thatch", WorldState.DEED_HELPED, 1)
		_info.text = "The hive settles. Thatch watches what you did."
	else:
		WorldState.add_counter(&"activity.beekeeping.disturbed", 1)
		_info.text = "The colony turns against the wrong answer. It will remember this."
	_signal = ""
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
