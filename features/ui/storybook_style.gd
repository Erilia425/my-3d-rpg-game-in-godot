extends RefCounted
## Storybook look for the **main menu only**.
##
## Deliberately separate from `UiStyle`: Settings, Credits, pause and Controls
## keep their existing shared palette. Nothing here is an autoload, and it owns
## no state - it only builds theme overrides and labels.

const FOREST := Color(0.149, 0.200, 0.184, 1.0)   # #26332F
const MIST := Color(0.290, 0.314, 0.341, 1.0)     # #4A5057
const HONEY := Color(0.643, 0.478, 0.286, 1.0)    # #A47A49
const PARCHMENT := Color(0.816, 0.761, 0.647, 1.0) # #D0C2A5
const BARK := Color(0.349, 0.263, 0.243, 1.0)     # #59433E
const VIOLET := Color(0.725, 0.655, 0.757, 1.0)   # #B9A7C1
const IVORY := Color(0.96, 0.93, 0.84, 1.0)


static func paper_style(alpha := 0.9) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(PARCHMENT.r, PARCHMENT.g, PARCHMENT.b, alpha)
	style.border_color = Color(HONEY.r, HONEY.g, HONEY.b, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 26.0
	style.content_margin_right = 26.0
	style.content_margin_top = 22.0
	style.content_margin_bottom = 22.0
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	style.shadow_size = 8
	return style


static func apply_panel(panel: Control, alpha := 0.9) -> void:
	panel.add_theme_stylebox_override("panel", paper_style(alpha))


static func apply_button(button: Button, prominent := false) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(PARCHMENT.r, PARCHMENT.g, PARCHMENT.b, 0.08)
	normal.border_color = Color(BARK.r, BARK.g, BARK.b, 0.5)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(3)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(HONEY.r, HONEY.g, HONEY.b, 0.16)
	hover.border_color = Color(HONEY.r, HONEY.g, HONEY.b, 0.9)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(HONEY.r, HONEY.g, HONEY.b, 0.28)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", BARK)
	button.add_theme_color_override("font_hover_color", IVORY)
	button.add_theme_color_override("font_focus_color", IVORY)
	button.add_theme_color_override("font_pressed_color", IVORY)
	button.add_theme_font_size_override("font_size", 23 if prominent else 19)


static func label(text: String, size := 15, color: Color = PARCHMENT) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return made
