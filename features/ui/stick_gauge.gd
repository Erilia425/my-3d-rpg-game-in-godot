extends Control
## A small controller-stick gauge: the outer ring is full deflection, the amber
## ring is the configured deadzone, and the dot is the live right stick.
##
## It is used by the rebinding screen so a player can see the deadzone rather
## than guess at a percentage.

@export var deadzone := 0.15


func _ready() -> void:
	custom_minimum_size = Vector2(120, 120)
	set_process(true)


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var centre := size * 0.5
	var radius := minf(size.x, size.y) * 0.4 - 6.0
	if radius <= 0.0:
		return

	draw_circle(centre, radius, Color(0.07, 0.08, 0.1, 1.0))
	draw_arc(centre, radius, 0.0, TAU, 48, Color(0.35, 0.36, 0.4, 1.0), 1.5)
	draw_arc(
		centre, maxf(radius * deadzone, 2.0), 0.0, TAU, 40,
		Color(0.9, 0.7, 0.3, 1.0), 2.0
	)

	var axis := Vector2.ZERO
	if not Input.get_connected_joypads().is_empty():
		axis = Vector2(
			Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
			Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		)
	draw_circle(centre + axis * radius, 5.0, Color(0.96, 0.92, 0.75, 1.0))
