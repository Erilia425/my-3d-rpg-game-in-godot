extends Node3D
## A stone slab in the chapel floor. It is closed until the bell rope is mended,
## then it slides back and a stair down to the undercroft appears.
##
## The node lives in `chapel.tscn` at the north-east corner. Like every other
## reward gate, it polls the world fact rather than trusting one frame, because
## `WorldState` can be applied after the scene has loaded.

const CRYPT_SCENE := "res://features/world/interiors/rooms/chapel_crypt.tscn"
const OPEN_FACT := &"fact.chapel_crypt.open"
const POLL_SECONDS := 0.5

var _gate: AreaGate = null
var _slab: StaticBody3D = null
var _poll := 0.0


func _ready() -> void:
	_build_slab()
	set_process(true)


func _build_slab() -> void:
	_slab = StaticBody3D.new()
	_slab.name = "CryptSlab"
	_slab.collision_layer = 17
	_slab.collision_mask = 0
	_slab.position = Vector3(0, 0.08, 0)

	var mesh := MeshInstance3D.new()
	mesh.name = "SlabTop"
	var box := BoxMesh.new()
	box.size = Vector3(2.4, 0.16, 3.0)
	mesh.mesh = box
	mesh.material_override = _material(Color(0.33, 0.31, 0.34, 1), 0.98)
	_slab.add_child(mesh)

	var ring := MeshInstance3D.new()
	ring.name = "SlabRing"
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 0.34
	ring_mesh.bottom_radius = 0.34
	ring_mesh.height = 0.04
	ring.mesh = ring_mesh
	ring.material_override = _material(Color(0.5, 0.44, 0.34, 1), 0.7)
	ring.position = Vector3(0, 0.1, 0)
	_slab.add_child(ring)

	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(2.4, 0.2, 3.0)
	shape.shape = box_shape
	_slab.add_child(shape)
	add_child(_slab)


func _process(delta: float) -> void:
	if _gate != null:
		return
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = POLL_SECONDS
	if WorldState.get_fact(OPEN_FACT):
		_open()


func _open() -> void:
	if _slab != null:
		_slab.queue_free()
		_slab = null

	var stone := _material(Color(0.3, 0.28, 0.31, 1), 0.98)
	for i in 3:
		var step := MeshInstance3D.new()
		step.name = "CryptStep%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(2.0 - float(i) * 0.1, 0.18, 0.5)
		step.mesh = box
		step.material_override = stone
		step.position = Vector3(0, 0.09 + float(i) * 0.02, -0.8 + float(i) * 0.45)
		add_child(step)

	var light := OmniLight3D.new()
	light.name = "CryptLight"
	light.position = Vector3(0, 1.1, 0)
	light.light_color = Color(1.0, 0.82, 0.5, 1)
	light.light_energy = 1.1
	light.omni_range = 5.0
	light.shadow_enabled = false
	add_child(light)

	_gate = AreaGate.new()
	_gate.name = "CryptGate"
	_gate.target_scene = CRYPT_SCENE
	_gate.interior = true
	_gate.position = Vector3(0, 1.1, 0)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 2.2, 1.6)
	shape.shape = box
	_gate.add_child(shape)
	add_child(_gate)

	Events.notification_requested.emit("The slab gives way to a stair beneath the altar.")


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
