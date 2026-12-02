class_name SporeBloom
extends StaticBody3D
## A hostile knot of the Myceliad: a bloom that pulses spores at anything living
## close to it, and physically blocks a passage.
##
## It exists to give the **Rootheart** a use away from root vents. A player
## carrying any item tagged `rootheart` can settle it; the bloom then goes quiet,
## stops blocking, and gives up the spores it was hoarding. Nothing else in the
## project can calm it.
##
## Persistence is the same contract as a chest: a stable `save_id` and one
## `calmed` flag.

const ROOTHEART_TAG := &"rootheart"
const PULSE_SECONDS := 2.4
const GATHER_SCENE := preload("res://features/gathering/gather_node.tscn")

@export var save_id: StringName = &""
@export var damage: float = 6.0
@export var radius: float = 3.4
@export var calmed: bool = false
## Collision footprint. A doorway bloom is made wider so it really blocks.
@export var block_size: Vector3 = Vector3(1.7, 1.7, 0.9)

var _timer: Timer
var _light: OmniLight3D
var _cap: MeshInstance3D
var _haze: MeshInstance3D


func _ready() -> void:
	add_to_group(&"interactable")
	if not save_id.is_empty():
		add_to_group(&"saveable")
	_build_visual()
	if calmed:
		_apply_calmed()

	_timer = Timer.new()
	_timer.name = "PulseTimer"
	_timer.wait_time = PULSE_SECONDS
	_timer.autostart = true
	_timer.timeout.connect(_pulse)
	add_child(_timer)


func _build_visual() -> void:
	var flesh := _material(Color(0.5, 0.28, 0.2, 1), 0.9)
	var cap := _material(Color(0.66, 0.38, 0.18, 1), 0.85)
	var glow := _material(Color(0.95, 0.6, 0.25, 1), 0.4)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.55, 0.2, 1)
	glow.emission_energy_multiplier = 1.1

	var mound := MeshInstance3D.new()
	mound.name = "BloomMound"
	var sphere := SphereMesh.new()
	sphere.radius = 0.8
	sphere.height = 0.9
	mound.mesh = sphere
	mound.material_override = flesh
	mound.position = Vector3(0, 0.25, 0)
	mound.scale = Vector3(1.1, 0.55, 1.1)
	add_child(mound)

	_cap = MeshInstance3D.new()
	_cap.name = "BloomCap"
	var dome := SphereMesh.new()
	dome.radius = 0.62
	dome.height = 0.7
	_cap.mesh = dome
	_cap.material_override = cap
	_cap.position = Vector3(0, 0.78, 0)
	_cap.scale = Vector3(1.2, 0.45, 1.2)
	add_child(_cap)

	for i in 6:
		var angle := TAU * float(i) / 6.0
		var stalk := MeshInstance3D.new()
		stalk.name = "SporeStalk%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(0.07, 0.6, 0.07)
		stalk.mesh = box
		stalk.material_override = flesh
		stalk.position = Vector3(cos(angle) * 0.5, 0.4, sin(angle) * 0.5)
		stalk.rotation = Vector3(
			deg_to_rad(18.0) * sin(angle), angle, deg_to_rad(-18.0) * cos(angle)
		)
		add_child(stalk)

	_haze = MeshInstance3D.new()
	_haze.name = "SporeHaze"
	var haze := SphereMesh.new()
	haze.radius = radius * 0.55
	haze.height = radius * 1.1
	_haze.mesh = haze
	_haze.material_override = _haze_material()
	_haze.position = Vector3(0, 0.9, 0)
	add_child(_haze)

	_light = OmniLight3D.new()
	_light.name = "BloomLight"
	_light.position = Vector3(0, 1.1, 0)
	_light.light_color = Color(1.0, 0.6, 0.24, 1)
	_light.light_energy = 1.0
	_light.omni_range = radius + 2.0
	_light.shadow_enabled = false
	add_child(_light)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	box.size = block_size
	shape.shape = box
	shape.position = Vector3(0, block_size.y * 0.5, 0)
	add_child(shape)

	collision_layer = 17 # world + interactable: it is an obstacle until calmed
	collision_mask = 0


func _haze_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.66, 0.32, 0.12)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


# --- behaviour -------------------------------------------------------------


