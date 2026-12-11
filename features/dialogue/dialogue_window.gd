class_name DialogueWindow
extends Control
## Storybook dialogue window for villagers.
## Optionally ends with a choice: the caller supplies choices through
## `open_dialogue_with_choices`, and the window emits `choice_selected`.
##
## Lives in the HUD, so every gameplay scene has it. A villager asks for a
## conversation through `Events.dialogue_requested`; this window shows one line
## at a time and blocks the player while it is open, like the inventory.
##
## E or Space advances; E/Space on the last line, or Esc at any time, closes.
## See AGENTS.md sections 6 and 7.

@onready var _speaker_label: Label = %SpeakerLabel
@onready var _role_label: Label = %RoleLabel
@onready var _line_label: Label = %LineLabel
@onready var _hint_label: Label = %HintLabel

signal choice_selected(id: StringName)

var _lines: PackedStringArray = PackedStringArray()
var _index := 0
var _player: PlayerController
var _choices: Array[Dictionary] = []
var _choice_box: VBoxContainer
var _awaiting_choice := false
var _choice_replies: Dictionary = {}
var _choice_speaker := ""
var _choice_role := ""


func _ready() -> void:
	add_to_group(&"dialogue_window")
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	Events.dialogue_requested.connect(_on_dialogue_requested)
	Events.game_state_changed.connect(_on_game_state_changed)

	# Controller glyphs for the two dialogue verbs. Hidden without a pad; the
	# written HintLabel below stays for keyboard and mouse.
	var hint := ControllerHint.new()
	hint.name = "ControllerHint"
	hint.set_hints([[&"interact", "Continue"], [&"ui_cancel", "Close"]])
	_hint_label.get_parent().add_child(hint)


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
		return

	if _awaiting_choice:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		advance()
		get_viewport().set_input_as_handled()


func open_dialogue(speaker: String, role: String, lines: PackedStringArray) -> void:
	if lines.is_empty():
		return
	# A second conversation replaces the first one rather than stacking two
	# soft-pauses (which would leave the world frozen after one close).
	if visible:
		close()

	# Every conversation reaches the player here, whichever NPC or lore object
	# produced it. Translating at this one point means scene-authored dialogue
	# and script-authored dialogue follow the same rules.
	var translated := PackedStringArray()
	for line in lines:
		translated.append(LocaleText.translate(line))
	_player = get_tree().get_first_node_in_group("player") as PlayerController
	_lines = translated
	_index = 0
	_speaker_label.text = LocaleText.translate(speaker)
	_role_label.text = LocaleText.translate(role)
	_role_label.visible = not role.is_empty()
	_show_line()
	UiPause.push(self)
	visible = true
	if is_instance_valid(_player):
		_player.set_ui_blocked(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Same conversation, but the last line presents buttons instead of closing.
## Each choice is a Dictionary with "text" and "id" (StringName).
func open_dialogue_with_choices(
	speaker: String, role: String, lines: PackedStringArray,
	choices: Array[Dictionary]
) -> void:
	open_dialogue(speaker, role, lines)
	_choices = choices.duplicate(true)
	_choice_role = role
	_choice_speaker = speaker
	_choice_replies.clear()
	for choice in _choices:
		_choice_replies[StringName(choice.get("id", &""))] = (
			choice.get("reply", PackedStringArray())
		)


func advance() -> void:
	if _awaiting_choice:
		return
	_index += 1
	if _index >= _lines.size():
		if _choices.is_empty():
			close()
		else:
			_show_choices()
		return
	_show_line()


func _show_choices() -> void:
	_awaiting_choice = true
	if _choice_box == null:
		_choice_box = VBoxContainer.new()
		_choice_box.name = "ChoiceBox"
		_choice_box.add_theme_constant_override("separation", 6)
		var box := %LineLabel.get_parent() as VBoxContainer
		box.add_child(_choice_box)
		box.move_child(_choice_box, %LineLabel.get_index() + 1)
	for child in _choice_box.get_children():
		child.queue_free()
	for choice in _choices:
		var button := Button.new()
		button.text = String(choice.get("text", ""))
		UiStyle.apply_button(button)
		button.pressed.connect(_on_choice.bind(StringName(choice.get("id", &""))))
		_choice_box.add_child(button)
	if _choice_box.get_child_count() > 0:
		(_choice_box.get_child(0) as Button).grab_focus()
	_hint_label.text = "Choose an answer. Esc closes without choosing."


func _on_choice(id: StringName) -> void:
	choice_selected.emit(id)
	var speaker := _choice_speaker
	var role := _choice_role
	var reply: PackedStringArray = _choice_replies.get(id, PackedStringArray())
	if String(id).begins_with("npc."):
		NpcDialogueChoices.apply(speaker, id)
	close()
	if not reply.is_empty():
		call_deferred("_open_reply", speaker, role, reply)


func _open_reply(speaker: String, role: String, reply: PackedStringArray) -> void:
	open_dialogue(speaker, role, reply)


func close() -> void:
	if not visible:
		return
	UiPause.pop()
	_choices.clear()
	_awaiting_choice = false
	if _choice_box != null:
		for child in _choice_box.get_children():
			child.queue_free()
	visible = false
	if is_instance_valid(_player):
		_player.set_ui_blocked(false)
	if Game.state == Game.State.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Events.dialogue_closed.emit()


func is_open() -> bool:
	return visible


func _show_line() -> void:
	GameplaySfx.npc_blip()
	_line_label.text = _lines[_index]

	var action := "close" if _index >= _lines.size() - 1 else "continue"
	_hint_label.text = "%d / %d      E or Space  %s      Esc  close" % [
		_index + 1, _lines.size(), action
	]


func _on_dialogue_requested(speaker: String, role: String, lines: PackedStringArray) -> void:
	# A talkable villager gets two or three answers after their ordinary lines.
	# Lore notes, wells and memory stones keep the original one-way panel.
	if _is_villager(speaker):
		open_dialogue_with_choices(
			speaker, role, lines, NpcDialogueChoices.choices_for(speaker)
		)
		return
	open_dialogue(speaker, role, lines)


func _is_villager(speaker: String) -> bool:
	for npc in get_tree().get_nodes_in_group(&"npc"):
		if npc.has_method("get") and String(npc.get("npc_name")) == speaker:
			return true
	return false


func _on_game_state_changed(_previous_state: int, current_state: int) -> void:
	if current_state != Game.State.PLAYING and visible:
		close()
