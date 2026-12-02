extends StaticBody3D
## The door back to Rowan's study from the old test room.
##
## It is an interactable, not an Area3D, on purpose: an area at the test room's
## spawn fired during ordinary movement (and in the smoke tests) and swapped the
## scene under the player's feet. A door the player chooses is both safer and
## clearer. `Game` already remembers the doorstep from `enter_interior()`.


func _ready() -> void:
	collision_layer = 17
	collision_mask = 0
	add_to_group(&"interactable")


func get_interaction_text() -> String:
	return "Return to Rowan's study"


func interact(_interactor: Node) -> void:
	# Be explicit: this door always returns to Rowan's study, even if a gate
	# elsewhere cleared the recorded doorstep on the way in.
	var study := "res://features/world/interiors/rooms/rowans_house.tscn"
	if Game.get_door_return().get("scene", "") == study:
		Game.exit_interior()
		return
	# Fallback when no doorstep was recorded: travel straight to the study and
	# land inside the room, clear of the front door.
	Game.set_state(Game.State.PLAYING)
	await Game.travel_to(study, Vector3(2.6, 0.2, 2.8), 0.0)
