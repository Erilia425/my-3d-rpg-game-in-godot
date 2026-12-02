class_name UiStyle
extends RefCounted
## One shared look for the menus: the pause panel, Settings, Controls and the
## character screen.
##
## A static service like `UiPause` (no autoload). It only builds theme
## overrides for Controls; it never owns state or gameplay logic. Menus can
## still keep their own node names and layout — they just borrow the same
## parchment-and-gold palette from here.

const C_PANEL := Color(0.075, 0.09, 0.115, 0.97)
const C_EDGE := Color(0.42, 0.35, 0.23, 1)
const C_TITLE := Color(0.88, 0.78, 0.55, 1)
const C_ACCENT := Color(0.95, 0.82, 0.5, 1)
const C_TEXT := Color(0.9, 0.86, 0.74, 1)
const C_MUTED := Color(0.62, 0.66, 0.72, 1)
const C_BUTTON := Color(0.12, 0.14, 0.17, 0.96)
const C_BUTTON_HOVER := Color(0.19, 0.21, 0.25, 0.98)
const C_BUTTON_PRESSED := Color(0.26, 0.22, 0.15, 1)


static func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = C_PANEL
	style.border_color = C_EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 30.0
	style.content_margin_right = 30.0
	style.content_margin_top = 26.0
	style.content_margin_bottom = 26.0
	return style


static func apply_panel(panel: Control) -> void:
	panel.add_theme_stylebox_override("panel", panel_style())


static func apply_button(button: Button, accent := false) -> void:
	button.add_theme_stylebox_override("normal", _button_box(C_BUTTON, C_EDGE))
	button.add_theme_stylebox_override("hover", _button_box(C_BUTTON_HOVER, C_ACCENT))
	button.add_theme_stylebox_override("pressed", _button_box(C_BUTTON_PRESSED, C_ACCENT))
	button.add_theme_stylebox_override(
		"disabled",
		_button_box(Color(0.1, 0.11, 0.13, 0.85), Color(0.24, 0.25, 0.27, 1))
	)
	button.add_theme_color_override(
		"font_color", C_ACCENT if accent else C_TEXT
	)
	button.add_theme_color_override("font_hover_color", C_ACCENT)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", C_MUTED)
	button.add_theme_font_size_override("font_size", 17 if accent else 15)


static func apply_slider(slider: HSlider) -> void:
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color(0.04, 0.05, 0.06, 0.92)
	groove.set_corner_radius_all(4)
	groove.content_margin_top = 4.0
	groove.content_margin_bottom = 4.0
	slider.add_theme_stylebox_override("slider", groove)

	var grab := StyleBoxFlat.new()
	grab.bg_color = C_ACCENT
	grab.set_corner_radius_all(4)
	slider.add_theme_stylebox_override("grabber_area", grab)
	slider.add_theme_stylebox_override("grabber_area_highlight", grab)


static func heading(text: String, size := 24) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", C_TITLE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


static func section(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", C_ACCENT)
	return label


static func note(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", C_MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func rule() -> HSeparator:
	var line := HSeparator.new()
	var style := StyleBoxFlat.new()
	style.bg_color = C_EDGE
	style.content_margin_top = 1.0
	style.content_margin_bottom = 1.0
	line.add_theme_stylebox_override("separator", style)
	return line


static func _button_box(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style
