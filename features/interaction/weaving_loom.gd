class_name WeavingLoom
extends StaticBody3D
## A pattern puzzle at the Old Loom Tower. Time pauses while Rowan weaves.
##
## Some patterns are damaged records: completing one reveals a family name or
## a missing event. A broken thread is repaired rather than treated as a loss.

const PATTERNS: Array[Dictionary] = [
	{
		"name": "Hearth border",
		"sequence": ["gold", "green", "gold"],
		"flag": &"weaving.hearth_border",
		"lore": "The border repeats the shape of the first hearth in the Hollow.",
	},
	{
		"name": "Threadkeeper's name",
		"sequence": ["red", "gold", "green", "red"],
		"flag": &"weaving.keepers_name",
		"lore": "A family name survives in the warp, though no ledger spells it the same way twice.",
	},
	{
		"name": "The missing evening",
		"sequence": ["green", "red", "gold", "green", "gold"],
		"flag": &"weaving.missing_evening",
		"lore": "One evening was woven out of the account. The pattern still knows it was there.",
	},
]
const THREADS := ["gold", "red", "green"]

var _player: PlayerController
var _layer: CanvasLayer
var _info: Label
var _hint_button: Button
var _open := false
var _index := 0
var _step := 0
var _tension := 0
var _broken := false
var _hints := true


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 1.6, 0.7)
	shape.shape = box
	add_child(shape)


func get_interaction_text() -> String:
	return "Sit at the loom"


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
	_load_pattern()
	_refresh()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "WeavingUI"
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(540, 300)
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
	vbox.add_child(UiStyle.heading("The Old Loom", 26))
	_info = UiStyle.note("")
	vbox.add_child(_info)
	var row := HBoxContainer.new()
	vbox.add_child(row)
	for thread in THREADS:
		var button := Button.new()
		button.text = thread.capitalize()
		UiStyle.apply_button(button)
		button.pressed.connect(_thread.bind(thread))
		row.add_child(button)
	var tools := HBoxContainer.new()
	vbox.add_child(tools)
	var repair := Button.new()
	repair.text = "Repair thread"
	UiStyle.apply_button(repair)
	repair.pressed.connect(_repair)
	tools.add_child(repair)
	_hint_button = Button.new()
	UiStyle.apply_button(_hint_button)
	_hint_button.pressed.connect(_toggle_hints)
	tools.add_child(_hint_button)
	var leave := Button.new()
	leave.text = "Leave"
	UiStyle.apply_button(leave)
	leave.pressed.connect(close)
	tools.add_child(leave)


func _completed() -> int:
	return WorldState.get_counter(&"activity.weaving.patterns")


func _load_pattern() -> void:
	_index = mini(_completed(), PATTERNS.size() - 1)
	_step = 0
	_tension = 0
	_broken = false


func _sequence() -> Array:
	return PATTERNS[_index]["sequence"]


func _refresh() -> void:
	var pattern: Dictionary = PATTERNS[_index]
	_info.text = "%s  ·  step %d / %d  ·  tension %d\n%s" % [
		pattern["name"], _step, (_sequence() as Array).size(), _tension,
		"Thread broken — repair it." if _broken else String(pattern["lore"]) if _step == 0 else "Weave in order.",
	]
	_hint_button.text = "Hints: %s" % ("on" if _hints else "off")


func _thread(colour: String) -> void:
	if _broken:
		return
	var sequence: Array = _sequence()
	if _step >= sequence.size():
		return
	if colour == sequence[_step]:
		_step += 1
		if _step >= sequence.size():
			_complete_pattern()
	else:
		_tension += 1
		if _tension >= 3:
			_broken = true
			WorldState.add_counter(&"activity.weaving.breaks", 1)
	_refresh()


func _repair() -> void:
	if not _broken:
		return
	_broken = false
	_tension = 0
	_step = 0
	WorldState.add_counter(&"activity.weaving.repairs", 1)
	Events.notification_requested.emit("The thread is spliced. The pattern can be read again.")
	_refresh()


func _toggle_hints() -> void:
	_hints = not _hints
	_refresh()


func _complete_pattern() -> void:
	var pattern: Dictionary = PATTERNS[_index]
	WorldState.add_counter(&"activity.weaving.patterns", 1)
	QuestLog.set_flag(StringName(String(pattern["flag"])))
	WorldState.remember(&"npc.the_blind_seamstress", WorldState.DEED_HELPED, 1)
	if is_instance_valid(_player):
		_player.call("add_item", ItemDatabase.get_item(&"item.hearth_silk"), 1)
	Events.dialogue_requested.emit(
		"The Old Loom", "A recovered pattern",
		PackedStringArray([String(pattern["lore"]), "The silk remembers a hand that is no longer here."])
	)
	if _index + 1 < PATTERNS.size():
		_index += 1
	_step = 0
	_tension = 0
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
