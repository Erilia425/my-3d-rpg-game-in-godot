class_name FestivalBoard
extends StaticBody3D
## The square's festival notice board. Scheduled and repeatable, never missable.

var _player: PlayerController
var _layer: CanvasLayer
var _info: Label
var _buttons: Array[Button] = []
var _open := false


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 1.6, 0.3)
	shape.shape = box
	add_child(shape)


func get_interaction_text() -> String:
	return "Read the festival board"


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
	_refresh()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "FestivalUI"
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(540, 430)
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
	vbox.add_child(UiStyle.heading("The Village Festival", 26))
	_info = UiStyle.note("")
	vbox.add_child(_info)
	var lore := UiStyle.note(LoreFestivals.calendar_text())
	lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(lore)
	for i in VillageFestival.COMPETITIONS.size():
		var button := Button.new()
		button.text = "Enter: " + VillageFestival.COMPETITIONS[i]
		UiStyle.apply_button(button)
		button.pressed.connect(_enter.bind(i))
		_buttons.append(button)
		vbox.add_child(button)
	var leave := Button.new()
	leave.text = "Step away"
	UiStyle.apply_button(leave)
	leave.pressed.connect(close)
	vbox.add_child(leave)


func _refresh() -> void:
	_info.text = (
		"The square is full of noise and ribbons." if VillageFestival.is_festival_day()
		else "The square is quiet. The festival returns on day %d." % VillageFestival.next_festival_day()
	)
	for i in _buttons.size():
		_buttons[i].disabled = (
			not VillageFestival.is_festival_day() or not VillageFestival.eligible(i)
		)


func _enter(index: int) -> void:
	var result: Dictionary = VillageFestival.enter(index)
	_info.text = String(result.get("text", ""))
	if bool(result.get("ok", false)):
		var reward := StringName(result.get("reward", &""))
		if not reward.is_empty() and is_instance_valid(_player):
			_player.call("add_item", ItemDatabase.get_item(reward), 1)
		Events.notification_requested.emit("The village remembers your ribbon.")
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
