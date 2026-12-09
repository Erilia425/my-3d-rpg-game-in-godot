extends StaticBody3D
## A single item lying in the world, collected by interacting with it.
##
## Ported from the 2D `pickup_area.gd` (which collected on the interact key when
## the player was close). The pickup owns *which* item it holds and how many; the
## quantity the player owns lives in `InventoryComponent`, exactly like the chest.
## See AGENTS.md section 6.3.
##
## A collected pickup stays collected across saves. If the bag is full the
## pickup is left in the world so it can be collected later.

## Stable id for the save file. Leave empty for a pickup that should not persist.
@export var save_id: StringName = &""
## Item granted when collected.
@export var item_id: StringName = &"item.mushroom"
@export var amount: int = 1
## Instance identity carried by dropped equipment, so smithing and charms
## survive a trip through the ground and back into the bag.
@export var item_uid: int = 0
@export var item_level: int = 0
@export var item_enchant: StringName = &""
## Optional 2D art for the pickup. When set it replaces the placeholder mesh.
@export var sprite_texture: Texture2D = null
## Optional lore page this pickup unlocks in the Ledger (see `Progression.LORE_DEFS`).
@export var lore_page_id: StringName = &""
## Keep the art at the authored body height. Set this for pickups placed on a
## table or shelf; scene-path detection alone cannot know that.
@export var keep_authored_height: bool = false

## Blender GLBs for the 2D pickup art, keyed by authored node name.
const GLB_BY_NAME: Dictionary = {
	&"FlowerPickupA": preload("res://assets/models/props/wildflowers_art.glb"),
	&"FlowerPickupB": preload("res://assets/models/props/wildflowers_art.glb"),
	&"FlowerPickupC": preload("res://assets/models/props/wildflowers_art.glb"),
	&"FlowerPickupD": preload("res://assets/models/props/wildflowers_art.glb"),
	&"HealingHerbPatch": preload("res://assets/models/props/herb_bundle.glb"),
	&"WildMintPatch": preload("res://assets/models/props/herb_bundle.glb"),
	&"GingerrootPatch": preload("res://assets/models/props/herb_bundle.glb"),
	&"CleanWaterFlask": preload("res://assets/models/props/potion.glb"),
}

const GLB_ART := preload("res://features/world/glb_art.gd")

var collected := false
var _axe_visual: Node3D
var _pickaxe_visual: Node3D

@onready var _sprite: Sprite3D = get_node_or_null("Sprite") as Sprite3D
@onready var _mesh: MeshInstance3D = get_node_or_null("Mesh") as MeshInstance3D
@onready var _collision: CollisionShape3D = get_node_or_null("Collision") as CollisionShape3D


func _ready() -> void:
	if not save_id.is_empty():
		add_to_group(&"saveable")

	# Any pickup that names an item but not its own art uses the item's icon.
	# Without this a revolver lay on the ground as a bare grey box.
	if sprite_texture == null:
		var icon_data := ItemDatabase.get_item(item_id)
		if icon_data != null and icon_data.icon != null:
			sprite_texture = icon_data.icon

	if _sprite != null:
		if sprite_texture != null:
			_sprite.texture = sprite_texture
			_sprite.visible = true
		else:
			_sprite.visible = false

	if _mesh != null:
		_mesh.visible = _sprite == null or not _sprite.visible
		if item_id == &"item.axe" and (_sprite == null or not _sprite.visible):
			_mesh.visible = false
			_build_axe_ground_model()
		elif item_id == &"item.pickaxe" and (_sprite == null or not _sprite.visible):
			_mesh.visible = false
			_build_pickaxe_ground_model()

	var packed: PackedScene = GLB_BY_NAME.get(StringName(name)) as PackedScene
	if packed != null:
		var art := packed.instantiate()
		art.name = "GlbArt"
		# The herb/flask GLBs keep their clean base colours; their art is an
		# SVG icon, not a texture that can be projected onto a 3D mesh.
		var svg_only := [&"HealingHerbPatch", &"WildMintPatch", &"GingerrootPatch", &"CleanWaterFlask"]
		if not svg_only.has(StringName(name)):
			GLB_ART.apply_texture(art, sprite_texture)
		if not keep_authored_height:
			art.position.y = -0.25
		add_child(art)
		if _sprite != null:
			_sprite.visible = false
		if _mesh != null:
			_mesh.visible = false

	_ground_visuals()
	_build_glow()


