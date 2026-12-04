class_name MusicPuzzle
extends StaticBody3D
## The chapel bells: a listening and rhythm puzzle. Time pauses.
##
## An extra note sometimes hides inside the melody. Finding its source opens
## something the Ledger never recorded.

const NOTES := ["Low", "Middle", "High"]
const MELODIES := [
	[0, 1, 2],
	[2, 0, 1, 0],
	[1, 2, 0, 2, 1],
]

var _player: PlayerController
var _layer: CanvasLayer
var _info: Label
var _melody: Array[int] = []
var _step := 0
var _open := false
var _extra_found := false


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 2.0, 0.8)
	shape.shape = box
	add_child(shape)


func get_interaction_text() -> String:
	return "Listen to the bells"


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
	var index := mini(WorldState.get_counter(&"activity.music.finished"), MELODIES.size() - 1)
	_melody.assign(MELODIES[index])
	_step = 0
	_refresh()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "MusicUI"
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(500, 290)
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
	vbox.add_child(UiStyle.heading("The Bells and Echoes", 26))
	_info = UiStyle.note("")
	vbox.add_child(_info)
	var row := HBoxContainer.new()
	vbox.add_child(row)
	for note in NOTES:
		var button := Button.new()
		button.text = note
		UiStyle.apply_button(button)
		button.pressed.connect(_play.bind(NOTES.find(note)))
		row.add_child(button)
	var leave := Button.new()
	leave.text = "Leave"
	UiStyle.apply_button(leave)
	leave.pressed.connect(close)
	vbox.add_child(leave)


func _melody_text() -> String:
	var parts: Array[String] = []
	for note in _melody:
		parts.append(NOTES[note])
	return "  ·  ".join(parts)


func _refresh() -> void:
	_info.text = "Heard: %s\nRepeat %d / %d\n\nFinished %d  ·  Extra notes %d" % [
		_melody_text(), _step, _melody.size(),
		WorldState.get_counter(&"activity.music.finished"),
		WorldState.get_counter(&"activity.music.extra"),
	]


func _play(note: int) -> void:
	if _step >= _melody.size():
		return
	if note == _melody[_step]:
		_step += 1
		if _step >= _melody.size():
			WorldState.add_counter(&"activity.music.finished", 1)
			if is_instance_valid(_player):
				_player.call("add_item", ItemDatabase.get_item(&"item.bell_chime"), 1)
			_info.text = "The bells answer. Somewhere under the chapel, something answers back."
			_world_extra()
	else:
		WorldState.add_counter(&"activity.music.wrong", 1)
		_info.text = "A different response. Listen for the note that is not in the tune."
		_world_extra()
	_refresh()


func _world_extra() -> void:
	if WorldState.get_counter(&"activity.music.wrong") % 3 == 0:
		WorldState.add_counter(&"activity.music.extra", 1)
		QuestLog.set_flag(&"music.heard_the_extra_note")
		Events.dialogue_requested.emit(
			"The Chapel Bell", "An extra note",
			PackedStringArray([
				"There is a note between the notes. It comes from below the floor, not the bell.",
			])
		)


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
