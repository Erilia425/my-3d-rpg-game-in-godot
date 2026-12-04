extends Button
## A menu option printed on the storybook page.
##
## The button itself is untouched gameplay-wise: it still emits `pressed` and
## keeps its node name and native text drawing. A child control draws the
## decorations - a small mushroom grows beside the option, silk threads reach
## toward the text, and an amber light travels around the border while hovered.

const STYLE := preload("res://features/ui/storybook_style.gd")

class Decor extends Control:
	var hover := 0.0
	var mushroom := 0.0
	var light := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_hover(active: bool) -> void:
		var target := 1.0 if active else 0.0
		var tween := create_tween()
		tween.tween_property(self, "hover", target, 0.24)
		tween.parallel().tween_property(self, "mushroom", target, 0.38)
		queue_redraw()

	func _process(delta: float) -> void:
		if hover > 0.01:
			light = fposmod(light + delta * 0.34, 1.0)
			queue_redraw()

	func _draw() -> void:
		if hover <= 0.01:
			return
		var middle := size.y * 0.5

		# Fine silk threads briefly join the margin to the lettering.
		for i in 3:
			var thread_y := middle - 10.0 + i * 10.0
			draw_line(
				Vector2(9.0, thread_y), Vector2(9.0 + 15.0 * hover, thread_y),
				Color(STYLE.PARCHMENT.r, STYLE.PARCHMENT.g, STYLE.PARCHMENT.b, 0.5 * hover),
				1.0
			)

		# A mushroom grows beside the selected line.
		draw_rect(
			Rect2(Vector2(20.0, middle + 1.0), Vector2(3.0, 7.0 * mushroom)),
			Color(0.83, 0.79, 0.66, 0.9 * hover), true
		)
		draw_circle(
			Vector2(21.5, middle + 1.0), 5.0 * mushroom,
			Color(STYLE.HONEY.r, STYLE.HONEY.g, STYLE.HONEY.b, 0.95 * hover)
		)

		# An amber light travels slowly along the selected border.
		draw_circle(border_point(light), 2.6, Color(1.0, 0.78, 0.4, 0.95 * hover))

	func border_point(fraction: float) -> Vector2:
		var width := size.x
		var height := size.y
		var distance := fraction * 2.0 * (width + height)
		if distance < width:
			return Vector2(distance, 1.0)
		distance -= width
		if distance < height:
			return Vector2(width - 1.0, distance)
		distance -= height
		if distance < width:
			return Vector2(width - distance, height - 1.0)
		distance -= width
		return Vector2(1.0, height - distance)


var _decor: Decor
var _connected := false


func _ready() -> void:
	setup()


## Existing menu buttons get this script after the scene is already in the
## tree, so `_ready()` is not guaranteed to run. Calling this explicitly makes
## the decoration work either way.
func setup() -> void:
	if _connected:
		return
	_connected = true
	_decor = Decor.new()
	_decor.name = "StorybookDecor"
	_decor.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_decor)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	focus_entered.connect(_on_hover.bind(true))
	focus_exited.connect(_on_hover.bind(false))


func _on_hover(active: bool) -> void:
	if is_instance_valid(_decor):
		_decor.set_hover(active)
