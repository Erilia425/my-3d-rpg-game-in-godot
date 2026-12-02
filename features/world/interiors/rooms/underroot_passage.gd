extends Node3D
## The Underroot Passage: the first room behind Lirael's seal.
##
## Built from primitives like every interior, but made of rock instead of
## plaster. It is entered through the `UnderrootSeal` gate in the lair (which is
## `interior = true`), so walking back into the doorway returns the player to the
## lair through `Game.exit_interior()`.
##
## The room is deliberately small: one worked corridor, one niche, one silk
## memory. It is the proof that the seal opens somewhere real; a deeper
## Underroot map can extend it later without changing the gate or the save flag.

const EXIT_SCRIPT := preload("res://features/world/interiors/interior_exit.gd")

const HALF := Vector3(4.0, 1.7, 7.0)

var _rock: StandardMaterial3D
var _rock_dark: StandardMaterial3D
var _moss: StandardMaterial3D
var _glow: StandardMaterial3D


func _ready() -> void:
	Game.set_state(Game.State.PLAYING)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_materials()
	_environment()
	_shell()
	_dressing()
	_exit()
	_lights()
	TownParts.merge_children(self)


func _materials() -> void:
	_rock = TownParts.material(Color(0.28, 0.26, 0.3, 1), 0.98)
	_rock_dark = TownParts.material(Color(0.14, 0.13, 0.16, 1), 1.0)
	_moss = TownParts.material(Color(0.24, 0.38, 0.26, 1), 0.95)
	_glow = TownParts.material(Color(0.72, 0.66, 0.96, 1), 0.4, 2.2)


func _environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.01, 0.009, 0.014, 1)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.2, 0.18, 0.24, 1)
	environment.ambient_light_energy = 0.18
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.07, 0.06, 0.08, 1)
	environment.fog_density = 0.06
	environment.fog_sky_affect = 0.0

	var world := WorldEnvironment.new()
	world.name = "UnderrootEnvironment"
	world.environment = environment
	add_child(world)


## One corridor with a slightly wider niche at the far end.
func _shell() -> void:
	var size := Vector3(HALF.x * 2.0, 0.4, HALF.z * 2.0)
	TownParts.box(self, "Floor", Vector3(0, -0.2, 0), size, _rock_dark)
	TownParts.collision(self, size, Vector3(0, -0.2, 0))
	TownParts.box(self, "Ceiling", Vector3(0, HALF.y * 2.0 + 0.2, 0), size, _rock)
	TownParts.collision(self, size, Vector3(0, HALF.y * 2.0 + 0.2, 0))

	for side in [-1.0, 1.0]:
		var wall := Vector3(0.4, HALF.y * 2.0, HALF.z * 2.0)
		var at := Vector3(side * (HALF.x + 0.2), HALF.y, 0)
		TownParts.box(self, "WallSide", at, wall, _rock)
		TownParts.collision(self, wall, at)

	var back := Vector3(HALF.x * 2.0 + 0.4, HALF.y * 2.0, 0.4)
	TownParts.box(self, "WallBack", Vector3(0, HALF.y, -HALF.z - 0.2), back, _rock)
	TownParts.collision(self, back, Vector3(0, HALF.y, -HALF.z - 0.2))

	# The front wall keeps a doorway the exit area sits in.
	var door_width := 2.0
	for side in [-1.0, 1.0]:
		var width := (HALF.x * 2.0 - door_width) * 0.5
		var at := Vector3(side * (door_width * 0.5 + width * 0.5), HALF.y, HALF.z + 0.2)
		TownParts.box(
			self, "WallFront", at, Vector3(width, HALF.y * 2.0, 0.4), _rock
		)
		TownParts.collision(self, Vector3(width, HALF.y * 2.0, 0.4), at)
	TownParts.box(
		self, "DoorLintel", Vector3(0, 2.55, HALF.z + 0.2),
		Vector3(door_width, 0.9, 0.4), _rock
	)
	TownParts.collision(
		self, Vector3(door_width, 0.9, 0.4), Vector3(0, 2.55, HALF.z + 0.2)
	)


func _dressing() -> void:
	# Steps up to the niche, so the passage reads as worked by hands.
	for i in 3:
		var at := Vector3(0, 0.05 + float(i) * 0.03, -HALF.z + 2.1 + float(i) * 0.5)
		TownParts.box(
			self, "Step%d" % i, at,
			Vector3(3.6, 0.1 + float(i) * 0.06, 0.5), _rock
		)
		TownParts.collision(
			self, Vector3(3.6, 0.1 + float(i) * 0.06, 0.5), at
		)

	# Old timbers along the ceiling, the only wood down here.
	for i in 4:
		var z := -HALF.z + 1.6 + float(i) * 2.4
		TownParts.box(
			self, "Beam%d" % i, Vector3(0, HALF.y * 2.0 - 0.18, z),
			Vector3(HALF.x * 2.0 - 0.4, 0.24, 0.28), _rock_dark
		)

	for i in 9:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -HALF.z + 1.0 + float(i) * 1.4
		TownParts.sphere(
			self, "Root%d" % i,
			Vector3(side * (HALF.x - 0.35), 0.5 + float(i % 3) * 0.5, z),
			0.22, 0.7, _moss
		)

	# The memory this passage was kept for.
	var cache := ThreadCache.new()
	cache.name = "UnderrootCache"
	cache.save_id = &"room.underroot.cache"
	cache.memory_title = "The First Door"
	cache.memory_lines = PackedStringArray(
		[
			"This passage was cut before the oldest house in the Hollow.",
			"The first door in the village was hung on a frame of this rock, and the rock remembers the weight of it.",
			"Lirael did not build the passage. She found it, and remembered it into somewhere people could walk.",
		]
	)
	cache.reward_items = [&"item.marrow_silk", &"item.memory_honey", &"item.hearth_silk_thread"]
	cache.reward_amounts = [3, 2, 2]
	add_child(cache)
	cache.position = Vector3(0, 0.32, -HALF.z + 2.4)

	# A few pale crystals, so the far end is not a black box.
	for i in 6:
		var angle := TAU * float(i) / 6.0
		TownParts.cone(
			self, "Crystal%d" % i,
			Vector3(cos(angle) * 2.9, 0.45, -HALF.z + 3.4 + sin(angle) * 1.1),
			0.09, 0.55, _glow, 5
		)


func _lights() -> void:
	var entrance := OmniLight3D.new()
	entrance.name = "EntranceLight"
	entrance.position = Vector3(0, 2.2, HALF.z - 1.2)
	entrance.light_color = Color(1.0, 0.8, 0.55, 1)
	entrance.light_energy = 1.2
	entrance.omni_range = 8.0
	entrance.shadow_enabled = false
	add_child(entrance)

	var deep := OmniLight3D.new()
	deep.name = "NicheLight"
	deep.position = Vector3(0, 2.1, -HALF.z + 2.6)
	deep.light_color = Color(0.72, 0.68, 1.0, 1)
	deep.light_energy = 1.5
	deep.omni_range = 7.0
	deep.shadow_enabled = false
	add_child(deep)


## The way back to the lair. `interior_exit.gd` calls `Game.exit_interior()`,
## which returns the player to the seal's doorstep.
func _exit() -> void:
	var exit := Area3D.new()
	exit.name = "ExitDoor"
	exit.position = Vector3(0, 1.1, HALF.z + 0.9)
	exit.collision_layer = 0
	exit.collision_mask = 2
	exit.set_script(EXIT_SCRIPT)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 2.2, 1.2)
	shape.shape = box
	exit.add_child(shape)
	add_child(exit)
