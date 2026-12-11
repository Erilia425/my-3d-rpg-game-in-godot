extends Node3D
## What Rowan is holding, drawn in the corner of the first-person view.
##
## The HUD bar already names the weapon; this is the *thing in hand*: a small,
## code-built viewmodel parented to the first-person camera. It reads the
## equipped main hand through `EquipmentComponent` and rebuilds only when that
## changes, so it costs no per-frame work beyond a visibility check.
##
## No new art is imported. A future .glb can replace `_build()` without touching
## the player controller or the equipment system.

const DARK := Color(0.18, 0.14, 0.10, 1.0)
const STEEL := Color(0.72, 0.76, 0.80, 1.0)
const WOOD := Color(0.38, 0.24, 0.13, 1.0)
const GOLD := Color(0.78, 0.58, 0.24, 1.0)

var _player: PlayerController
var _equipment: EquipmentComponent
var _item_id: StringName = &""
var _base_rotation := Vector3.ZERO
var _swing_tween: Tween


func _ready() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as PlayerController
	if _player == null:
		return
	_equipment = _player.get_equipment_component()
	if _equipment == null:
		return
	_equipment.equipment_changed.connect(_rebuild)
	Events.attack_started.connect(_on_attack_started)
	position = Vector3(0.32, -0.30, -0.60)
	_base_rotation = Vector3(
		deg_to_rad(-12.0), deg_to_rad(-16.0), deg_to_rad(10.0)
	)
	rotation = _base_rotation
	_rebuild()


## A quick swing pose for the item in hand, matched to the combat swing. The
## world-space attack clip already exists; this is only the viewmodel's reply.
func _on_attack_started() -> void:
	if _swing_tween != null and _swing_tween.is_running():
		_swing_tween.kill()
	_swing_tween = create_tween()
	_swing_tween.tween_property(
		self, "rotation", _base_rotation + Vector3(-0.18, 0.42, -0.95), 0.09
	)
	_swing_tween.chain().tween_property(self, "rotation", _base_rotation, 0.24)


func _process(_delta: float) -> void:
	if _player == null:
		visible = false
		return
	visible = (
		Game.state == Game.State.PLAYING
		and _player.is_first_person()
		and not _player.is_ui_blocked()
		and not _item_id.is_empty()
	)


func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	# Builders may set their own pose; start from the neutral hand pose so a
	# blade's smaller scale cannot follow the player onto a gun or bow.
	scale = Vector3.ONE
	position = Vector3(0.32, -0.30, -0.60)
	rotation = _base_rotation

	var data := _equipment.get_weapon()
	_item_id = data.id if data != null else &""
	if data == null:
		visible = false
		return

	var id := String(_item_id)
	if id.contains("gun") or id.contains("revolver"):
		_build_gun()
	elif id.contains("bow") or id.contains("crossbow"):
		_build_bow()
	elif id.contains("staff"):
		_build_staff()
	elif id.contains("spear"):
		_build_spear()
	elif id.contains("hammer"):
		_build_hammer()
	elif id.contains("dagger"):
		_build_blade(0.42, 0.10)
	else:
		_build_blade(0.80, 0.14)


func _mat(colour: Color, metallic: float = 0.1) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = colour
	made.metallic = metallic
	made.roughness = 0.55
	return made


