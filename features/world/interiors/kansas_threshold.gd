class_name KansasThreshold
extends StaticBody3D
## A doorway standing alone in the fog: the Kansas threshold.
##
## It is a separate phenomenon from the Hollow's own Fog Surge. The lore says
## the fog reveals a door rather than being the Hollow itself, and that the
## first descriptions spoke of a forest that did not resemble Kansas. Passing
## through is deliberately not implemented: the office studied the wrong side
## of the doorway, and the Keepers' ritual was containment, not an invitation.

@export_multiline var lines: PackedStringArray = PackedStringArray([
	"A pair of stones and a lintel, standing alone in the lavender. There is no wall on either side.",
	"The fog inside it does not move with the wind. Through the gap you can see a forest that does not resemble this one.",
	"The first keepers called the ritual containment. The office read the same instructions as a way to hold the door open. Both groups were working from the same pages.",
])


func _ready() -> void:
	collision_layer = 17
	collision_mask = 0
	add_to_group(&"interactable")
	_build()


func get_interaction_text() -> String:
	return "Look through the doorway"


func interact(_interactor: Node) -> void:
	Events.dialogue_requested.emit("The Kansas Door", "Threshold", lines)


func _build() -> void:
	var stone := TownParts.material(Color(0.46, 0.43, 0.38, 1), 0.96)
	TownParts.cylinder(self, "DoorPostL", Vector3(-0.75, 1.1, 0), 0.13, 0.16, 2.2, stone, Vector3.ZERO, 8)
	TownParts.cylinder(self, "DoorPostR", Vector3(0.75, 1.1, 0), 0.13, 0.16, 2.2, stone, Vector3.ZERO, 8)
	TownParts.box(self, "DoorLintel", Vector3(0, 2.25, 0), Vector3(1.9, 0.22, 0.3), stone)

	var haze := StandardMaterial3D.new()
	haze.albedo_color = Color(0.72, 0.74, 0.7, 0.28)
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.backface_culling = false
	TownParts.box(self, "DoorHaze", Vector3(0, 1.1, 0), Vector3(1.4, 2.1, 0.02), haze)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 2.4, 0.6)
	shape.shape = box
	shape.position.y = 1.2
	add_child(shape)
