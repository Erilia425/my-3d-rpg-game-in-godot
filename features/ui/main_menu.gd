extends Control
## Main menu: a living storybook page in front of Mycelgrove Hollow.
##
## The 3D backdrop is a separate, lightweight scene, so the full town is never
## loaded here. Settings and Credits keep their own screens and behaviour - this
## script only changes how the menu itself is presented and adds Load Story and
## Almanac panels. Continue is enabled as soon as any save exists; New Story
## opens the character screen first so Rowan's lore stays intact.

const CHARACTER_CREATION_SCRIPT := preload("res://features/ui/character_creation.gd")
const CREDITS_SCRIPT := preload("res://features/ui/credits_screen.gd")
const MENU_VILLAGE_SCENE := preload("res://scenes/menu_village.tscn")
const STORYBOOK_SCRIPT := preload("res://features/ui/storybook_button.gd")
const STORYBOOK_STYLE := preload("res://features/ui/storybook_style.gd")
const SAVE_SLOTS := 6

@onready var continue_button: Button = %ContinueButton
@onready var settings_panel: Control = %SettingsPanel
@onready var main_buttons: Control = %MainButtons
@onready var master_slider: HSlider = %MasterSlider
@onready var master_value: Label = %MasterValue
@onready var fullscreen_check: CheckBox = %FullscreenCheck

var _character_creation: Control
var _credits: Control
var _world: Node3D
var _almanac_panel: Control
var _load_panel: Control


