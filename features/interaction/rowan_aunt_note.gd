class_name RowanAuntNote
extends StaticBody3D
## The note that explains how Rowan came to inherit the house.

func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var paper := TownParts.material(Color(0.82, 0.75, 0.58, 1), 0.98)
	var ink := TownParts.material(Color(0.24, 0.17, 0.1, 1), 0.9)
	TownParts.box(self, "FoldedLetter", Vector3.ZERO, Vector3(0.3, 0.025, 0.22), paper)
	var heading := Label3D.new()
	heading.name = "Heading"
	heading.text = "For Rowan"
	heading.position = Vector3(0, 0.02, 0)
	heading.font_size = 18
	heading.pixel_size = 0.0012
	heading.modulate = Color(0.18, 0.13, 0.08, 1)
	heading.outline_size = 2
	add_child(heading)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.22
	shape.shape = sphere
	add_child(shape)
	TownParts.merge_children(self)


func get_interaction_text() -> String:
	return "Read Aunt's note"


func interact(_interactor: Node) -> void:
	Events.dialogue_requested.emit(
		"Aunt's note", "Left for Rowan",
		PackedStringArray([
			"Rowan, the house is yours now. I have signed it over to you, as we agreed after my last tooth went to Corin. He says an anchor must be kept, not pretended at. I would rather you make a home here than leave every room waiting for me. The chair by the hearth can stay empty if it wants to. —Aunt"
		])
	)
