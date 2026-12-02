extends Node3D
## The Bone Meadow: a pale, open field of old bone beyond the Hollow.
##
## A small author-ed scene, not a generated realm: the player reaches it through
## a bone arch in the far east of the town and leaves through the same gate. It
## is the source of `item.bone_shard`, the material for the Bone Daggers and
## Boneguard Armour recipes, and holds one chest and a handful of bone piles.
##
## The ground is ringed by low bone-white rock so the player cannot walk off the
## edge of the scene.

const EXIT_SCRIPT := preload("res://features/world/interiors/interior_exit.gd")
const GATHER_SCENE := preload("res://features/gathering/gather_node.tscn")
const CHEST := preload("res://features/interaction/chest.tscn")

const RADIUS := 28.0


func _ready() -> void:
	Game.set_state(Game.State.PLAYING)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	var ground := TownParts.material(Color(0.66, 0.64, 0.56, 1), 0.98)
	var bone := TownParts.material(Color(0.86, 0.84, 0.75, 1), 0.9)
	var bone_dark := TownParts.material(Color(0.6, 0.57, 0.48, 1), 0.95)
	var dead := TownParts.material(Color(0.34, 0.29, 0.23, 1), 0.98)

	_environment()
	TownParts.box(self, "MeadowFloor", Vector3(0, -0.3, 0), Vector3(80, 0.6, 80), ground)
	TownParts.collision(self, Vector3(80, 0.6, 80), Vector3(0, -0.3, 0))

	_boundary(bone_dark)
	_bones(bone, bone_dark)
	_dead_trees(dead)
	_shards()
	_hounds()
	_chest()
	_exit()
	_lights()

	var sign := Label3D.new()
	sign.name = "MeadowSign"
	sign.text = "The Bone Meadow"
	sign.position = Vector3(0, 3.0, 9.0)
	sign.font_size = 40
	sign.pixel_size = 0.004
	sign.outline_size = 12
	sign.modulate = Color(0.95, 0.92, 0.82, 1)
	sign.outline_modulate = Color(0.12, 0.11, 0.09, 1)
	add_child(sign)

	TownParts.merge_children(self)


func _environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.7, 0.68, 0.62, 1)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.7, 0.64, 1)
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.72, 0.7, 0.64, 1)
	environment.fog_density = 0.02
	environment.fog_sky_affect = 0.4

	var world := WorldEnvironment.new()
	world.name = "MeadowEnvironment"
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.name = "MeadowSun"
	sun.rotation = Vector3(deg_to_rad(-42.0), deg_to_rad(-30.0), 0.0)
	sun.light_color = Color(1.0, 0.95, 0.84, 1)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)


func _boundary(material: Material) -> void:
	var segments := 26
	for i in segments:
		var angle := TAU * float(i) / float(segments)
		var at := Vector3(cos(angle) * RADIUS, 1.2, sin(angle) * RADIUS)
		var size := Vector3(4.2, 2.4, 3.0)
		TownParts.box(self, "BoneRidge%d" % i, at, size, material)
		TownParts.collision(self, size, at)


