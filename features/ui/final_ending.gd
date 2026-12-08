extends Control
## Canonical Spider Mother Final Choice + actual shipped ending + rewards.
## No new outcome, artifact, NPC, recipient, reward, or lore branch is added.

const CREDITS_SCRIPT := preload("res://features/ui/credits_screen.gd")
const FINAL_ENDING_FLAG := &"final_ending.reached"

const FINAL_CHOICE_SOURCE := [
	"One day, the web will be full. No space left. No moments forgotten. No spiders small enough to ignore. Then she must choose:",
	"",
	"Eat them all",
	"Become whole. Become unbearable. Collapse under the weight of a life fully remembered.",
	"",
	"Refuse forever",
	"Let herself dissolve into silk and motherhood. Become a hive. Forget her name entirely.",
	"",
	"Release them (the forbidden path)",
	"Let her memories live on without her. Break the ledger. Become nobody. The forest is watching. The Guest is not. This is not its kind of hunger.",
]

var _credits: Control
var _menu_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	QuestLog.set_flag(FINAL_ENDING_FLAG)
	if Game.state == Game.State.PLAYING:
		Game.set_state(Game.State.PAUSED)
	_build()
	Game.autosave()


func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var background := ColorRect.new()
	background.name = "Background"
	background.color = Color(0.035, 0.03, 0.04, 1.0)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.name = "FinalEndingPanel"
	panel.custom_minimum_size = Vector2(820, 620)
	center.add_child(panel)
	UiStyle.apply_panel(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var title := UiStyle.heading(LocaleText.translate("The Final Choice"), 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var source_label := UiStyle.note(
		LocaleText.translate("The Spider Mother • Canonical Final Choice")
	)
	source_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(source_label)
	vbox.add_child(UiStyle.rule())

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 330)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var body := RichTextLabel.new()
	body.name = "FinalEndingText"
	body.bbcode_enabled = false
	body.fit_content = true
	body.scroll_active = false
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.text = _ending_text()
	body.add_theme_color_override("default_color", UiStyle.C_TEXT)
	body.add_theme_font_size_override("normal_font_size", 17)
	scroll.add_child(body)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(buttons)

	var credits_button := Button.new()
	credits_button.name = "CreditsButton"
	credits_button.text = LocaleText.translate("Credits")
	credits_button.custom_minimum_size = Vector2(150, 44)
	UiStyle.apply_button(credits_button)
	credits_button.pressed.connect(_open_credits)
	buttons.add_child(credits_button)

	_menu_button = Button.new()
	_menu_button.name = "ReturnToMenuButton"
	_menu_button.text = LocaleText.translate("Return to Menu")
	_menu_button.custom_minimum_size = Vector2(180, 44)
	UiStyle.apply_button(_menu_button)
	_menu_button.pressed.connect(_return_to_menu)
	buttons.add_child(_menu_button)

	_credits = CREDITS_SCRIPT.new()
	_credits.name = "Credits"
	add_child(_credits)
	_credits.call("setup", _menu_button)


func _ending_text() -> String:
	var outcome := CaveHunt.get_outcome()
	var reward: BossRewardData = BossRewards.get_reward(BossRewards.SPIDER_MOTHER, outcome)

	var lines := PackedStringArray(FINAL_CHOICE_SOURCE)
	lines.append("")
	lines.append("RECORDED SHIPPED ENDING")
	lines.append("")
	match outcome:
		CaveHunt.OUTCOME_SLAIN:
			lines.append("Slain — recorded outcome: slain.")
		CaveHunt.OUTCOME_SPARED:
			lines.append("Spared — recorded outcome: spared.")
		CaveHunt.OUTCOME_RELEASED:
			lines.append("Released — recorded outcome: released.")
		_:
			lines.append("No Spider Mother outcome recorded.")
	lines.append("")

	if reward != null:
		lines.append(reward.title)
		lines.append("")
		if not reward.outcome_line.is_empty():
			lines.append(reward.outcome_line)
			lines.append("")
		if not reward.summary.is_empty():
			lines.append(reward.summary)
			lines.append("")
		lines.append("REWARDS")
		lines.append("")
		for i in reward.items.size():
			var item_id := reward.items[i]
			var data := ItemDatabase.get_item(item_id)
			var amount := reward.item_amounts[i] if i < reward.item_amounts.size() else 1
			var name := String(item_id) if data == null else data.display_name
			lines.append("• %s ×%d" % [name, amount])
		if reward.xp > 0:
			lines.append("• %d XP" % reward.xp)
		if reward.coins > 0:
			lines.append("• %d coins" % reward.coins)
		if not reward.discovery_id.is_empty():
			lines.append("• Discovery: %s" % DiscoveryLog.get_title(reward.discovery_id))
		if not reward.recipes.is_empty():
			lines.append("• New recipe(s): %s" % ", ".join(reward.recipes.map(func(id: StringName) -> String: return String(id))))
		if not reward.abilities.is_empty():
			lines.append("• Ability: %s" % ", ".join(reward.abilities.map(func(id: StringName) -> String: return String(id))))
	return "\n".join(lines)


func _open_credits() -> void:
	if _credits != null:
		_credits.call("open")


func _return_to_menu() -> void:
	Game.quit_to_menu()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _credits != null and bool(_credits.call("is_open")):
			_credits.call("close")
		else:
			_return_to_menu()
		get_viewport().set_input_as_handled()
