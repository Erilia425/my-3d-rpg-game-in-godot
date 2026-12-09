class_name KeeperFineBox
extends StaticBody3D
## The Keepers' fine box in the market. E on it pays the current bounty in
## coins; a refusal keeps the record and says why. Nothing is saved here.

const WOOD := Color(0.36, 0.24, 0.14, 1)
const BRASS := Color(0.78, 0.63, 0.3, 1)
const PAPER := Color(0.9, 0.86, 0.72, 1)


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	_build()


func get_secondary_interaction_text() -> String:
	if CrimeLog.get_bounty() <= 0:
		return ""
	return "Work off the bounty"


func secondary_interact(_interactor: Node) -> bool:
	if CrimeLog.get_bounty() <= 0:
		return false
	Events.notification_requested.emit(CrimeLog.work_off())
	return true


func get_interaction_text() -> String:
	var bounty := CrimeLog.get_bounty()
	if bounty <= 0:
		return "The Keeper's fine box"
	return "Pay the Keeper's fine (%d coins)" % bounty


func interact(_interactor: Node) -> void:
	var bounty := CrimeLog.get_bounty()
	if bounty <= 0:
		Events.notification_requested.emit("The box is empty. The Keepers have no claim on you.")
		return
	var refused := CrimeLog.pay_fine()
	if refused.is_empty():
		Events.notification_requested.emit("You pay %d coins. The Keepers close the page." % bounty)
	else:
		Events.notification_requested.emit(refused)


func _box(name: String, at: Vector3, size: Vector3, colour: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.75
	mesh.material = mat
	var part := MeshInstance3D.new()
	part.name = name
	part.mesh = mesh
	part.position = at
	add_child(part)


func _build() -> void:
	_box("Stand", Vector3(0, 0.35, 0), Vector3(0.7, 0.7, 0.5), WOOD)
	_box("Lid", Vector3(0, 0.76, 0), Vector3(0.8, 0.12, 0.6), WOOD)
	_box("Slot", Vector3(0, 0.84, -0.02), Vector3(0.34, 0.03, 0.1), BRASS)
	_box("Notice", Vector3(0, 1.15, -0.26), Vector3(0.5, 0.34, 0.03), PAPER)
	var label := Label3D.new()
	label.name = "FineLabel"
	label.text = "Keeper's fine"
	label.font_size = 48
	label.pixel_size = 0.005
	label.position = Vector3(0, 1.15, -0.29)
	label.modulate = Color(0.2, 0.15, 0.1)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(label)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.85, 1.4, 0.65)
	var collision := CollisionShape3D.new()
	collision.name = "FineCollision"
	collision.position = Vector3(0, 0.7, 0)
	collision.shape = shape
	add_child(collision)