func _bones(bone: Material, bone_dark: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261115
	for i in 34:
		var angle := rng.randf() * TAU
		var distance := rng.randf_range(3.0, RADIUS - 4.0)
		var at := Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
		var length := rng.randf_range(0.8, 2.4)

		var shaft := TownParts.cylinder(
			self, "Femur%d" % i, at + Vector3(0, 0.16, 0),
			rng.randf_range(0.07, 0.12), rng.randf_range(0.09, 0.15),
			length, bone, Vector3(deg_to_rad(90.0), rng.randf() * TAU, 0.0), 7
		)
		shaft.name = "Femur%d" % i

		if i % 3 == 0:
			TownParts.sphere(
				self, "Skull%d" % i, at + Vector3(0, 0.22, 0.4),
				0.24, 0.34, bone_dark
			)
			for side in [-1.0, 1.0]:
				TownParts.sphere(
					self, "EyeSocket%d_%d" % [i, 0 if side < 0 else 1],
					at + Vector3(side * 0.08, 0.25, 0.62),
					0.05, 0.08, bone_dark
				)


func _dead_trees(material: Material) -> void:
	for i in 6:
		var angle := TAU * float(i) / 6.0 + 0.3
		var at := Vector3(cos(angle) * 21.0, 0.0, sin(angle) * 21.0)
		TownParts.cylinder(
			self, "DeadTrunk%d" % i, at + Vector3(0, 2.0, 0),
			0.16, 0.3, 4.0, material, Vector3(0, 0, deg_to_rad(4.0)), 7
		)
		for branch in 3:
			var side := -1.0 if branch % 2 == 0 else 1.0
			TownParts.cylinder(
				self, "DeadBranch%d_%d" % [i, branch],
				at + Vector3(side * 0.5, 2.6 + branch * 0.4, 0),
				0.06, 0.1, 1.4, material,
				Vector3(0, 0, side * deg_to_rad(55.0)), 6
			)


func _hounds() -> void:
	for i in 2:
		var hound := MarrowHound.new()
		hound.name = "MarrowHound%d" % i
		hound.save_id = StringName("bone.hound.%d" % i)
		add_child(hound)
		hound.position = Vector3(-6.0 + float(i) * 12.0, 0.0, -4.0 - float(i) * 5.0)


func _shards() -> void:
	var spots := [
		Vector3(-8.0, 0.0, -5.0),
		Vector3(6.5, 0.0, -9.0),
		Vector3(-2.0, 0.0, -15.0),
		Vector3(10.0, 0.0, 2.0),
	]
	for index in spots.size():
		var node := GATHER_SCENE.instantiate() as GatherNode
		node.name = "BoneShard%d" % index
		node.save_id = StringName("bone.meadow.shard.%d" % index)
		node.kind = GatherNode.Kind.CROP
		node.required_tool_tag = &""
		node.hits_required = 1
		node.drop_item = &"item.bone_shard"
		node.drop_amount = 2
		node.regrow_days = 5
		node.verb = "Gather"
		node.missing_tool_hint = ""
		node.depleted_message = "The bone comes away clean"
		node.collision_radius = 0.5
		node.collision_height = 1.0
		add_child(node)
		node.position = spots[index]


func _chest() -> void:
	var chest := CHEST.instantiate() as Node3D
	chest.name = "MeadowChest"
	chest.position = Vector3(13.0, 0.0, -12.0)
	chest.rotation.y = deg_to_rad(-40.0)
	chest.set("save_id", &"bone.meadow.chest")
	chest.set("loot_id", &"item.heartstone")
	add_child(chest)


func _exit() -> void:
	var exit := Area3D.new()
	exit.name = "ExitDoor"
	exit.position = Vector3(0, 1.1, 8.5)
	exit.collision_layer = 0
	exit.collision_mask = 2
	exit.set_script(EXIT_SCRIPT)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 2.4, 1.4)
	shape.shape = box
	exit.add_child(shape)
	add_child(exit)

	# The arch the player came through, and the way back.
	for side in [-1.0, 1.0]:
		TownParts.cylinder(
			self, "GatePost", Vector3(side * 1.9, 1.6, 9.4),
			0.22, 0.3, 3.2, TownParts.material(Color(0.86, 0.84, 0.75, 1), 0.9),
			Vector3(0, 0, side * deg_to_rad(6.0)), 8
		)
	TownParts.box(
		self, "GateLintel", Vector3(0, 3.2, 9.4),
		Vector3(4.4, 0.35, 0.35), TownParts.material(Color(0.8, 0.78, 0.69, 1), 0.9)
	)


func _lights() -> void:
	for i in 3:
		var light := OmniLight3D.new()
		light.name = "MeadowLight%d" % i
		light.position = Vector3(-8.0 + float(i) * 8.0, 4.0, -6.0 + float(i) * 8.0)
		light.light_color = Color(1.0, 0.97, 0.88, 1)
		light.light_energy = 0.5
		light.omni_range = 12.0
		light.shadow_enabled = false
		add_child(light)