func _pulse() -> void:
	if calmed or Game.state != Game.State.PLAYING:
		return

	var player := get_tree().get_first_node_in_group(&"player") as PlayerController
	if player == null:
		return
	if global_position.distance_to(player.global_position) > radius:
		return

	var health := player.get_health_component()
	if health == null or health.is_dead():
		return
	var armor := 0.0
	var equipment := player.get_equipment_component()
	if equipment != null:
		armor = equipment.get_armor_value()
	var resist := 0.0
	if equipment != null:
		resist = equipment.get_spore_resist()
	# Enduring spores is the practice for Spore Resistance, even before the
	# skill is owned. The skill itself stacks with the outfit's resistance.
	Progression.record_practice(Progression.PRACTICE_SPORE)
	resist = minf(
		resist + 0.15 * float(
			Progression.get_skill_level(Progression.SKILL_SPORE_RESISTANCE)
		),
		0.85
	)
	health.take_damage(maxf(damage * (1.0 - resist) - armor, 1.0))
	Events.notification_requested.emit("The bloom spits a hot cloud.")


func get_interaction_text() -> String:
	if calmed:
		return ""
	if _has_rootheart(_inventory_of(get_tree().get_first_node_in_group(&"player"))):
		return "Calm the spore bloom with the Rootheart"
	return "A hostile spore bloom (only a Rootheart can settle it)"


func interact(interactor: Node) -> void:
	if calmed:
		return
	var inventory := _inventory_of(interactor)
	if not _has_rootheart(inventory):
		Events.notification_requested.emit(
			"The bloom will not hear you. It answers only to a Rootheart."
		)
		return
	calm(inventory)


## Settles the bloom. Public so a test or another system can call it, but the
## Rootheart requirement is checked by the caller path above.
func calm(inventory: InventoryComponent = null) -> void:
	if calmed:
		return
	calmed = true
	_apply_calmed()
	Events.notification_requested.emit("The bloom settles and lets go of the passage.")

	if inventory == null:
		return
	for id in [&"item.heartspore", &"item.living_mycelium"]:
		var data := ItemDatabase.get_item(id)
		if data != null and inventory.add_item(data, 2) > 0:
			Events.notification_requested.emit("%s acquired" % data.display_name)


func _apply_calmed() -> void:
	collision_layer = 0
	if _timer != null:
		_timer.stop()
	if _light != null:
		_light.light_energy = 0.0
	if _haze != null:
		_haze.visible = false
	if _cap != null:
		_cap.scale = Vector3(1.2, 0.12, 1.2)
		_cap.position.y = 0.45
	_reveal_buried()


## The Rootheart's second gift: a settled bloom uncovers the spores it was
## hoarding under the soil. Three hand-picked nodes, saved by stable ids, so a
## bloom is worth returning to once it has been calmed.
func _reveal_buried() -> void:
	for i in 3:
		var node_name := "Buried%d" % i
		if get_node_or_null(node_name) != null:
			continue

		var node := GATHER_SCENE.instantiate() as GatherNode
		node.name = node_name
		var suffix := String(save_id) if not save_id.is_empty() else "local"
		node.save_id = StringName("%s.buried.%d" % [suffix, i])
		node.kind = GatherNode.Kind.CROP
		node.required_tool_tag = &""
		node.hits_required = 1
		node.drop_item = &"item.heartspore"
		node.drop_amount = 1
		node.extra_drop_item = &"item.mushroom"
		node.extra_drop_amount = 1
		node.regrow_days = 0
		node.verb = "Gather"
		node.missing_tool_hint = ""
		node.depleted_message = "The buried spores come up warm"
		node.collision_radius = 0.4
		node.collision_height = 0.9
		add_child(node)

		var angle := TAU * float(i) / 3.0 + 0.5
		node.position = Vector3(cos(angle) * 1.7, 0.0, sin(angle) * 1.7)


func _has_rootheart(inventory: InventoryComponent) -> bool:
	return inventory != null and inventory.get_amount_with_tag(ROOTHEART_TAG) > 0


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
	return {"calmed": calmed}


func load_data(data: Dictionary) -> void:
	calmed = bool(data.get("calmed", false))
	if calmed:
		_apply_calmed()
