extends Node3D
## The chapel bell and its rope, as a small environmental reaction.
##
## A cut rope and a silent bell before the errand; a mended rope and one distant
## ring after it. The sound is the same `bell_distant.wav` the night ambience
## uses, so the chapel is not introducing a new instrument.

const RING_FACT := &"fact.chapel_bell.rings"
const BELL_STREAM := preload("res://assets/audio/ambience/bell_distant.wav")

var _label: Label3D


func _ready() -> void:
	_build()
	if WorldState.get_fact(RING_FACT):
		_label.text = "The bell rope is mended."
		_ring()
	else:
		_label.text = "The bell rope is cut."


func _build() -> void:
	var wood := _material(Color(0.4, 0.28, 0.18, 1), 0.9)
	var iron := _material(Color(0.42, 0.4, 0.34, 1), 0.5)
	var rope := _material(Color(0.78, 0.72, 0.58, 1), 0.95)

	# Two uprights and a beam.
	for side in [-1.0, 1.0]:
		_box("Post", Vector3(side * 0.55, 1.1, 0), Vector3(0.12, 2.2, 0.12), wood)
	_box("Beam", Vector3(0, 2.15, 0), Vector3(1.3, 0.14, 0.14), wood)

	# Rope: full when mended, cut short when not.
	var mended := WorldState.get_fact(RING_FACT)
	var length := 1.05 if mended else 0.45
	_box("Rope", Vector3(0, 2.08 - length * 0.5, 0), Vector3(0.035, length, 0.035), rope)

	# The bell itself, hung under the beam.
	var bell := MeshInstance3D.new()
	bell.name = "Bell"
	var shape := CylinderMesh.new()
	shape.top_radius = 0.12
	shape.bottom_radius = 0.3
	shape.height = 0.36
	bell.mesh = shape
	bell.material_override = iron
	bell.position = Vector3(0, 1.72, 0)
	add_child(bell)

	_label = Label3D.new()
	_label.name = "BellLabel"
	_label.position = Vector3(0, 2.55, 0)
	_label.font_size = 24
	_label.pixel_size = 0.0032
	_label.outline_size = 10
	_label.modulate = Color(0.9, 0.84, 0.66, 1)
	_label.outline_modulate = Color(0.05, 0.04, 0.03, 1)
	add_child(_label)


func _ring() -> void:
	var player := AudioStreamPlayer.new()
	player.name = "BellRing"
	player.stream = BELL_STREAM
	player.volume_db = -10.0
	add_child(player)
	player.play()


func _box(node_name: String, at: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = at
	add_child(mesh)


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