func _ready() -> void:
	Game.set_state(Game.State.MAIN_MENU)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# A fixed cinematic view of the village, built from a few dozen billboards.
	# It is a sibling of the UI, so every Control still draws in front of it.
	_world = MENU_VILLAGE_SCENE.instantiate() as Node3D
	_world.name = "MenuVillage"
	add_child(_world)

	# Built in code so the shipped menu scene and all its unique names stay
	# untouched. It is a child of this full-rect Control, so it covers the menu.
	_character_creation = CHARACTER_CREATION_SCRIPT.new()
	_character_creation.name = "CharacterCreation"
	add_child(_character_creation)
	_character_creation.setup(main_buttons)

	# Credits is also built in code: the shipped scene keeps its layout and
	# unique names, and the panel can be opened from the menu from day one.
	_credits = CREDITS_SCRIPT.new()
	_credits.name = "Credits"
	add_child(_credits)
	_credits.setup(%SettingsButton)
	if _credits.has_signal("closed"):
		_credits.connect("closed", Callable(self, "_on_credits_closed"))

	_build_credits_button()
	_build_storybook_buttons()
	_build_paper()
	_build_tagline()
	_build_almanac_panel()
	_build_load_panel()
	_apply_shared_style()
	_apply_storybook_style()
	_apply_texts()
	_build_language_row()

	%NewGameButton.pressed.connect(_on_new_game_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	%SettingsButton.pressed.connect(_on_settings_pressed)
	%QuitButton.pressed.connect(_on_quit_pressed)
	%SettingsBackButton.pressed.connect(_on_settings_back_pressed)
	UiSounds.attach(self)
	master_slider.value_changed.connect(_on_master_volume_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)

	continue_button.disabled = not Game.has_any_save()
	continue_button.tooltip_text = (
		"No save found. Start a New Game and save from the pause menu (Esc)."
		if continue_button.disabled
		else "Load the most recent save or autosave."
	)

	settings_panel.visible = false
	main_buttons.visible = true
	_refresh_settings_controls()
	%NewGameButton.grab_focus()


## Keeps the menu, the pause panel, Controls and character creation on the
## same palette. The scene keeps its layout and unique names; only theme
## overrides are added here.
func _apply_shared_style() -> void:
	UiStyle.apply_panel(settings_panel)
	for label in [
		settings_panel.get_node_or_null("Margin/VBox/SettingsTitle") as Label,
		main_buttons.get_node_or_null("Title") as Label,
	]:
		if label != null:
			label.add_theme_color_override("font_color", UiStyle.C_TITLE)
	UiStyle.apply_button(%NewGameButton, true)
	UiStyle.apply_button(%ContinueButton, true)
	UiStyle.apply_button(%SettingsButton)
	var credits_button := main_buttons.get_node_or_null("CreditsButton") as Button
	if credits_button != null:
		UiStyle.apply_button(credits_button)
	UiStyle.apply_button(%QuitButton)
	UiStyle.apply_button(%SettingsBackButton)
	UiStyle.apply_slider(master_slider)
	var hint := settings_panel.get_node_or_null("Margin/VBox/Hint") as Label
	if hint != null:
		hint.add_theme_color_override("font_color", UiStyle.C_MUTED)


func _menu_buttons() -> Array[Button]:
	var found: Array[Button] = []
	for child in main_buttons.get_children():
		var button := child as Button
		if button != null:
			found.append(button)
	return found


## Only the main menu gets this look. SettingsPanel keeps UiStyle so its test
## and the shared menus are unchanged.
func _apply_storybook_style() -> void:
	var buttons := _menu_buttons()
	for button in buttons:
		button.set_script(STORYBOOK_SCRIPT)
		button.call("setup")
		STORYBOOK_STYLE.apply_button(button)

	# Continue Story leads once there is something to continue; before that,
	# New Story takes its place.
	var prominent: Button = continue_button if not continue_button.disabled else %NewGameButton
	STORYBOOK_STYLE.apply_button(prominent, true)
	if prominent == continue_button:
		main_buttons.move_child(continue_button, 0)
		main_buttons.move_child(%NewGameButton, 1)

	var title := main_buttons.get_node_or_null("Title") as Label
	if title != null:
		title.add_theme_font_size_override("font_size", 46)
		title.add_theme_color_override("font_color", STORYBOOK_STYLE.PARCHMENT)
	var subtitle := main_buttons.get_node_or_null("Subtitle") as Label
	if subtitle != null:
		subtitle.add_theme_font_size_override("font_size", 14)
		subtitle.add_theme_color_override("font_color", STORYBOOK_STYLE.VIOLET)
	var spacer := main_buttons.get_node_or_null("Spacer") as Control
	if spacer != null:
		spacer.custom_minimum_size = Vector2(0.0, 12.0)


func _make_storybook_button(button_name: String, text_key: StringName, action: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.custom_minimum_size = Vector2(360.0, 48.0)
	button.set_script(STORYBOOK_SCRIPT)
	button.call("setup")
	button.text = LocaleText.get_text(text_key)
	button.pressed.connect(action)
	return button


func _build_storybook_buttons() -> void:
	var load_story := _make_storybook_button(
		"LoadStoryButton", &"menu.load_story", _on_load_story_pressed
	)
	main_buttons.add_child(load_story)
	main_buttons.move_child(load_story, continue_button.get_index() + 1)
	var almanac := _make_storybook_button(
		"AlmanacButton", &"menu.almanac", _on_almanac_pressed
	)
	main_buttons.add_child(almanac)
	main_buttons.move_child(almanac, load_story.get_index() + 1)


## The parchment sits behind MainButtons inside the same CenterContainer.
func _build_paper() -> void:
	var center := get_node_or_null("Center") as CenterContainer
	if center == null:
		return
	var paper := PanelContainer.new()
	paper.name = "StoryPaper"
	paper.custom_minimum_size = Vector2(480.0, 620.0)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	STORYBOOK_STYLE.apply_panel(paper, 0.86)
	center.add_child(paper)
	center.move_child(paper, 0)


func _build_tagline() -> void:
	var tagline := STORYBOOK_STYLE.label("", 14, STORYBOOK_STYLE.VIOLET)
	tagline.name = "TaglineLabel"
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tagline.offset_left = 180.0
	tagline.offset_right = -180.0
	tagline.offset_top = -52.0
	tagline.offset_bottom = -18.0
	tagline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tagline)


## Added before UiSounds.attach so the button gets the shared click sound, and
## placed just above Quit so the menu order reads New / Continue / Settings /
## Credits / Quit.
func _build_credits_button() -> void:
	var button := Button.new()
	button.name = "CreditsButton"
	button.custom_minimum_size = Vector2(360, 52)
	button.add_theme_font_size_override("font_size", 20)
	button.text = LocaleText.get_text(&"menu.credits")
	button.pressed.connect(_on_credits_pressed)
	main_buttons.add_child(button)
	main_buttons.move_child(button, %QuitButton.get_index())


func _on_credits_pressed() -> void:
	UiSounds.play(&"confirm")
	main_buttons.visible = false
	_credits.call("open")


## Without this the Credits panel hides the menu buttons and never brings them
## back, leaving an empty screen after Back or Esc.
func _on_credits_closed() -> void:
	main_buttons.visible = true
	var credits_button := main_buttons.get_node_or_null("CreditsButton") as Button
	if credits_button != null:
		credits_button.grab_focus()


## Menu text comes from LocaleText. The scene keeps its English text so the
## editor stays readable; these overrides make the runtime language authoritative.
func _apply_texts() -> void:
	%NewGameButton.text = LocaleText.get_text(&"menu.new_game")
	continue_button.text = LocaleText.get_text(&"menu.continue")
	%SettingsButton.text = LocaleText.get_text(&"menu.settings")
	%QuitButton.text = LocaleText.get_text(&"menu.quit")
	%SettingsBackButton.text = LocaleText.get_text(&"menu.back")
	var load_story := main_buttons.get_node_or_null("LoadStoryButton") as Button
	if load_story != null:
		load_story.text = LocaleText.get_text(&"menu.load_story")
	var almanac := main_buttons.get_node_or_null("AlmanacButton") as Button
	if almanac != null:
		almanac.text = LocaleText.get_text(&"menu.almanac")
	var tagline := get_node_or_null("TaglineLabel") as Label
	if tagline != null:
		tagline.text = LocaleText.get_text(&"menu.tagline")

	var title := main_buttons.get_node_or_null("Title") as Label
	if title != null:
		title.text = LocaleText.get_text(&"menu.title")
	var subtitle := main_buttons.get_node_or_null("Subtitle") as Label
	if subtitle != null:
		subtitle.text = LocaleText.get_text(&"menu.subtitle")
	var settings_title := settings_panel.get_node_or_null("Margin/VBox/SettingsTitle") as Label
	if settings_title != null:
		settings_title.text = LocaleText.get_text(&"settings.title")
	var volume_label := settings_panel.get_node_or_null("Margin/VBox/VolumeLabel") as Label
	if volume_label != null:
		volume_label.text = LocaleText.get_text(&"settings.master")
	var fullscreen := settings_panel.get_node_or_null("Margin/VBox/FullscreenCheck") as CheckBox
	if fullscreen != null:
		fullscreen.text = LocaleText.get_text(&"settings.fullscreen")
	var hint := settings_panel.get_node_or_null("Margin/VBox/Hint") as Label
	if hint != null:
		hint.text = LocaleText.get_text(&"settings.hint")
	var version := get_node_or_null("VersionLabel") as Label
	if version != null:
		version.text = LocaleText.get_text(&"menu.version")


func _make_menu_panel(panel_name: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = panel_name
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -280.0
	panel.offset_top = -230.0
	panel.offset_right = 280.0
	panel.offset_bottom = 230.0
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	STORYBOOK_STYLE.apply_panel(panel)
	add_child(panel)
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)
	return panel


func _panel_back_button(panel: PanelContainer, button_name: String) -> Button:
	var back := Button.new()
	back.name = button_name
	back.text = LocaleText.get_text(&"menu.back")
	back.custom_minimum_size = Vector2(140.0, 42.0)
	STORYBOOK_STYLE.apply_button(back)
	back.pressed.connect(_close_storybook_panel)
	panel.get_node("Margin/VBox").add_child(back)
	return back


## A read-only window onto what Rowan has learned. It uses the same service as
## the in-game Field Notes tab, but never changes a save.
func _build_almanac_panel() -> void:
	var panel := _make_menu_panel("AlmanacPanel")
	var vbox := panel.get_node("Margin/VBox") as VBoxContainer
	var heading := STORYBOOK_STYLE.label("The Hollow Almanac", 26, STORYBOOK_STYLE.HONEY)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.name = "ScrollContainer"
	scroll.custom_minimum_size = Vector2(480.0, 310.0)
	vbox.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "AlmanacList"
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for section in HollowAlmanac.sections():
		list.add_child(STORYBOOK_STYLE.label(String(section["title"]), 18, STORYBOOK_STYLE.PARCHMENT))
		list.add_child(STORYBOOK_STYLE.label(String(section["text"]), 14, STORYBOOK_STYLE.VIOLET))
		list.add_child(STORYBOOK_STYLE.label(String(section["note"]), 13, STORYBOOK_STYLE.MIST))
	vbox.add_child(STORYBOOK_STYLE.label(
		"Recent observation: " + HollowAlmanac.recent_observation(), 13, STORYBOOK_STYLE.IVORY
	))
	_panel_back_button(panel, "AlmanacBackButton")
	_almanac_panel = panel


func _build_load_panel() -> void:
	var panel := _make_menu_panel("LoadStoryPanel")
	var vbox := panel.get_node("Margin/VBox") as VBoxContainer
	var heading := STORYBOOK_STYLE.label("Load Story", 26, STORYBOOK_STYLE.HONEY)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.name = "ScrollContainer"
	scroll.custom_minimum_size = Vector2(480.0, 310.0)
	vbox.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "SlotList"
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for slot in SAVE_SLOTS:
		if SaveManager.get_saved_at(slot).is_empty():
			continue
		var data := SaveManager.read_slot(slot)
		var world: Dictionary = data.get("world", {})
		var clock: Dictionary = world.get("time", {})
		var day := int(clock.get("day", 1))
		var hour := float(clock.get("hour", 8.0))
		var button := Button.new()
		button.name = "SlotButton%d" % slot
		button.text = "Slot %d  ·  Day %d, %02d:%02d" % [
			slot, day, int(hour), int(fposmod(hour, 1.0) * 60.0)
		]
		STORYBOOK_STYLE.apply_button(button)
		button.pressed.connect(_on_slot_chosen.bind(slot))
		list.add_child(button)
	if list.get_child_count() == 0:
		list.add_child(STORYBOOK_STYLE.label(
			"No stories have been left behind yet.", 15, STORYBOOK_STYLE.VIOLET
		))
	_panel_back_button(panel, "LoadBackButton")
	_load_panel = panel


func _on_almanac_pressed() -> void:
	UiSounds.play(&"confirm")
	main_buttons.visible = false
	_almanac_panel.visible = true
	var back := _almanac_panel.get_node_or_null("Margin/VBox/AlmanacBackButton") as Button
	if back != null:
		back.grab_focus()


func _on_load_story_pressed() -> void:
	UiSounds.play(&"confirm")
	main_buttons.visible = false
	_load_panel.visible = true
	var back := _load_panel.get_node_or_null("Margin/VBox/LoadBackButton") as Button
	if back != null:
		back.grab_focus()


func _close_storybook_panel() -> void:
	UiSounds.play(&"back")
	_almanac_panel.visible = false
	_load_panel.visible = false
	main_buttons.visible = true
	%SettingsButton.grab_focus()


func _on_slot_chosen(slot: int) -> void:
	UiSounds.play(&"confirm")
	Game.load_game(slot)


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _almanac_panel != null and _almanac_panel.visible:
		_close_storybook_panel()
		get_viewport().set_input_as_handled()
	elif _load_panel != null and _load_panel.visible:
		_close_storybook_panel()
		get_viewport().set_input_as_handled()


## One OptionButton is enough for now: English is the only language shipped.
## Adding another language means adding a dictionary to LocaleText and one item
## here — no menu layout change.
func _build_language_row() -> void:
	var vbox := settings_panel.get_node_or_null("Margin/VBox") as VBoxContainer
	if vbox == null:
		return
	var hint := settings_panel.get_node_or_null("Margin/VBox/Hint") as Control
	var index := hint.get_index() if hint != null else vbox.get_child_count()

	var row := HBoxContainer.new()
	row.name = "LanguageRow"
	row.add_theme_constant_override("separation", 12)
	var label := Label.new()
	label.text = LocaleText.get_text(&"settings.language")
	label.custom_minimum_size = Vector2(120.0, 0.0)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", UiStyle.C_TEXT)
	row.add_child(label)
	var option := OptionButton.new()
	option.name = "LanguageOption"
	UiStyle.apply_button(option)
	option.custom_minimum_size = Vector2(200.0, 36.0)
	for language in LocaleText.get_languages():
		option.add_item(language)
	option.selected = maxi(0, LocaleText.get_languages().find(LocaleText.get_language()))
	option.item_selected.connect(_on_language_selected)
	row.add_child(option)
	vbox.add_child(row)
	vbox.move_child(row, index)

	var note := UiStyle.note(LocaleText.get_text(&"settings.only_english"))
	note.name = "LanguageNote"
	vbox.add_child(note)
	vbox.move_child(note, index + 1)


func _on_language_selected(index: int) -> void:
	var languages := LocaleText.get_languages()
	if index < 0 or index >= languages.size():
		return
	Settings.set_setting(&"locale/language", languages[index])
	Settings.save_settings()
	LocaleText.set_language(languages[index])
	_apply_texts()


func _refresh_settings_controls() -> void:
	var volume := float(Settings.get_setting("audio/master_volume", 0.8))
	master_slider.value = volume * 100.0
	master_value.text = "%d%%" % roundi(master_slider.value)
	fullscreen_check.button_pressed = bool(Settings.get_setting("display/fullscreen", false))


func _on_new_game_pressed() -> void:
	main_buttons.visible = false
	_character_creation.open()


func _on_continue_pressed() -> void:
	Game.continue_game()


func _on_settings_pressed() -> void:
	main_buttons.visible = false
	settings_panel.visible = true
	master_slider.grab_focus()


func _on_settings_back_pressed() -> void:
	settings_panel.visible = false
	main_buttons.visible = true
	%SettingsButton.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_master_volume_changed(value: float) -> void:
	master_value.text = "%d%%" % roundi(value)
	Settings.set_setting("audio/master_volume", value / 100.0)
	Settings.apply_all()
	Settings.save_settings()


func _on_fullscreen_toggled(toggled_on: bool) -> void:
	Settings.set_setting("display/fullscreen", toggled_on)
	Settings.apply_all()
	Settings.save_settings()