func _box(name: String, at: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = name
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _mat(colour, 0.5 if colour == STEEL else 0.05)
	mesh.position = at
	add_child(mesh)
	return mesh


func _cylinder(name: String, at: Vector3, radius: float, height: float, colour: Color) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = name
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 8
	mesh.mesh = cyl
	mesh.material_override = _mat(colour)
	mesh.position = at
	add_child(mesh)


func _build_blade(length: float, width: float) -> void:
	_box("Blade", Vector3(0.0, length * 0.5 + 0.06, 0.0),
		Vector3(width, length, 0.035), STEEL)
	_box("Guard", Vector3(0.0, 0.04, 0.0), Vector3(width * 2.6, 0.045, 0.07), GOLD)
	_cylinder("Grip", Vector3(0.0, -0.12, 0.0), 0.035, 0.28, WOOD)
	_box("Pommel", Vector3(0.0, -0.27, 0.0), Vector3(0.09, 0.07, 0.07), GOLD)
	# A first-person blade 0.8 m long at 0.6 m from the eye fills the screen.
	# Keep the silhouette but pull it down, out and back into normal viewmodel
	# scale.
	position = Vector3(0.38, -0.40, -0.9)
	scale = Vector3.ONE * 0.5


func _build_spear() -> void:
	_cylinder("Shaft", Vector3(0.0, 0.3, 0.0), 0.028, 1.4, WOOD)
	var tip := MeshInstance3D.new()
	tip.name = "Tip"
	# Godot has no ConeMesh: a cylinder with a zero top radius is a cone.
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.06
	cone.height = 0.3
	cone.radial_segments = 8
	tip.mesh = cone
	tip.material_override = _mat(STEEL, 0.6)
	tip.position = Vector3(0.0, 1.14, 0.0)
	add_child(tip)


func _build_hammer() -> void:
	_cylinder("Shaft", Vector3(0.0, 0.3, 0.0), 0.035, 1.0, WOOD)
	_box("Head", Vector3(0.0, 0.82, 0.0), Vector3(0.38, 0.2, 0.2), STEEL)
	_box("Band", Vector3(0.0, 0.82, 0.0), Vector3(0.1, 0.24, 0.23), GOLD)


## An original code-built revolver: frame, cylinder, barrel and grip. The gun
## used to fall through to the sword branch, so holding it showed the wrong
## weapon entirely.
func _build_gun() -> void:
	var steel := _mat(Color(0.32, 0.33, 0.36), 0.85)
	var dark := _mat(Color(0.14, 0.12, 0.11), 0.2)
	var wood := _mat(Color(0.34, 0.2, 0.11), 0.05)

	var frame := BoxMesh.new()
	frame.size = Vector3(0.05, 0.07, 0.16)
	var frame_node := MeshInstance3D.new()
	frame_node.mesh = frame
	frame_node.material_override = steel
	add_child(frame_node)

	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.014
	barrel.bottom_radius = 0.014
	barrel.height = 0.2
	var barrel_node := MeshInstance3D.new()
	barrel_node.mesh = barrel
	barrel_node.material_override = dark
	barrel_node.rotation.x = deg_to_rad(90.0)
	barrel_node.position = Vector3(0, 0.015, -0.17)
	add_child(barrel_node)

	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.035
	cylinder.bottom_radius = 0.035
	cylinder.height = 0.06
	var cylinder_node := MeshInstance3D.new()
	cylinder_node.mesh = cylinder
	cylinder_node.material_override = steel
	cylinder_node.rotation.x = deg_to_rad(90.0)
	cylinder_node.position = Vector3(0, 0.0, -0.04)
	add_child(cylinder_node)

	var grip := BoxMesh.new()
	grip.size = Vector3(0.045, 0.13, 0.05)
	var grip_node := MeshInstance3D.new()
	grip_node.mesh = grip
	grip_node.material_override = wood
	grip_node.position = Vector3(0, -0.09, 0.05)
	grip_node.rotation.x = deg_to_rad(-14.0)
	add_child(grip_node)

	position = Vector3(0.26, -0.2, -0.42)
	rotation = Vector3(0, deg_to_rad(3.0), 0)


func _build_bow() -> void:
	var limb := _mat(WOOD)
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		arm.name = "Limb%d" % int(side)
		var box := BoxMesh.new()
		box.size = Vector3(0.045, 0.8, 0.045)
		arm.mesh = box
		arm.material_override = limb
		arm.position = Vector3(side * 0.14, 0.4, 0.0)
		arm.rotation.z = deg_to_rad(side * 18.0)
		add_child(arm)
	_box("String", Vector3(0.0, 0.4, 0.06), Vector3(0.42, 0.012, 0.012), STEEL)
	_box("Arrow", Vector3(0.0, 0.4, 0.12), Vector3(0.02, 0.02, 0.6), WOOD)


func _build_staff() -> void:
	_cylinder("Shaft", Vector3(0.0, 0.35, 0.0), 0.032, 1.2, WOOD)
	var head := MeshInstance3D.new()
	head.name = "GlowingHead"
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.18
	head.mesh = sphere
	var glow := _mat(Color(0.42, 0.72, 0.86, 1.0))
	glow.emission_enabled = true
	glow.emission = Color(0.3, 0.65, 0.9)
	glow.emission_energy_multiplier = 1.2
	head.material_override = glow
	head.position = Vector3(0.0, 0.98, 0.0)
	add_child(head)
