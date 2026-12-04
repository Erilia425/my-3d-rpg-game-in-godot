class_name RootVent
extends StaticBody3D
## A living vent in the Myceliad: a mound of pale roots and glowing caps that
## only a Rootheart can hear.
##
## Mirrors `ThreadCache`: hidden until the boss ability is earned, then readable
## only with that boss's lantern. The pairing is deliberate, so the player learns
## one pattern for both senses:
##   Thread Sight  + Memory Lantern   -> what happened in a place
##   Root Listening + Rootwick Lantern -> what is alive beneath it

const LANTERN := &"item.rootwick_lantern"
const ABILITY := &"root_listening"
const REVEAL_INTERVAL := 0.4

@export var save_id: StringName = &""
@export var memory_title: String = "A Listening Root"
@export var memory_role: String = "The Myceliad"
@export_multiline var memory_lines: PackedStringArray = PackedStringArray(
	["The roots here are not roots. They are a conversation that has been going on for a very long time."]
)
@export var reward_items: Array[StringName] = [&"item.heartspore", &"item.living_mycelium"]
@export var reward_amounts: Array[int] = [2, 2]

var opened := false
var _revealed := false
var _poll := 0.0
var _mound: MeshInstance3D
var _caps: Node3D


func _ready() -> void:
	add_to_group(&"interactable")
	add_to_group(&"root_memory")
	if not save_id.is_empty():
		add_to_group(&"saveable")
	_build_visual()
	_hide_until_heard()


func _build_visual() -> void:
	var soil := _material(Color(0.3, 0.24, 0.18, 1), 1.0)
	var root := _material(Color(0.78, 0.74, 0.58, 1), 0.92)
	var cap := _material(Color(0.68, 0.82, 0.5, 1), 0.6)
	cap.emission_enabled = true
	cap.emission = Color(0.55, 0.85, 0.4, 1)
	cap.emission_energy_multiplier = 0.7

	_mound = MeshInstance3D.new()
	_mound.name = "VentMound"
	var sphere := SphereMesh.new()
	sphere.radius = 0.62
	sphere.height = 0.7
	_mound.mesh = sphere
	_mound.material_override = soil
	_mound.position = Vector3(0, 0.18, 0)
	_mound.scale = Vector3(1.2, 0.55, 1.2)
	add_child(_mound)

	_caps = Node3D.new()
	_caps.name = "Caps"
	add_child(_caps)
	for i in 7:
		var angle := TAU * float(i) / 7.0
		var radius := 0.28 + 0.12 * float(i % 3)
		var height := 0.34 + 0.12 * float(i % 4)
		var stem := _mesh("Stem%d" % i, _box(Vector3(0.05, height, 0.05)), root)
		stem.position = Vector3(cos(angle) * radius, height * 0.5 + 0.2, sin(angle) * radius)
		_caps.add_child(stem)

		var top := _mesh("Cap%d" % i, _cylinder(0.16 - 0.01 * i, 0.05, cap), cap)
		top.position = stem.position + Vector3(0, height * 0.5, 0)
		_caps.add_child(top)

	for i in 4:
		var angle := TAU * float(i) / 4.0 + 0.4
		var strand := _mesh(
			"Root%d" % i,
			_box(Vector3(0.045, 0.09, 0.7)), root
		)
		strand.position = Vector3(cos(angle) * 0.5, 0.12, sin(angle) * 0.5)
		strand.rotation.y = -angle
		add_child(strand)

	var light := OmniLight3D.new()
	light.name = "VentGlow"
	light.position = Vector3(0, 0.7, 0)
	light.light_color = Color(0.6, 0.95, 0.55, 1)
	light.light_energy = 0.5
	light.omni_range = 2.6
	light.shadow_enabled = false
	add_child(light)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := SphereShape3D.new()
	box.radius = 0.6
	shape.shape = box
	shape.position = Vector3(0, 0.4, 0)
	add_child(shape)

	collision_mask = 0


func _mesh(node_name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	return instance


func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _cylinder(top: float, bottom: float, material: Material) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = 0.12
	return mesh


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


# --- Root Listening --------------------------------------------------------


func _hide_until_heard() -> void:
	_revealed = false
	visible = false
	collision_layer = 0
	set_process(true)


func _reveal() -> void:
	_revealed = true
	visible = true
	collision_layer = 16
	if opened:
		_apply_opened()
	set_process(false)


func _process(delta: float) -> void:
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = REVEAL_INTERVAL
	if BossRewards.has_ability(ABILITY):
		_reveal()


## Used by the Memory Bow: show this vent briefly even without Root Listening.
func force_reveal(seconds: float) -> void:
	if opened or _revealed:
		return
	_revealed = true
	visible = true
	collision_layer = 16
	set_process(false)
	if BossRewards.has_ability(ABILITY):
		return
	await get_tree().create_timer(maxf(seconds, 0.5), false).timeout
	if not is_inside_tree() or opened:
		return
	if not BossRewards.has_ability(ABILITY):
		_hide_until_heard()


# --- interaction -----------------------------------------------------------


func get_interaction_text() -> String:
	if not _revealed or opened:
		return ""
	return "Read with the Rootwick Lantern"


func interact(interactor: Node) -> void:
	if not _revealed or opened:
		return
	var inventory := _inventory_of(interactor)
	if inventory == null or not inventory.has_item(LANTERN):
		Events.notification_requested.emit(
			"The roots are talking, but you cannot hear them yet. You need a Rootwick Lantern."
		)
		return

	opened = true
	if Progression.has_boss_ability(ABILITY) and Progression.is_ability_active(ABILITY):
		Progression.record_ability_use(ABILITY, 3)
	_apply_opened()
	Events.dialogue_requested.emit(memory_title, memory_role, memory_lines)
	for index in reward_items.size():
		var amount := reward_amounts[index] if index < reward_amounts.size() else 1
		var data := ItemDatabase.get_item(reward_items[index])
		if data != null and inventory.add_item(data, amount) > 0:
			Events.notification_requested.emit("%s acquired" % data.display_name)


func _apply_opened() -> void:
	if _mound != null:
		_mound.scale = Vector3(1.2, 0.4, 1.2)
	if _caps != null:
		_caps.visible = false
	collision_layer = 0


func _inventory_of(interactor: Node) -> InventoryComponent:
	if interactor == null or not is_instance_valid(interactor):
		return null
	if interactor.has_method("get_inventory_component"):
		return interactor.call("get_inventory_component") as InventoryComponent
	return interactor.get_node_or_null("InventoryComponent") as InventoryComponent


# --- persistence -----------------------------------------------------------


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"opened": opened}


func load_data(data: Dictionary) -> void:
	opened = bool(data.get("opened", false))
	if opened and _revealed:
		_apply_opened()
