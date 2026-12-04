class_name MissingThingsDrawer
extends StaticBody3D
## Rowan's saved drawer of things without a current owner.

const LOST_THING_SCRIPT := preload("res://features/interaction/lost_thing_pickup.gd")
const THINGS: Array[Dictionary] = [
	{"id": &"item.missing_button", "save": &"rowan.drawer.button", "at": Vector3(-0.42, 0.43, 0.62)},
	{"id": &"item.missing_key", "save": &"rowan.drawer.key", "at": Vector3(-0.14, 0.43, 0.62)},
	{"id": &"item.missing_marble", "save": &"rowan.drawer.marble", "at": Vector3(0.14, 0.43, 0.62)},
	{"id": &"item.missing_wedding_ring", "save": &"rowan.drawer.ring", "at": Vector3(0.42, 0.43, 0.62)},
	{"id": &"item.missing_spoon", "save": &"rowan.drawer.spoon", "at": Vector3(-0.28, 0.43, 0.95)},
	{"id": &"item.missing_ribbon", "save": &"rowan.drawer.ribbon", "at": Vector3(0.0, 0.43, 0.95)},
	{"id": &"item.missing_wooden_animal", "save": &"rowan.drawer.animal", "at": Vector3(0.28, 0.43, 0.95)},
]

@export var save_id: StringName = &"furniture.rowan.missing_things"

var _opened := false
var _drawer_front: MeshInstance3D
var _item_nodes: Array[Node3D] = []


func _ready() -> void:
	collision_layer = 17
	collision_mask = 0
	add_to_group(&"interactable")
	add_to_group(&"saveable")
	_build_furniture()
	_build_contents()
	var shape := CollisionShape3D.new()
	shape.name = "CabinetCollision"
	var box := BoxShape3D.new()
	box.size = Vector3(1.3, 0.8, 0.62)
	shape.shape = box
	shape.position = Vector3(0, 0.4, 0)
	add_child(shape)
	TownParts.merge_children(self)


func get_interaction_text() -> String:
	return "Look in the Missing Things Drawer" if not _opened else "The Missing Things Drawer"


func interact(_interactor: Node) -> void:
	if _opened:
		Events.dialogue_requested.emit(
			"The Missing Things Drawer", "Rowan's records room",
			PackedStringArray(["Buttons, keys, a child's marble, a wedding ring, a spoon, a ribbon, and a wooden animal. Rowan has not thrown anything away. Unclaimed is not the same as ownerless."])
		)
		return
	_opened = true
	if _drawer_front != null:
		_drawer_front.position.z = 0.4
	for item in _item_nodes:
		item.visible = true
		var body := item as CollisionObject3D
		if body != null:
			body.collision_layer = 16
	Events.notification_requested.emit("The drawer opens. Each object can be inspected or returned.")


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"opened": _opened}


func load_data(data: Dictionary) -> void:
	_opened = bool(data.get("opened", false))
	if _drawer_front != null and _opened:
		_drawer_front.position.z = 0.4
	for item in _item_nodes:
		item.visible = _opened
		var body := item as CollisionObject3D
		if body != null:
			body.collision_layer = 16 if _opened else 0


func _build_furniture() -> void:
	var wood := TownParts.material(Color(0.32, 0.21, 0.13, 1), 0.94)
	var trim := TownParts.material(Color(0.52, 0.36, 0.22, 1), 0.9)
	TownParts.box(self, "CabinetBody", Vector3(0, 0.2, 0), Vector3(1.25, 0.4, 0.58), wood)
	TownParts.box(self, "CabinetTop", Vector3(0, 0.43, 0), Vector3(1.35, 0.06, 0.68), trim)
	TownParts.box(self, "DrawerInterior", Vector3(0, 0.4, -0.02), Vector3(1.05, 0.08, 0.42), wood)
	var front_holder := Node3D.new()
	front_holder.name = "SlidingDrawerFront"
	add_child(front_holder)
	_drawer_front = TownParts.box(front_holder, "DrawerFront", Vector3(0, 0.4, 0.3), Vector3(1.08, 0.22, 0.06), trim)
	TownParts.sphere(front_holder, "DrawerPull", Vector3(0, 0.4, 0.35), 0.035, 0.07, _honey_material())
	var label := Label3D.new()
	label.name = "DrawerLabel"
	label.text = "MISSING THINGS"
	label.position = Vector3(0, 0.43, 0.342)
	label.font_size = 18
	label.pixel_size = 0.0015
	label.modulate = Color(0.2, 0.14, 0.08, 1)
	label.outline_size = 3
	front_holder.add_child(label)


func _build_contents() -> void:
	for entry in THINGS:
		var item := LOST_THING_SCRIPT.new() as StaticBody3D
		item.name = String(entry["save"])
		item.set("item_id", entry["id"])
		item.set("save_id", StringName("pickup.%s" % entry["save"]))
		item.position = entry["at"]
		item.visible = _opened
		item.set("collision_layer", 16 if _opened else 0)
		add_child(item)
		_item_nodes.append(item)
	var tooth := preload("res://features/interaction/tooth_pickup.gd").new() as StaticBody3D
	tooth.name = "UnclaimedTooth"
	tooth.set("tooth_name", "Unclaimed Tooth")
	tooth.set("tooth_kind", &"molar")
	tooth.set("lore_line", "Someone's name, kept safe until its owner can be found.")
	tooth.set("save_id", &"pickup.rowan.drawer.tooth")
	tooth.position = Vector3(0.48, 0.43, 0.74)
	tooth.visible = _opened
	tooth.set("collision_layer", 16 if _opened else 0)
	add_child(tooth)
	_item_nodes.append(tooth)


func _honey_material() -> Material:
	return TownParts.material(Color(0.72, 0.5, 0.18, 1), 0.7)
