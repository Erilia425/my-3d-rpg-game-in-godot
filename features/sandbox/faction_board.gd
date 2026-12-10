class_name FactionBoard
extends StaticBody3D
## A notice board in the market that states where Rowan stands with the two
## existing powers. Flavour plus a readable summary; the perks themselves live
## in the Keepers' fine and the Hive harvest.

const WOOD := Color(0.38, 0.26, 0.15, 1)
const PAPER := Color(0.9, 0.87, 0.74, 1)


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	_build()


func get_interaction_text() -> String:
	return "Read the standing board"


func get_summary() -> String:
	return FactionLog.summary()


func interact(_interactor: Node) -> void:
	Events.dialogue_requested.emit(
		"Standing", "Market board",
		PackedStringArray([
			"The Keepers: %s." % FactionLog.keepers_word(),
			"The Hive: %s." % FactionLog.hive_word(),
			"A trusted name is cheaper to keep than a watched one.",
		])
	)


func _box(name: String, at: Vector3, size: Vector3, colour: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.85
	mesh.material = mat
	var part := MeshInstance3D.new()
	part.name = name
	part.mesh = mesh
	part.position = at
	add_child(part)


func _build() -> void:
	_box("Post", Vector3(0, 0.8, 0), Vector3(0.14, 1.6, 0.14), WOOD)
	_box("Board", Vector3(0, 1.5, 0), Vector3(1.2, 0.8, 0.08), PAPER)
	var label := Label3D.new()
	label.name = "StandingLabel"
	label.text = "Standing"
	label.font_size = 48
	label.pixel_size = 0.005
	label.position = Vector3(0, 1.5, -0.06)
	label.modulate = Color(0.18, 0.13, 0.09)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(label)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.3, 2.0, 0.25)
	var collision := CollisionShape3D.new()
	collision.name = "BoardCollision"
	collision.position = Vector3(0, 1.0, 0)
	collision.shape = shape
	add_child(collision)
