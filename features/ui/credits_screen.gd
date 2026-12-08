extends Control
## Main-menu Credits panel, built in code so the shipped menu scene and every
## `%UniqueName` in it stay untouched.
##
## Full provenance, licenses and source-only/unverified material live in
## `CREDITS.md`, shipped in `res://` and loaded by `_credits_text()`. Verified
## third-party assets are listed in `ASSET_CREDITS`; nothing is claimed as
## original solely because it ships in the repository.

## CC0 sky panoramas from Poly Haven (https://polyhaven.com/license).
## Credit is not required by CC0; it is listed here because it is useful.
const ASSET_CREDITS: Array[String] = [
	"Qwantani Dawn (Pure Sky) - Poly Haven, CC0",
	"Qwantani Night (Pure Sky) - Poly Haven, CC0",
	"Kloofendal 43d Clear (Pure Sky) - Poly Haven, CC0",
	"Kloofendal Misty Morning (Pure Sky) - Poly Haven, CC0",
	"Kloofendal Overcast (Pure Sky) - Poly Haven, CC0",
	"Fantasy Ruins Pack - Ron Kapaun / 3TD Studios, CC0",
	"Nature Kit 2.1 - Kenney, CC0",
	"Town RPG Pack - Luis Zuno (@ansimuz), CC0",
]

## Emitted after the panel hides, so the main menu can show its buttons again.
signal closed()

var _back_button: Button
var _return_focus: Control


func setup(return_focus: Control) -> void:
	_return_focus = return_focus
	_build()
	UiSounds.attach(self)
	visible = false


func _build() -> void:
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.name = "CreditsPanel"
	panel.custom_minimum_size = Vector2(760, 560)
	center.add_child(panel)
	UiStyle.apply_panel(panel)

	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_bottom", 26)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var title := UiStyle.heading(LocaleText.get_text(&"credits.title"), 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	vbox.add_child(UiStyle.rule())

	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 360)
	vbox.add_child(scroll)

	var body := RichTextLabel.new()
	body.name = "CreditsText"
	body.bbcode_enabled = false
	body.fit_content = true
	body.scroll_active = false
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_color_override("default_color", UiStyle.C_TEXT)
	body.add_theme_font_size_override("normal_font_size", 16)
	body.text = _credits_text()
	scroll.add_child(body)

	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.text = LocaleText.get_text(&"menu.back")
	_back_button.custom_minimum_size = Vector2(0, 46)
	UiStyle.apply_button(_back_button)
	_back_button.pressed.connect(close)
	vbox.add_child(_back_button)


func _credits_text() -> String:
	const CREDITS_PATH := "res://CREDITS.md"
	if FileAccess.file_exists(CREDITS_PATH):
		var file := FileAccess.open(CREDITS_PATH, FileAccess.READ)
		if file != null:
			var contents := file.get_as_text()
			if not contents.is_empty():
				return contents
	return _fallback_credits_text()


func _fallback_credits_text() -> String:
	var lines := PackedStringArray([
		"THE HOLLOW",
		"",
		"Design, code and writing",
		"Original to this project.",
		"",
		"Art",
		"Original, painted and generated in this project; companion Hollow 2D;",
		"and verified third-party assets. See CREDITS.md.",
		"",
		"Audio",
		"Synthesised and original audio; verified generated placeholders;",
		"no ripped audio. See CREDITS.md.",
		"",
		"Engine and fonts",
		"Godot 4.7.2 and its built-in fonts.",
		"",
		"Thank you",
		"To everyone who played and told us what felt wrong.",
	])
	if not ASSET_CREDITS.is_empty():
		lines.append("")
		lines.append("Additional asset credits")
		for line in ASSET_CREDITS:
			lines.append(line)
	return "\n".join(lines)


func open() -> void:
	visible = true
	if _back_button != null:
		_back_button.grab_focus()


func close() -> void:
	if not visible:
		return
	UiSounds.play(&"back")
	visible = false
	if _return_focus != null and is_instance_valid(_return_focus):
		_return_focus.grab_focus()
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return visible
