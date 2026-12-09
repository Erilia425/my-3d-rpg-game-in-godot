class_name ForSaleSign
extends StaticBody3D
## The for-sale board on the old storehouse. E buys it; the sign then reads as
## owned and the storage inside accepts goods.

const WOOD := Color(0.4, 0.28, 0.16, 1)
const PAPER := Color(0.9, 0.86, 0.72, 1)


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	_build()


func get_interaction_text() -> String:
	if PropertyLog.is_owned():
		return "The old storehouse is yours"
	return "Buy the old storehouse (%d coins)" % PropertyLog.STOREHOUSE_PRICE


func interact(_interactor: Node) -> void:
	var refused := PropertyLog.buy_storehouse()
	if refused.is_empty():
		Events.notification_requested.emit(
			"You buy the old storehouse. The door, the shelves, and the key are yours."
		)
	else:
		Events.notification_requested.emit(refused)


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
	_box("Post", Vector3(0, 0.6, 0), Vector3(0.1, 1.2, 0.1), WOOD)
	_box("Board", Vector3(0, 1.15, 0), Vector3(0.9, 0.6, 0.06), PAPER)
	var label := Label3D.new()
	label.name = "SaleLabel"
	label.text = "FOR SALE\nold storehouse"
	label.font_size = 40
	label.pixel_size = 0.004
	label.position = Vector3(0, 1.15, -0.05)
	label.modulate = Color(0.18, 0.13, 0.09)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(label)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 1.5, 0.2)
	var collision := CollisionShape3D.new()
	collision.name = "SignCollision"
	collision.position = Vector3(0, 0.75, 0)
	collision.shape = shape
	add_child(collision)
