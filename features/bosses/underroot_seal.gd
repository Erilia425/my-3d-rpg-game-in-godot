class_name UnderrootSeal
extends StaticBody3D
## The mouth of the Underroot Passage: a stone arch Lirael sealed with her own
## silk, standing at the edge of the lair arena.
##
## It is invisible and solid-but-unreachable until **Thread Sight** is earned.
## Once the player can see the seam, it can be opened; the silk retracts, the
## arch becomes a short lit recess, and the richest silk cache waits inside.
##
## This first slice is the *entrance*, not a separate underground map: opening
## the seal records `passage.underroot_open` and builds the recess at runtime.
## A later pass can point a load door at a real Underroot scene without changing
## the reward or the save flag.

const REVEAL_INTERVAL := 0.4

@export var save_id: StringName = &""
@export var passage_flag: StringName = &"passage.underroot_open"
@export var cache_save_id: StringName = &"lair.underroot.cache"
@export var title: String = "The Underroot Passage"
@export_multiline var open_lines: PackedStringArray = PackedStringArray(
	[
		"The silk comes away like a bandage lifted from a wound.",
		"Behind it the rock has been worked: steps, a lintel, a passage that was here before the houses were.",
		"Something pale is folded on the landing. It has been waiting a long time to be read.",
	]
)

var opened := false
var _revealed := false
var _poll := 0.0
var _curtain: MeshInstance3D
var _opening: MeshInstance3D
var _recess: Node3D


func _ready() -> void:
	add_to_group(&"interactable")
	if not save_id.is_empty():
		add_to_group(&"saveable")
	_build_visual()
	_hide_until_seen()


## --- look ------------------------------------------------------------------


func _build_visual() -> void:
	var stone := _material(Color(0.34, 0.32, 0.36, 1), 0.98)
	var dark := _material(Color(0.03, 0.028, 0.035, 1), 1.0)
	var silk := _material(Color(0.84, 0.82, 0.88, 0.65), 0.95)
	silk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silk.cull_mode = BaseMaterial3D.CULL_DISABLED

	# The frame is dressed only, so a small arch reads as carved rather than
	# dropped. The whole node is rotated by the spawner to face the arena.
	_part("PostL", Vector3(-1.15, 1.2, 0), Vector3(0.32, 2.4, 0.42), stone)
	_part("PostR", Vector3(1.15, 1.2, 0), Vector3(0.32, 2.4, 0.42), stone)
	_part("Lintel", Vector3(0, 2.5, 0), Vector3(2.7, 0.36, 0.46), stone)
	_part("Threshold", Vector3(0, 0.06, 0), Vector3(2.4, 0.12, 0.5), stone)

	_opening = _part("Opening", Vector3(0, 1.2, 0.1), Vector3(2.0, 2.3, 0.08), dark)
	_curtain = _part("SilkCurtain", Vector3(0, 1.2, -0.06), Vector3(1.95, 2.25, 0.06), silk)

	for i in 4:
		var thread := _part(
			"SealThread%d" % i,
			Vector3(-0.72 + float(i) * 0.48, 1.2, -0.12),
			Vector3(0.045, 2.2, 0.045), silk
		)
		thread.rotation.z = deg_to_rad(-4.0 + float(i) * 3.0)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	box.size = Vector3(2.3, 2.5, 0.5)
	shape.shape = box
	shape.position = Vector3(0, 1.25, 0)
	add_child(shape)

	collision_layer = 17 # world + interactable: the seal is a wall until opened
	collision_mask = 0


func _part(
	node_name: String, at: Vector3, size: Vector3, material: Material
) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)
	return instance


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


## --- Thread Sight ----------------------------------------------------------


func _hide_until_seen() -> void:
	_revealed = false
	visible = false
	# An invisible seal must not be an invisible wall.
	collision_layer = 0
	set_process(true)


func _reveal() -> void:
	_revealed = true
	visible = true
	if opened:
		_apply_opened()
	else:
		collision_layer = 17
	set_process(false)


func _process(delta: float) -> void:
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = REVEAL_INTERVAL
	if BossRewards.has_ability(&"thread_sight"):
		_reveal()


# --- interaction -----------------------------------------------------------


func get_interaction_text() -> String:
	if not _revealed or opened:
		return ""
	return "Open the Underroot Passage"


func interact(interactor: Node) -> void:
	if not _revealed or opened:
		return
	opened = true
	_apply_opened()
	QuestLog.set_flag(passage_flag)
	Events.dialogue_requested.emit(title, "Beneath the Hollow", open_lines)
	if interactor == null:
		return
	Events.notification_requested.emit("The Underroot Passage is open")


