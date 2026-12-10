class_name InvestigationBoard
extends StaticBody3D
## The investigation board for the Ledger's Impossible Entry.
##
## Reads facts already saved by the four evidence notes. Solving writes one
## quest outcome and pays one reward; it does not advance the world clock.

const EVIDENCE_TITLES := {
	&"entry": "A debt dated on a morning nobody worked",
	&"signature": "A signature pressed too deeply into the page",
	&"witness": "A witness who remembers a different name",
	&"date": "A date copied from the previous entry",
}

var _player: PlayerController
var _layer: CanvasLayer
var _panel: PanelContainer
var _evidence: VBoxContainer
var _result: Label
var _buttons: Array[Button] = []
var _open := false


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.6, 0.3)
	shape.shape = box
	add_child(shape)


func get_interaction_text() -> String:
	return "Examine the evidence board"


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
	_layer.name = "InvestigationUI"
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(560, 440)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	UiStyle.apply_panel(_panel)
	_layer.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	_panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	vbox.add_child(UiStyle.heading("The Ledger's Impossible Entry", 26))
	_evidence = VBoxContainer.new()
	vbox.add_child(_evidence)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(500, 120)
	vbox.add_child(scroll)
	var options := VBoxContainer.new()
	scroll.add_child(options)
	for i in LedgerMystery.EXPLANATIONS.size():
		var button := Button.new()
		button.text = "%d. %s" % [i + 1, LedgerMystery.EXPLANATIONS[i]]
		UiStyle.apply_button(button)
		var index := i
		button.pressed.connect(_propose.bind(index))
		options.add_child(button)
		_buttons.append(button)

	_result = UiStyle.note("")
	vbox.add_child(_result)
	var close_button := Button.new()
	close_button.text = "Step away"
	UiStyle.apply_button(close_button)
	close_button.pressed.connect(close)
	vbox.add_child(close_button)


func _refresh() -> void:
	for child in _evidence.get_children():
		child.queue_free()
	var found := 0
	for id in EVIDENCE_TITLES:
		var known := LedgerMystery.has_evidence(StringName(id))
		if known:
			found += 1
		var label := UiStyle.note(("[x] " if known else "[ ] ") + String(EVIDENCE_TITLES[id]))
		_evidence.add_child(label)
	_result.text = "Evidence: %d / %d" % [found, EVIDENCE_TITLES.size()]
	if LedgerMystery.is_solved():
		_result.text += "\n" + LedgerMystery.OUTCOME_LINE
	for button in _buttons:
		button.disabled = not LedgerMystery.can_investigate() or LedgerMystery.is_solved()


func _propose(index: int) -> void:
	var result: Dictionary = LedgerMystery.propose(index)
	_result.text = String(result.get("text", ""))
	if bool(result.get("ok", false)):
		var item_id := StringName(result.get("reward", &""))
		if not item_id.is_empty() and is_instance_valid(_player):
			_player.call("add_item", ItemDatabase.get_item(item_id), 1)
		Events.dialogue_requested.emit(
			"The Ledger", "An impossible entry", PackedStringArray([
				String(result.get("text", "")),
			])
		)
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