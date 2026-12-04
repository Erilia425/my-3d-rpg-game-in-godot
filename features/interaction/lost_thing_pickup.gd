class_name LostThingPickup
extends StaticBody3D
## A small, inspectable unclaimed object from Rowan's records drawer.

@export var item_id: StringName = &""
@export var save_id: StringName = &""

var collected := false


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	if not save_id.is_empty():
		add_to_group(&"saveable")
	add_to_group(&"interactable")
	_build_lookable()
	var shape := CollisionShape3D.new()
	shape.name = "PickupCollision"
	var sphere := SphereShape3D.new()
	sphere.radius = 0.12
	shape.shape = sphere
	shape.position.y = 0.1
	add_child(shape)
	if collected:
		visible = false
		collision_layer = 0
	elif not visible:
		collision_layer = 0
	TownParts.merge_children(self)


func _data() -> ItemData:
	return ItemDatabase.get_item(item_id)


func get_interaction_text() -> String:
	var data := _data()
	return "Take %s" % data.display_name if data != null and not collected else ""


func get_secondary_interaction_text() -> String:
	var data := _data()
	return "Look at %s" % data.display_name if data != null and not collected else ""


func secondary_interact() -> bool:
	var data := _data()
	if data == null or collected:
		return false
	Events.dialogue_requested.emit(data.display_name, "Unclaimed in Rowan's house", PackedStringArray([data.description]))
	return true


func interact(interactor: Node) -> void:
	if collected or interactor == null or not interactor.has_method("get_inventory_component"):
		return
	var data := _data()
	var inventory := interactor.call("get_inventory_component") as InventoryComponent
	if data == null or inventory == null:
		return
	if inventory.add_item(data, 1) != 1:
		Events.notification_requested.emit("Your inventory is full")
		return
	collected = true
	visible = false
	collision_layer = 0
	Events.notification_requested.emit("%s returned to your inventory" % data.display_name)


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"collected": collected}


func load_data(data: Dictionary) -> void:
	collected = bool(data.get("collected", false))
	if collected:
		visible = false
		collision_layer = 0


func _build_lookable() -> void:
	var mat := StandardMaterial3D.new()
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = "Object"
	var mesh: Mesh
	match item_id:
		&"item.missing_button":
			var button := CylinderMesh.new()
			button.top_radius = 0.07
			button.bottom_radius = 0.07
			button.height = 0.025
			mesh = button
			mat.albedo_color = Color(0.62, 0.35, 0.24)
		&"item.missing_key":
			var key := BoxMesh.new()
			key.size = Vector3(0.23, 0.025, 0.045)
			mesh = key
			mat.albedo_color = Color(0.75, 0.58, 0.25)
		&"item.missing_marble":
			var marble := SphereMesh.new()
			marble.radius = 0.065
			marble.height = 0.13
			mesh = marble
			mat.albedo_color = Color(0.25, 0.58, 0.78)
		&"item.missing_wedding_ring":
			var ring := TorusMesh.new()
			ring.inner_radius = 0.045
			ring.outer_radius = 0.075
			mesh = ring
			mat.albedo_color = Color(0.85, 0.7, 0.32)
		&"item.missing_spoon":
			var spoon := BoxMesh.new()
			spoon.size = Vector3(0.045, 0.02, 0.25)
			mesh = spoon
			mat.albedo_color = Color(0.62, 0.61, 0.54)
		&"item.missing_ribbon":
			var ribbon := BoxMesh.new()
			ribbon.size = Vector3(0.18, 0.018, 0.09)
			mesh = ribbon
			mat.albedo_color = Color(0.65, 0.2, 0.28)
		&"item.missing_wooden_animal":
			var animal := BoxMesh.new()
			animal.size = Vector3(0.16, 0.1, 0.24)
			mesh = animal
			mat.albedo_color = Color(0.42, 0.28, 0.16)
		_:
			mesh = SphereMesh.new()
			mat.albedo_color = Color(0.75, 0.72, 0.62)
	mesh_node.mesh = mesh
	mesh_node.material_override = mat
	mesh_node.position.y = 0.08
	add_child(mesh_node)
	match item_id:
		&"item.missing_key":
			var bow := TorusMesh.new()
			bow.inner_radius = 0.027
			bow.outer_radius = 0.055
			_add_piece("KeyBow", bow, mat, Vector3(-0.1, 0.08, 0))
			var tooth := BoxMesh.new()
			tooth.size = Vector3(0.055, 0.02, 0.035)
			_add_piece("KeyTooth", tooth, mat, Vector3(0.105, 0.08, 0.035))
		&"item.missing_spoon":
			var bowl := SphereMesh.new()
			bowl.radius = 0.07
			bowl.height = 0.035
			_add_piece("SpoonBowl", bowl, mat, Vector3(0, 0.08, 0.13))
		&"item.missing_ribbon":
			var loop := BoxMesh.new()
			loop.size = Vector3(0.17, 0.018, 0.04)
			_add_piece("RibbonLoop", loop, mat, Vector3(0, 0.08, 0), Vector3(0, 0.55, 0))
		&"item.missing_wooden_animal":
			var head := BoxMesh.new()
			head.size = Vector3(0.09, 0.08, 0.09)
			_add_piece("WoodenAnimalHead", head, mat, Vector3(0, 0.15, 0.14))
			var leg := BoxMesh.new()
			leg.size = Vector3(0.025, 0.06, 0.03)
			for x in [-0.05, 0.05]:
				for z in [-0.07, 0.07]:
					_add_piece("WoodenAnimalLeg", leg, mat, Vector3(x, 0.025, z))


func _add_piece(
	part_name: String, mesh: Mesh, mat: Material, at: Vector3, angles: Vector3 = Vector3.ZERO
) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.material_override = mat
	part.position = at
	part.rotation = angles
	add_child(part)