## Builds the lit recess behind the arch. Runs once per scene instance: on a
## fresh open, and on a load that remembers the seal was opened.
func _apply_opened() -> void:
	if _curtain != null:
		_curtain.visible = false
	if _opening != null:
		_opening.visible = false
	collision_layer = 0

	if _recess != null:
		return
	_recess = Node3D.new()
	_recess.name = "Recess"
	add_child(_recess)

	var stone := _material(Color(0.3, 0.28, 0.33, 1), 0.98)
	var dark := _material(Color(0.05, 0.045, 0.055, 1), 1.0)

	_recess.add_child(_box("Floor", Vector3(0, 0.01, 1.0), Vector3(2.1, 0.12, 2.0), stone))
	_recess.add_child(_box("WallL", Vector3(-1.05, 1.2, 1.0), Vector3(0.2, 2.4, 2.0), stone))
	_recess.add_child(_box("WallR", Vector3(1.05, 1.2, 1.0), Vector3(0.2, 2.4, 2.0), stone))
	_recess.add_child(_box("BackWall", Vector3(0, 1.2, 2.0), Vector3(2.3, 2.4, 0.2), dark))
	_recess.add_child(_box("Ceiling", Vector3(0, 2.38, 1.0), Vector3(2.2, 0.2, 2.0), stone))

	# Three shallow steps, so the passage reads as going down rather than being
	# a cupboard.
	for i in 3:
		_recess.add_child(
			_box(
				"Step%d" % i,
				Vector3(0, 0.06 + float(i) * 0.02, 0.55 + float(i) * 0.38),
				Vector3(2.0 - float(i) * 0.1, 0.12 + float(i) * 0.02, 0.36),
				stone
			)
		)

	var light := OmniLight3D.new()
	light.name = "PassageLight"
	light.position = Vector3(0, 1.5, 1.1)
	light.light_color = Color(1.0, 0.72, 0.38, 1)
	light.light_energy = 1.1
	light.omni_range = 5.0
	light.shadow_enabled = false
	_recess.add_child(light)

	# The recess is a porch, not a hole: solid sides and back so the player
	# cannot walk through the rock dressing into the chamber wall.
	_collide("WallLBody", Vector3(-1.05, 1.2, 1.0), Vector3(0.2, 2.4, 2.0))
	_collide("WallRBody", Vector3(1.05, 1.2, 1.0), Vector3(0.2, 2.4, 2.0))
	_collide("BackWallBody", Vector3(0, 1.2, 2.0), Vector3(2.3, 2.4, 0.2))

	_add_gate()
	_spawn_cache()


## The real Underroot scene lives behind the seal. `interior = true` records the
## seal as the doorstep, so the passage's own exit brings the player back here.
func _add_gate() -> void:
	if get_node_or_null("Recess/UnderrootGate") != null:
		return
	var gate := AreaGate.new()
	gate.name = "UnderrootGate"
	gate.target_scene = "res://features/world/interiors/rooms/underroot_passage.tscn"
	gate.interior = true
	gate.position = Vector3(0, 1.1, 0.8)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 2.2, 1.0)
	shape.shape = box
	gate.add_child(shape)
	_recess.add_child(gate)


func _collide(node_name: String, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_recess.add_child(body)


func _box(node_name: String, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	return instance


func _spawn_cache() -> void:
	if get_node_or_null("Recess/Cache") != null:
		return
	var cache := ThreadCache.new()
	cache.name = "Cache"
	cache.save_id = cache_save_id
	cache.memory_title = "What the Underroot Remembers"
	cache.memory_lines = PackedStringArray(
		[
			"This passage was cut before the oldest house in the Hollow, and the silk in it is older still.",
			"Lirael did not build it. She found it, and she did what she does with everything left alone: she remembered it, and gave the memory legs.",
			"The silk says one more thing: the passage goes further than the rock, and not all of it is under this village.",
		]
	)
	cache.reward_items = [&"item.marrow_silk", &"item.memory_honey", &"item.hearth_silk"]
	cache.reward_amounts = [3, 2, 2]
	cache.position = Vector3(0, 0.05, 1.25)
	_recess.add_child(cache)


# --- persistence -----------------------------------------------------------


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"opened": opened}


func load_data(data: Dictionary) -> void:
	opened = bool(data.get("opened", false))
	if opened:
		_apply_opened()
