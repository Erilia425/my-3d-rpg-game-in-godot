class_name RideableHorse
extends StaticBody3D
## A hitching-post horse at the market edge. E mounts; E or jump dismounts.
## Riding hides the walking body and multiplies speed; it is transient and never
## saved, like sitting or hiding. It does not fight, and it cannot be stolen.

const COAT := Color(0.34, 0.22, 0.14, 1)
const MANE := Color(0.12, 0.09, 0.07, 1)
const SADDLE := Color(0.42, 0.2, 0.16, 1)

var _mounted := false
var _player: PlayerController = null
var _model: Node3D = null


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	_build()


func get_interaction_text() -> String:
	if _mounted:
		return ""
	return "Ride the horse"


func interact(interactor: Node) -> void:
	if _mounted or interactor == null:
		return
	var player := interactor as PlayerController
	if player == null:
		return
	_player = player
	_mounted = true
	_player.set_mounted(true)
	_model.visible = false
	collision_layer = 0
	Events.notification_requested.emit("You mount the horse. Press E or Jump to dismount.")


## Called by the input handler and by tests.
func dismount() -> void:
	if not _mounted:
		return
	_mounted = false
	if is_instance_valid(_player):
		_player.set_mounted(false)
		var side := _player.global_basis.x * 1.2
		global_position = _player.global_position + side
		rotation.y = _player.rotation.y
	_model.visible = true
	collision_layer = 16
	_player = null


func is_mounted() -> bool:
	return _mounted


func _unhandled_input(event: InputEvent) -> void:
	if not _mounted or _player == null:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"jump"):
		dismount()
		get_viewport().set_input_as_handled()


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
	_model.add_child(part)


func _build() -> void:
	_model = Node3D.new()
	_model.name = "HorseModel"
	add_child(_model)
	_box("Body", Vector3(0, 0.95, 0), Vector3(0.6, 0.55, 1.5), COAT)
	_box("Neck", Vector3(0, 1.28, -0.62), Vector3(0.34, 0.55, 0.4), COAT)
	_box("Head", Vector3(0, 1.55, -0.86), Vector3(0.3, 0.3, 0.5), COAT)
	_box("Mane", Vector3(0, 1.5, -0.58), Vector3(0.1, 0.3, 0.5), MANE)
	_box("Saddle", Vector3(0, 1.24, 0.1), Vector3(0.5, 0.12, 0.7), SADDLE)
	_box("Tail", Vector3(0, 0.98, 0.78), Vector3(0.12, 0.5, 0.12), MANE)
	for x in [-0.2, 0.2]:
		for z in [-0.5, 0.5]:
			_box("Leg", Vector3(x, 0.4, z), Vector3(0.14, 0.8, 0.14), COAT)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.8, 1.8, 1.8)
	var collision := CollisionShape3D.new()
	collision.name = "HorseCollision"
	collision.position = Vector3(0, 0.9, 0)
	collision.shape = shape
	add_child(collision)
