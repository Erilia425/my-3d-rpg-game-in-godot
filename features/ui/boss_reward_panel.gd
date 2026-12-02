extends Control
## A boss reward summary: one card that names what the ending gave, so the
## player does not have to reconstruct it from four toasts.
##
## Built in code and added by the HUD, like the boss bar, so `hud.tscn` keeps its
## shipped layout. It never owns reward state: `BossRewards` announces the ids
## and this reads the definition.
##
## It does not block the player and does not pause the game. It fades out after
## a few seconds, and E or Esc closes it early.

const SHOW_SECONDS := 9.0

var _title: Label
var _outcome: Label
var _body: Label
var _hint: Label
var _timer: Timer
var _shown_title := ""
var _shown_outcome := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -270.0
	offset_right = 270.0
	offset_top = -150.0
	offset_bottom = 150.0

	_build()
	visible = false
	Events.boss_rewarded.connect(_on_rewarded)


func _build() -> void:
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.06, 0.045, 0.92)
	style.border_color = Color(0.66, 0.82, 0.48, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)

	_title = Label.new()
	_title.name = "RewardTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", Color(0.97, 0.94, 0.8, 1))
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_title.add_theme_constant_override("shadow_offset_y", 2)
	column.add_child(_title)

	_outcome = Label.new()
	_outcome.name = "OutcomeLine"
	_outcome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_outcome.add_theme_font_size_override("font_size", 16)
	_outcome.add_theme_color_override("font_color", Color(0.92, 0.78, 0.48, 1))
	column.add_child(_outcome)

	_body = Label.new()
	_body.name = "RewardBody"
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 15)
	_body.add_theme_color_override("font_color", Color(0.86, 0.9, 0.8, 1))
	column.add_child(_body)

	_hint = Label.new()
	_hint.name = "RewardHint"
	_hint.text = "E closes this"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.add_theme_color_override("font_color", Color(0.68, 0.74, 0.6, 1))
	column.add_child(_hint)

	_timer = Timer.new()
	_timer.name = "HideTimer"
	_timer.one_shot = true
	_timer.wait_time = SHOW_SECONDS
	_timer.timeout.connect(hide)
	add_child(_timer)


func _on_rewarded(boss_id: StringName, outcome_id: StringName) -> void:
	var reward := BossRewards.get_reward(boss_id, outcome_id)
	if reward == null:
		return

	_shown_title = LocaleText.translate(reward.title)
	_shown_outcome = LocaleText.translate(reward.outcome_line)
	_title.text = _shown_title
	_outcome.text = _shown_outcome
	_body.text = _summary(reward)
	visible = true
	_timer.start(SHOW_SECONDS)


## The card's own writing. Order matters: what happened, what you carry, what
## you can now do.
func _summary(reward: BossRewardData) -> String:
	var parts: PackedStringArray = []

	if not reward.summary.is_empty():
		parts.append(LocaleText.translate(reward.summary))

	var item_names: PackedStringArray = []
	for index in reward.items.size():
		var data := ItemDatabase.get_item(reward.items[index])
		if data != null:
			item_names.append(data.display_name)
	if not item_names.is_empty():
		parts.append("Carried: " + ", ".join(item_names))

	var abilities: PackedStringArray = []
	for ability in reward.abilities:
		abilities.append(String(ability).capitalize().replace("_", " "))
	if not abilities.is_empty():
		parts.append("New sense: " + ", ".join(abilities))

	var recipes: PackedStringArray = []
	for id in reward.recipes:
		var recipe := RecipeDatabase.get_recipe(id)
		if recipe != null:
			recipes.append(recipe.display_name)
	if not recipes.is_empty():
		parts.append("New recipe: " + ", ".join(recipes))

	return "\n\n".join(parts)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()


## Used by tests.
func get_shown_title() -> String:
	return _shown_title


func get_shown_outcome() -> String:
	return _shown_outcome
