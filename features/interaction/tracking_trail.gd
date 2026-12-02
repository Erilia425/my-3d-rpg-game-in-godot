class_name TrackingTrail
extends StaticBody3D
## A patch of disturbed ground where a trail can be read. World time advances.
##
## Clues are accumulated one inspection at a time; the player may reach the
## wrong conclusion, which is allowed and remembered as a learning moment.

const CLUES := [
	"Deep prints, toes pressed hard into the mud.",
	"A branch snapped at shoulder height, not by a falling limb.",
	"A tuft of pale wool caught on the bark.",
]
const CONCLUSIONS := [
	"It ran away from something.",
	"It was carrying something heavy.",
	"It was being followed.",
]
const ANSWER := 1

var _player: PlayerController
var _layer: CanvasLayer
var _info: Label
var _buttons: Array[Button] = []
var _open := false
var _clues := 0


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 0.8, 2.0)
	shape.shape = box
	add_child(shape)


func get_interaction_text() -> String:
	return "Read the disturbed ground"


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
	_clues = mini(WorldState.get_counter(&"activity.tracking.clues"), CLUES.size())
	_refresh()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "TrackingUI"
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(560, 320)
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
	vbox.add_child(UiStyle.heading("The Forester's Trail", 26))
	_info = UiStyle.note("")
	vbox.add_child(_info)

	var inspect := Button.new()
	inspect.text = "Search the ground"
	UiStyle.apply_button(inspect)
	inspect.pressed.connect(_inspect)
	vbox.add_child(inspect)

	for i in CONCLUSIONS.size():
		var button := Button.new()
		button.text = "%d. %s" % [i + 1, CONCLUSIONS[i]]
		UiStyle.apply_button(button)
		button.pressed.connect(_conclude.bind(i))
		_buttons.append(button)
		vbox.add_child(button)
	var leave := Button.new()
	leave.text = "Leave"
	UiStyle.apply_button(leave)
	leave.pressed.connect(close)
	vbox.add_child(leave)


func _refresh() -> void:
	var found := ""
	for i in _clues:
		found += "• " + CLUES[i] + "\n"
	if found.is_empty():
		found = "Nothing has been examined yet.\n"
	_info.text = found + "Clues %d / %d" % [_clues, CLUES.size()]
	for button in _buttons:
		button.disabled = _clues < CLUES.size() or QuestLog.has_flag(&"tracking.carried_load")


func _inspect() -> void:
	if _clues >= CLUES.size():
		return
	WorldClock.advance(3.0)
	WorldState.add_counter(&"activity.tracking.clues", 1)
	_clues += 1
	_refresh()


func _conclude(index: int) -> void:
	if _clues < CLUES.size():
		return
	WorldState.add_counter(&"activity.tracking.conclusions", 1)
	if index == ANSWER:
		QuestLog.set_flag(&"tracking.carried_load")
		WorldState.add_counter(&"activity.tracking.correct", 1)
		if is_instance_valid(_player):
			_player.call("add_item", ItemDatabase.get_item(&"item.bone_shard"), 2)
		_info.text = "The prints, the branch and the wool agree: it was carrying a burden."
	else:
		_info.text = "A plausible story, but the wool does not fit. Look again."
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
