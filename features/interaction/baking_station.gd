class_name BakingStation
extends StaticBody3D
## Auntie Bell's ovens: a small multitasking activity in the bakery.
##
## World time advances here. Orders cycle, each has a preparation step and an
## oven timer that shortens with practice. A burnt loaf is not wasted: Bell
## still accepts it, and the failure becomes a line of dialogue.

const ORDERS: Array[Dictionary] = [
	{"name": "Mushroom loaf", "prep": "Knead", "item": &"item.sporebread", "flag": &"baking.mushroom_loaf"},
	{"name": "Honey buns", "prep": "Fill", "item": &"item.honey", "flag": &"baking.honey_buns"},
	{"name": "Berry tarts", "prep": "Fill", "item": &"item.pie", "flag": &"baking.berry_tarts"},
]

var _player: PlayerController
var _layer: CanvasLayer
var _info: Label
var _prepare: Button
var _take: Button
var _serve: Button
var _open := false
var _index := 0
var _stage := 0 # 0 prepare, 1 oven, 2 out
var _timer := 0.0
var _burnt := false


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.4, 0.8)
	shape.shape = box
	add_child(shape)


func get_interaction_text() -> String:
	return "Work the bakery ovens"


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
	_stage = 0
	_burnt = false
	_refresh()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "BakingUI"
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
	vbox.add_child(UiStyle.heading("Auntie Bell's Bakery", 26))
	_info = UiStyle.note("")
	vbox.add_child(_info)
	var row := HBoxContainer.new()
	vbox.add_child(row)
	_prepare = _button("Prepare", row, _on_prepare)
	_take = _button("Take out", row, _on_take)
	_serve = _button("Serve", row, _on_serve)
	_button("Leave", row, close)


func _button(text: String, parent: Node, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(100, 38)
	UiStyle.apply_button(button)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _batch_count() -> int:
	return WorldState.get_counter(&"activity.baking.batches")


func _oven_time() -> float:
	return maxf(9.0, 18.0 - float(_batch_count()))


func _refreshed_text() -> String:
	var order: Dictionary = ORDERS[_index]
	var state := "Prepare the %s (%s)." % [order["name"], order["prep"]]
	if _stage == 1:
		state = "Baking: %.1f / %.1f s" % [_timer, _oven_time()]
	elif _stage == 2:
		state = "Burnt — Bell will find a use." if _burnt else "Out of the oven. Serve the right order."
	return "%s\nBatches %d  ·  Burned %d" % [
		state, _batch_count(), WorldState.get_counter(&"activity.baking.burns")
	]


func _refresh() -> void:
	_info.text = _refreshed_text()
	_prepare.disabled = _stage != 0
	_take.disabled = _stage != 1
	_serve.disabled = _stage != 2


func _process(delta: float) -> void:
	if not _open or _stage != 1:
		return
	_timer += delta
	if _timer >= _oven_time() + 4.0:
		_burnt = true
		_stage = 2
		_info.text = "The tray smokes. Bell says the birds will eat it."
		_refresh()


func _on_prepare() -> void:
	if _stage != 0:
		return
	_stage = 1
	_timer = 0.0
	_burnt = false
	_refresh()


func _on_take() -> void:
	if _stage != 1:
		return
	_burnt = _timer >= _oven_time()
	_stage = 2
	_refresh()


func _on_serve() -> void:
	if _stage != 2:
		return
	var order: Dictionary = ORDERS[_index]
	WorldState.add_counter(&"activity.baking.batches", 1)
	WorldClock.advance(6.0)

	if _burnt:
		WorldState.add_counter(&"activity.baking.burns", 1)
		WorldState.remember(&"npc.auntie_bell", WorldState.DEED_HELPED, 1)
		Events.dialogue_requested.emit(
			"Auntie Bell", "At the ovens",
			PackedStringArray([
				"Charred, but not wasted. The birds behind the bakery have learned the sound of this tray.",
			])
		)
	else:
		QuestLog.set_flag(StringName(String(order["flag"])))
		if is_instance_valid(_player):
			_player.call("add_item", ItemDatabase.get_item(StringName(String(order["item"]))), 1)
		WorldState.remember(&"npc.auntie_bell", WorldState.DEED_HELPED, 1)

	_index = (_index + 1) % ORDERS.size()
	_stage = 0
	_burnt = false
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