## Pickup bodies are authored above the ground so the interaction ray can
## reach them. Put the *art* back on the soil: the sprite's bottom sits at
## world y=0.015 no matter how high the body itself was placed.
func _ground_visuals() -> void:
	# Indoors a pickup is authored on a table or shelf, not on soil: keep its
	# art on that surface instead of dropping it to the room's floor.
	var scene := get_tree().current_scene
	var interior := (
		keep_authored_height
		or (scene != null and String(scene.scene_file_path).contains("interiors/"))
	)
	# With keep_authored_height the body already sits on the surface, so the art
	# is offset from the body, not from world y=0. Outdoor pickups are authored
	# above soil and must be dropped to the ground.
	var surface := 0.0 if interior else 0.015 - global_position.y
	if _sprite != null and _sprite.visible and _sprite.texture != null:
		var art_height := float(_sprite.texture.get_height()) * _sprite.pixel_size
		_sprite.position = Vector3(0.0, surface + art_height * 0.5, 0.0)
	elif _mesh != null and _mesh.visible:
		_mesh.position = Vector3(0.0, surface + 0.22, 0.0)


## A small warm light makes a grounded mushroom or flower findable without
## making it float. It is decorative: the interaction prompt is still the
## reliable signal that something can be picked up.
func _build_glow() -> void:
	if get_node_or_null("PickupGlow") != null:
		return
	var glow := OmniLight3D.new()
	glow.name = "PickupGlow"
	glow.light_color = Color(0.95, 0.82, 0.48)
	glow.light_energy = 0.55
	glow.omni_range = 2.2
	glow.shadow_enabled = false
	add_child(glow)


func get_interaction_text() -> String:
	if collected:
		return ""
	var data := ItemDatabase.get_item(item_id)
	if data == null:
		return "Collect"
	return "Collect %s" % data.display_name


## Loot is granted before the pickup disappears, so a full inventory leaves it
## in the world instead of swallowing the item.
func interact(interactor: Node) -> void:
	if collected:
		return

	var data := ItemDatabase.get_item(item_id)
	if data == null:
		push_warning("Pickup %s has unknown item id %s" % [name, item_id])
		return

	var granted := amount
	if item_id == &"item.cinder_fuel":
		granted = CinderUpgrades.add_fuel_from_pickup(amount)
	if interactor != null and interactor.has_method("add_item"):
		granted = int(interactor.call(
			"add_item", data, amount, item_uid, item_level, item_enchant
		))
	if granted <= 0:
		Events.notification_requested.emit("Your inventory is full")
		return

	collected = true
	_apply_collected()
	Events.notification_requested.emit("%s acquired" % data.display_name)
	if not lore_page_id.is_empty():
		if Progression.add_ledger_page(lore_page_id):
			Events.notification_requested.emit(
				"Ledger page recovered: %s" % Progression.get_lore_title(lore_page_id)
			)
		elif not Progression.has_ledger():
			Events.notification_requested.emit("Read your ledger to keep this page safe")


func _apply_collected() -> void:
	if _sprite != null:
		_sprite.visible = false
	if _mesh != null:
		_mesh.visible = false
	if _axe_visual != null:
		_axe_visual.visible = false
	if _pickaxe_visual != null:
		_pickaxe_visual.visible = false
	if _collision != null:
		_collision.set_deferred("disabled", true)


## A readable 3D silhouette for the Woodcutter's Axe instead of the generic
## white pickup marker. Other pickups keep their existing placeholder or art.
func _build_axe_ground_model() -> void:
	var visual := Node3D.new()
	visual.name = "AxeGroundModel"
	visual.position.y = 0.12 - global_position.y
	_axe_visual = visual
	add_child(visual)

	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.31, 0.16, 0.075)
	wood.roughness = 0.88
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.43, 0.48, 0.46)
	iron.metallic = 0.72
	iron.roughness = 0.38
	var edge := StandardMaterial3D.new()
	edge.albedo_color = Color(0.72, 0.76, 0.69)
	edge.metallic = 0.62
	edge.roughness = 0.3

	# Lay the handle and head just above the ground, with the blade crossing the
	# haft so the axe reads clearly from the player's normal camera angle.
	var haft := MeshInstance3D.new()
	haft.name = "WoodenHaft"
	var haft_mesh := CylinderMesh.new()
	haft_mesh.top_radius = 0.035
	haft_mesh.bottom_radius = 0.045
	haft_mesh.height = 0.62
	haft_mesh.radial_segments = 8
	haft.mesh = haft_mesh
	haft.material_override = wood
	haft.position = Vector3(0.0, 0.12, 0.0)
	haft.rotation_degrees.x = 90.0
	visual.add_child(haft)

	var collar := MeshInstance3D.new()
	collar.name = "HeadCollar"
	var collar_mesh := BoxMesh.new()
	collar_mesh.size = Vector3(0.11, 0.13, 0.16)
	collar.mesh = collar_mesh
	collar.material_override = iron
	collar.position = Vector3(0.0, 0.13, -0.2)
	visual.add_child(collar)

	var head := MeshInstance3D.new()
	head.name = "IronAxeHead"
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.34, 0.13, 0.18)
	head.mesh = head_mesh
	head.material_override = iron
	head.position = Vector3(-0.1, 0.13, -0.2)
	visual.add_child(head)

	var cutting_edge := MeshInstance3D.new()
	cutting_edge.name = "CuttingEdge"
	var edge_mesh := BoxMesh.new()
	edge_mesh.size = Vector3(0.045, 0.145, 0.19)
	cutting_edge.mesh = edge_mesh
	cutting_edge.material_override = edge
	cutting_edge.position = Vector3(-0.29, 0.13, -0.2)
	visual.add_child(cutting_edge)


