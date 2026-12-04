extends Node3D
## The chapel undercroft: the reward behind Sister Holloway's bell rope.
##
## A small stone room under the altar with candles, a chest, and one memory
## stone. It is entered through `CryptDoor` in the chapel, which only opens when
## the bell quest was completed, and its exit returns to the chapel doorstep.

const EXIT_SCRIPT := preload("res://features/world/interiors/interior_exit.gd")
const CHEST := preload("res://features/interaction/chest.tscn")
const MEMORY_STONE := preload("res://features/magic/memory_stone.tscn")

const HALF := Vector3(4.0, 1.5, 5.0)

var _stone: StandardMaterial3D
var _stone_dark: StandardMaterial3D
var _candle: StandardMaterial3D
var _flame: StandardMaterial3D


func _ready() -> void:
	Game.set_state(Game.State.PLAYING)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_stone = TownParts.material(Color(0.34, 0.32, 0.34, 1), 0.98)
	_stone_dark = TownParts.material(Color(0.18, 0.17, 0.2, 1), 1.0)
	_candle = TownParts.material(Color(0.9, 0.86, 0.72, 1), 0.9)
	_flame = TownParts.material(Color(1.0, 0.86, 0.5, 1), 0.4, 2.0)

	_environment()
	_shell()
	_content()
	_lights()
	_exit()
	TownParts.merge_children(self)


func _environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.012, 0.01, 0.012, 1)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.22, 0.18, 0.18, 1)
	environment.ambient_light_energy = 0.2
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.08, 0.06, 0.06, 1)
	environment.fog_density = 0.05
	environment.fog_sky_affect = 0.0

	var world := WorldEnvironment.new()
	world.name = "CryptEnvironment"
	world.environment = environment
	add_child(world)


func _shell() -> void:
	var size := Vector3(HALF.x * 2.0, 0.4, HALF.z * 2.0)
	TownParts.box(self, "Floor", Vector3(0, -0.2, 0), size, _stone_dark)
	TownParts.collision(self, size, Vector3(0, -0.2, 0))
	TownParts.box(self, "Ceiling", Vector3(0, HALF.y * 2.0 + 0.2, 0), size, _stone)
	TownParts.collision(self, size, Vector3(0, HALF.y * 2.0 + 0.2, 0))

	for side in [-1.0, 1.0]:
		var wall := Vector3(0.4, HALF.y * 2.0, HALF.z * 2.0)
		var at := Vector3(side * (HALF.x + 0.2), HALF.y, 0)
		TownParts.box(self, "WallSide", at, wall, _stone)
		TownParts.collision(self, wall, at)

	var back := Vector3(HALF.x * 2.0 + 0.4, HALF.y * 2.0, 0.4)
	TownParts.box(self, "WallBack", Vector3(0, HALF.y, -HALF.z - 0.2), back, _stone)
	TownParts.collision(self, back, Vector3(0, HALF.y, -HALF.z - 0.2))

	# Front wall with a door gap for the way back up.
	var door_width := 2.0
	for side in [-1.0, 1.0]:
		var width := (HALF.x * 2.0 - door_width) * 0.5
		var at := Vector3(side * (door_width * 0.5 + width * 0.5), HALF.y, HALF.z + 0.2)
		TownParts.box(self, "WallFront", at, Vector3(width, HALF.y * 2.0, 0.4), _stone)
		TownParts.collision(self, Vector3(width, HALF.y * 2.0, 0.4), at)
	TownParts.box(
		self, "DoorLintel", Vector3(0, 2.55, HALF.z + 0.2),
		Vector3(door_width, 0.9, 0.4), _stone
	)
	TownParts.collision(
		self, Vector3(door_width, 0.9, 0.4), Vector3(0, 2.55, HALF.z + 0.2)
	)


func _content() -> void:
	# A chest of candles and silk, and the chapel's oldest memory.
	var chest := CHEST.instantiate() as StaticBody3D
	chest.name = "CryptChest"
	chest.set("save_id", &"room.chapel_crypt.chest")
	chest.set("loot_id", &"item.silk_candle")
	chest.set("amount", 2)
	add_child(chest)
	chest.position = Vector3(0, 0.05, -3.4)

	var stone := MEMORY_STONE.instantiate() as StaticBody3D
	stone.name = "CryptMemory"
	stone.set("save_id", &"room.chapel_crypt.memory")
	stone.set("memory_title", "The Bell That Was Cast Wrong")
	stone.set(
		"memory_text",
		"The chapel bell was cast from a mould meant for a smaller tower. "
		+ "It has always rung a note lower than the one the plans promised.\n\n"
		+ "The sexton kept the plans anyway. Sister Holloway keeps the rope."
	)
	add_child(stone)
	stone.position = Vector3(-2.4, 0.05, -1.2)

	# Candle stands along the walls.
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -3.2 + float(i) * 1.2
		var at := Vector3(side * (HALF.x - 0.6), 0.0, z)
		TownParts.cylinder(
			self, "Candlestick%d" % i, at + Vector3(0, 0.45, 0),
			0.05, 0.09, 0.9, _stone_dark, Vector3.ZERO, 6
		)
		TownParts.cylinder(
			self, "Candle%d" % i, at + Vector3(0, 1.0, 0),
			0.06, 0.06, 0.28, _candle, Vector3.ZERO, 6
		)
		TownParts.sphere(
			self, "Flame%d" % i, at + Vector3(0, 1.18, 0),
			0.04, 0.1, _flame
		)


func _lights() -> void:
	for i in 2:
		var light := OmniLight3D.new()
		light.name = "CryptLight%d" % i
		light.position = Vector3(0, 2.2, -2.0 + float(i) * 3.5)
		light.light_color = Color(1.0, 0.76, 0.46, 1)
		light.light_energy = 0.9
		light.omni_range = 7.0
		light.shadow_enabled = false
		add_child(light)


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
