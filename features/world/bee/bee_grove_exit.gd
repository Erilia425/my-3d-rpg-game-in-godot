class_name BeeGroveExit
extends StaticBody3D
## A visible way home from the flowering groves. The area gate also works, but
## players in first person could not find it, so there is an E prompt here.


func _ready() -> void:
	collision_layer = 17
	collision_mask = 0
	add_to_group(&"interactable")

	var stone := TownParts.material(Color(0.42, 0.38, 0.32, 1), 0.98)
	TownParts.box(self, "SignPost", Vector3(0, 0.7, 0), Vector3(0.18, 1.4, 0.18), stone)
	TownParts.box(self, "SignBoard", Vector3(0, 1.3, 0), Vector3(1.5, 0.5, 0.12), stone)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 1.8, 0.5)
	shape.shape = box
	shape.position.y = 0.9
	add_child(shape)

	var label := Label3D.new()
	label.name = "ExitLabel"
	label.text = "Back to the Hollow"
	label.position = Vector3(0, 1.35, -0.1)
	label.font_size = 22
	label.pixel_size = 0.0028
	label.outline_size = 8
	add_child(label)

	var glow := OmniLight3D.new()
	glow.name = "ExitLight"
	glow.position = Vector3(0, 1.6, 0)
	glow.light_color = Color(1.0, 0.78, 0.44)
	glow.light_energy = 0.8
	glow.omni_range = 4.0
	glow.shadow_enabled = false
	add_child(glow)


func get_interaction_text() -> String:
	return "Return to town"


func interact(_interactor: Node) -> void:
	Game.exit_interior()
