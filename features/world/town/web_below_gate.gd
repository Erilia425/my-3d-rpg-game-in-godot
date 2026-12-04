class_name WebBelowGate
extends StaticBody3D
## A stone marker beside the Webbed Stair that leads down to The Web Below.
##
## It sits next to the old LairGate rather than replacing it: both descents work,
## and nothing in the existing Spider Mother lair is changed or deleted. The
## dungeon records this spot as its doorstep, so its own exit returns here.

@export_file("*.tscn") var target_scene: String = "res://features/world/cave/web_below.tscn"
@export var prompt: String = "Descend to the Web Below"


func _ready() -> void:
	collision_layer = 17
	collision_mask = 0
	add_to_group(&"interactable")

	var stone := TownParts.material(Color(0.32, 0.3, 0.31, 1), 0.98)
	var silk := TownParts.material(Color(0.85, 0.83, 0.9, 0.8), 0.9)
	TownParts.box(self, "Marker", Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.4), stone)
	TownParts.box(self, "Strand", Vector3(0, 0.95, 0.22), Vector3(0.03, 0.8, 0.03), silk)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 1.2, 0.6)
	shape.shape = box
	shape.position.y = 0.5
	add_child(shape)

	var label := Label3D.new()
	label.name = "MarkerLabel"
	label.text = "The Web Below"
	label.position = Vector3(0, 1.25, 0)
	label.font_size = 28
	label.pixel_size = 0.0028
	label.outline_size = 8
	label.modulate = Color(0.82, 0.78, 0.88, 1)
	add_child(label)


func get_interaction_text() -> String:
	return prompt


func interact(interactor: Node) -> void:
	if target_scene.is_empty() or not ResourceLoader.exists(target_scene):
		push_warning("WebBelowGate: target scene is missing")
		return
	var player := interactor as Node3D
	Game.enter_interior(target_scene, player.global_position if player != null else Vector3.ZERO)
