extends Node
## Localization scaffolding smoke test.
##
##   godot --headless --path . tests/localization_smoke.tscn
##
## English is the source and the only shipped language. This checks the table,
## the setting, and that the menus actually read their text from it.

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	_check_table()
	_check_setting()
	await _check_menus()
	await _check_source_translation()

	if _failures.is_empty():
		print("LOCALIZATION_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("LOCALIZATION_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_table() -> void:
	_check(LocaleText.get_language() == "English", "the default language is English")
	_check(LocaleText.get_languages().size() == 1, "only English ships so far")
	_check(LocaleText.has_key(&"menu.new_game"), "the menu keys are in the table")
	_check(
		LocaleText.get_text(&"menu.new_game") == "New Story",
		"a known key returns its English text"
	)
	_check(
		LocaleText.get_text(&"not.a.key", "fallback") == "fallback",
		"an unknown key returns the caller's fallback"
	)
	_check(
		LocaleText.get_text(&"not.a.key") == "not.a.key",
		"a key with no fallback stays loud"
	)
	LocaleText.set_language("Klingon")
	_check(LocaleText.get_language() == "English", "an unknown language falls back to English")


func _check_setting() -> void:
	_check(
		Settings.DEFAULTS.has("locale/language"),
		"language has a persisted setting"
	)
	Settings.set_setting(&"locale/language", "English")
	Settings.apply_all()
	_check(LocaleText.get_language() == "English", "applying settings selects the language")


func _check_menus() -> void:
	var menu_packed := load("res://scenes/main_menu.tscn") as PackedScene
	var menu := menu_packed.instantiate() as Control
	add_child(menu)
	await get_tree().process_frame

	var new_game := menu.get_node_or_null("Center/MainButtons/NewGameButton") as Button
	_check(new_game != null and new_game.text == "New Story", "New Game reads its text from the table")
	var settings_title := menu.get_node_or_null("SettingsPanel/Margin/VBox/SettingsTitle") as Label
	_check(
		settings_title != null and settings_title.text == "Settings",
		"the Settings title reads its text from the table"
	)
	var option := menu.get_node_or_null("SettingsPanel/Margin/VBox/LanguageRow/LanguageOption") as OptionButton
	_check(option != null, "Settings has a language row")
	if option != null:
		_check(option.item_count == 1, "the language row offers English only")
		_check(option.get_item_text(0) == "English", "the language row names English")

	var creation := menu.get_node_or_null("CharacterCreation") as Control
	_check(creation != null, "the main menu carries the character screen")
	if creation != null:
		creation.call("open")
		await get_tree().process_frame
		_check(_find_button(creation, "Rowan") != null, "a look swatch uses the table")
		_check(_find_button(creation, "Begin") != null, "the Begin button uses the table")
		creation.call("close")

	menu.queue_free()
	await get_tree().process_frame

	var pause_packed := load("res://features/ui/pause_menu.tscn") as PackedScene
	var pause := pause_packed.instantiate() as CanvasLayer
	add_child(pause)
	await get_tree().process_frame
	var resume := pause.get_node_or_null(
		"PauseRoot/Center/Panel/Margin/VBox/ResumeButton"
	) as Button
	_check(resume != null and resume.text == "Resume", "Resume reads its text from the table")
	var heading := pause.get_node_or_null(
		"PauseRoot/Center/Panel/Margin/VBox/SoundHeading"
	) as Label
	_check(heading != null and heading.text == "Sound", "the Sound heading uses the table")
	pause.queue_free()
	await get_tree().process_frame


## All dialogue, toasts and quest/lore prose pass through LocaleText.translate.
## Installing a temporary table proves those routes really use it.
func _check_source_translation() -> void:
	var quest_title := QuestLog.get_title(QuestLog.SPOREBREAD)
	var sample_line := "A test line from a villager."
	var sample_toast := "A test toast."
	LocaleText.install_source_table("English", {
		quest_title: "ZZ_QUEST",
		sample_line: "ZZ_LINE",
		sample_toast: "ZZ_TOAST",
	})

	_check(
		QuestLog.get_title(QuestLog.SPOREBREAD) == "ZZ_QUEST",
		"quest titles pass through the text table"
	)
	_check(
		LocaleText.translate("not in the table") == "not in the table",
		"untranslated strings pass through unchanged"
	)

	var dialogue_packed := load("res://features/dialogue/dialogue_window.tscn") as PackedScene
	var window := dialogue_packed.instantiate() as Control
	add_child(window)
	await get_tree().process_frame
	Events.dialogue_requested.emit("Tester", "", PackedStringArray([sample_line]))
	await get_tree().process_frame
	_check(
		_has_label_text(window, "ZZ_LINE"),
		"dialogue lines pass through the text table"
	)
	window.queue_free()
	await get_tree().process_frame

	var room_packed := load("res://scenes/test_room.tscn") as PackedScene
	var room := room_packed.instantiate() as Node3D
	add_child(room)
	await get_tree().process_frame
	Events.notification_requested.emit(sample_toast)
	await get_tree().process_frame
	var toast := room.get_node_or_null("HUD/ToastLabel") as Label
	_check(
		toast != null and toast.text == "ZZ_TOAST",
		"toasts pass through the text table"
	)
	room.queue_free()
	await get_tree().process_frame

	LocaleText.install_source_table("English", {})
	_check(
		QuestLog.get_title(QuestLog.SPOREBREAD) == quest_title,
		"the source table can be cleared again"
	)


func _has_label_text(root: Node, text: String) -> bool:
	if root is Label and (root as Label).text == text:
		return true
	for child in root.get_children():
		if _has_label_text(child, text):
			return true
	return false


func _find_button(root: Node, text: String) -> Button:
	if root is Button and (root as Button).text == text:
		return root as Button
	for child in root.get_children():
		var found := _find_button(child, text)
		if found != null:
			return found
	return null


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
