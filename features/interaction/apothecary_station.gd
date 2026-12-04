class_name ApothecaryStation
extends StaticBody3D
## A small identification-and-mixing bench. Time pauses while Rowan works.
##
## The same ingredient behaves differently depending on when and how it was
## gathered, so the player identifies it from colour, texture, smell and
## reaction instead of reading its name.

const CASES: Array[Dictionary] = [
	{
		"clue": "Cool leaves, cut before sunrise. The smell wakes slowly when crushed.",
		"answers": ["Cooling herb", "Bitter root", "Moss"],
		"correct": 0,
		"reward": &"item.stamina_potion",
		"flag": &"apothecary.cooling_herb",
	},
	{
		"clue": "Thick and golden. It hums faintly when held near a thread.",
		"answers": ["Table honey", "Memory honey", "Candle wax"],
		"correct": 1,
		"reward": &"item.memory_honey",
		"flag": &"apothecary.memory_honey",
	},
	{
		"clue": "Pale strands from a comb nobody will name. Warm to the touch, not sticky.",
		"answers": ["Hearth silk", "Spider thread", "Dried reed"],
		"correct": 0,
		"reward": &"item.hearth_silk",
		"flag": &"apothecary.hearth_silk",
	},
]

var _player: PlayerController
var _layer: CanvasLayer
var _info: Label
var _buttons: Array[Button] = []
var _open := false
var _index := 0
var _identified := false
var _message := ""


func _ready() -> void:
	# The panel pauses the world; Esc must still reach this node while paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 1.2, 0.9)
	shape.shape = box
	shape.position = Vector3(0.0, 0.6, 0.0)
	add_child(shape)
	_build_model()


## A small painted bench with three specimen jars, so the station can be found
## without a sign. Built from the same primitives as the town's other props.
func _build_model() -> void:
	var wood := TownParts.material(Color(0.42, 0.29, 0.17, 1))
	var pale := TownParts.material(Color(0.66, 0.54, 0.33, 1))
	var glass := TownParts.material(Color(0.53, 0.78, 0.69, 1), 0.25, 0.18)
	TownParts.box(self, "BenchTop", Vector3(0, 0.92, 0), Vector3(1.7, 0.12, 0.9), wood)
	for i in 2:
		var x := -0.65 + 1.3 * i
		TownParts.box(self, "BenchLegA%d" % i, Vector3(x, 0.46, -0.3), Vector3(0.12, 0.92, 0.12), wood)
		TownParts.box(self, "BenchLegB%d" % i, Vector3(x, 0.46, 0.3), Vector3(0.12, 0.92, 0.12), wood)
	TownParts.box(self, "BenchBack", Vector3(0, 1.25, -0.42), Vector3(1.7, 0.5, 0.08), pale)
	for i in 3:
		TownParts.cylinder(
			self, "SpecimenJar%d" % i, Vector3(-0.5 + 0.5 * i, 1.12, 0.05),
			0.1, 0.1, 0.24, glass
		)
	var lamp := OmniLight3D.new()
	lamp.name = "BenchLight"
	lamp.light_color = Color(1.0, 0.78, 0.45, 1)
	lamp.light_energy = 0.55
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 1.5, 0)
	add_child(lamp)


func get_interaction_text() -> String:
	return "Identify and mix ingredients"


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
	_index = -1
	for i in CASES.size():
		var case: Dictionary = CASES[i]
		if not QuestLog.has_flag(StringName(String(case["flag"]))):
			_index = i
			break
	_identified = false
	_message = ""
	_refresh()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "ApothecaryUI"
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(540, 320)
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
	vbox.add_child(UiStyle.heading("The Apothecary's Bench", 26))
	_info = UiStyle.note("")
	vbox.add_child(_info)
	var row := HBoxContainer.new()
	vbox.add_child(row)
	for i in 3:
		var button := Button.new()
		button.text = "Answer %d" % (i + 1)
		UiStyle.apply_button(button)
		button.pressed.connect(_answer.bind(i))
		row.add_child(button)
		_buttons.append(button)
	var leave := Button.new()
	leave.text = "Leave"
	UiStyle.apply_button(leave)
	leave.pressed.connect(close)
	vbox.add_child(leave)


func _refresh() -> void:
	if _index < 0:
		_info.text = "Every specimen on this bench has a name now. Auntie Bell leaves you to your own mixtures."
		for button in _buttons:
			button.disabled = true
		return
	var case: Dictionary = CASES[_index]
	var answers: Array = case["answers"]
	for i in _buttons.size():
		_buttons[i].text = String(answers[i]) if i < answers.size() else ""
		_buttons[i].disabled = _identified
	_info.text = _message if not _message.is_empty() else "%s\n\nNamed %d of %d  ·  Wrong guesses %d" % [
		case["clue"],
		WorldState.get_counter(&"activity.apothecary.mixed"),
		CASES.size(),
		WorldState.get_counter(&"activity.apothecary.wrong"),
	]


func _answer(index: int) -> void:
	if _identified or _index < 0:
		return
	var case: Dictionary = CASES[_index]
	if index != int(case["correct"]):
		WorldState.add_counter(&"activity.apothecary.wrong", 1)
		_message = "That reaction is wrong. Heat it again and look closer."
		_refresh()
		return
	var data := ItemDatabase.get_item(StringName(String(case["reward"])))
	var added := 0
	if data != null and is_instance_valid(_player):
		added = _player.add_item(data, 1)
	if added <= 0:
		_message = "There is no room in the bag for the mixture. Nothing is spent."
		_refresh()
		return
	_identified = true
	WorldState.add_counter(&"activity.apothecary.mixed", 1)
	QuestLog.set_flag(StringName(String(case["flag"])))
	WorldState.remember(&"npc.auntie_bell", WorldState.DEED_HELPED, 1)
	_message = "The mixture settles. Auntie Bell nods at the result."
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