## A readable Miner’s Pickaxe in place of the generic white pickup marker.
## Like the axe model, it rests just above the ground even when its pickup body
## is raised for interaction reach.
func _build_pickaxe_ground_model() -> void:
	var visual := Node3D.new()
	visual.name = "PickaxeGroundModel"
	visual.position.y = 0.12 - global_position.y
	_pickaxe_visual = visual
	add_child(visual)

	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.31, 0.16, 0.075)
	wood.roughness = 0.88
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.38, 0.42, 0.42)
	iron.metallic = 0.72
	iron.roughness = 0.4
	var edge := StandardMaterial3D.new()
	edge.albedo_color = Color(0.72, 0.76, 0.69)
	edge.metallic = 0.62
	edge.roughness = 0.3

	# The handle lies along the ground, with the cross-head visibly fitted over it.
	var haft := MeshInstance3D.new()
	haft.name = "PickaxeWoodenHaft"
	var haft_mesh := CylinderMesh.new()
	haft_mesh.top_radius = 0.032
	haft_mesh.bottom_radius = 0.04
	haft_mesh.height = 0.64
	haft_mesh.radial_segments = 8
	haft.mesh = haft_mesh
	haft.material_override = wood
	haft.position = Vector3(0, 0.105, 0)
	haft.rotation_degrees.x = 90.0
	visual.add_child(haft)

	var socket := MeshInstance3D.new()
	socket.name = "PickaxeHeadSocket"
	var socket_mesh := BoxMesh.new()
	socket_mesh.size = Vector3(0.13, 0.11, 0.13)
	socket.mesh = socket_mesh
	socket.material_override = iron
	socket.position = Vector3(0, 0.105, -0.21)
	visual.add_child(socket)

	var point := MeshInstance3D.new()
	point.name = "PickPoint"
	var point_mesh := CylinderMesh.new()
	point_mesh.top_radius = 0.0
	point_mesh.bottom_radius = 0.045
	point_mesh.height = 0.28
	point_mesh.radial_segments = 8
	point.mesh = point_mesh
	point.material_override = edge
	point.position = Vector3(-0.2, 0.105, -0.21)
	point.rotation_degrees.z = 90.0
	visual.add_child(point)

	var adze := MeshInstance3D.new()
	adze.name = "PickaxeAdze"
	var adze_mesh := BoxMesh.new()
	adze_mesh.size = Vector3(0.19, 0.085, 0.1)
	adze.mesh = adze_mesh
	adze.material_override = iron
	adze.position = Vector3(0.19, 0.105, -0.21)
	visual.add_child(adze)

	var edge_line := MeshInstance3D.new()
	edge_line.name = "PickaxeCuttingEdge"
	var edge_mesh := BoxMesh.new()
	edge_mesh.size = Vector3(0.025, 0.092, 0.105)
	edge_line.mesh = edge_mesh
	edge_line.material_override = edge
	edge_line.position = Vector3(0.29, 0.105, -0.21)
	visual.add_child(edge_line)


# --- persistence -----------------------------------------------------------
#
# Only "is it collected" is saved. The item itself already lives in the player's
# inventory, so restoring the pickup must not grant it a second time.


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"collected": collected}


func load_data(data: Dictionary) -> void:
	collected = bool(data.get("collected", false))
	if collected:
		_apply_collected()
