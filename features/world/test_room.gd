extends Node3D
## Phase 1 test room: movement, camera toggle, interaction, door, and chest.
##
## The scene is intentionally small and enclosed so third-person camera
## collision and interaction range can be tested without a full world.

func _ready() -> void:
	Game.set_state(Game.State.PLAYING)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Keep source art in place but hide scattered mushrooms that clip into the shell.
	var mushrooms := get_node_or_null("Dressing/Mushrooms") as Node3D
	if mushrooms != null:
		mushrooms.visible = false
