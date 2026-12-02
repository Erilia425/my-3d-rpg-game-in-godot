extends Node3D
## The Deep Network: three rooms of the Myceliad behind the Guardian's chamber.
##
## The descent is authored, not generated, because it is a reward and its shape
## should be the same every visit. It is reached through the hollow's `DeepGate`,
## which only opens for a Guardian that was **restored**
## (`world.myceliad.deep_network_open`), and its exit returns to the hollow.
##
## The three rooms are one rectangular shell divided by two rib walls with a
## doorway in each, so the descent reads as a place rather than three boxes:
##   1. the listening chamber (a root vent and a silk memory),
##   2. the river chamber (water, and a spore bloom blocking the way),
##   3. the ancient chamber (the pillar, two blooms, the deepest vent).
##
## The blooms are the Rootheart's use outside root vents: only a Rootheart can
## settle them, and the first one physically blocks the second room.

const EXIT_SCRIPT := preload("res://features/world/interiors/interior_exit.gd")

const HALF_W := 6.0
const HEIGHT := 4.0
const Z_START := 3.0
const Z_END := -58.0
const DOOR_HALF := 1.6

var _rock: StandardMaterial3D
var _rock_dark: StandardMaterial3D
var _moss: StandardMaterial3D
var _cap: StandardMaterial3D
var _stem: StandardMaterial3D
var _glow: StandardMaterial3D
var _water: StandardMaterial3D
var _blooms: Array[SporeBloom] = []
var _door_seal: StaticBody3D = null
var _door_poll := 0.0


func _ready() -> void:
	Game.set_state(Game.State.PLAYING)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_materials()
	_environment()
	_shell()
	_rooms()
	_content()
	_lights()
	_exit()
	TownParts.merge_children(self)


func _materials() -> void:
	_rock = TownParts.material(Color(0.24, 0.25, 0.22, 1), 0.98)
	_rock_dark = TownParts.material(Color(0.11, 0.12, 0.1, 1), 1.0)
	_moss = TownParts.material(Color(0.3, 0.44, 0.28, 1), 0.95)
	_cap = TownParts.material(Color(0.52, 0.4, 0.26, 1), 0.94)
	_stem = TownParts.material(Color(0.82, 0.8, 0.68, 1), 0.9)
	_glow = TownParts.material(Color(0.62, 0.98, 0.5, 1), 0.35, 2.2)
	_water = TownParts.material(Color(0.16, 0.3, 0.34, 0.6), 0.15)
	_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.008, 0.011, 0.009, 1)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.16, 0.22, 0.17, 1)
	environment.ambient_light_energy = 0.2
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.05, 0.09, 0.06, 1)
	environment.fog_density = 0.04
	environment.fog_sky_affect = 0.0

	var world := WorldEnvironment.new()
	world.name = "DeepEnvironment"
	world.environment = environment
	add_child(world)


func _shell() -> void:
	var length := Z_START - Z_END
	var middle := (Z_START + Z_END) * 0.5
	var size := Vector3(HALF_W * 2.0 + 0.8, 0.6, length)

	TownParts.box(self, "Floor", Vector3(0, -0.3, middle), size, _rock_dark)
	TownParts.collision(self, size, Vector3(0, -0.3, middle))
	TownParts.box(self, "Ceiling", Vector3(0, HEIGHT + 0.3, middle), size, _rock)
	TownParts.collision(self, size, Vector3(0, HEIGHT + 0.3, middle))

	for side in [-1.0, 1.0]:
		var wall := Vector3(0.4, HEIGHT, length)
		var at := Vector3(side * (HALF_W + 0.2), HEIGHT * 0.5, middle)
		TownParts.box(self, "WallSide", at, wall, _rock)
		TownParts.collision(self, wall, at)

	for z in [Z_START + 0.2, Z_END - 0.2]:
		var wall := Vector3(HALF_W * 2.0 + 0.8, HEIGHT, 0.4)
		TownParts.box(self, "WallEnd", Vector3(0, HEIGHT * 0.5, z), wall, _rock)
		TownParts.collision(self, wall, Vector3(0, HEIGHT * 0.5, z))

	# Two rib walls, each with one doorway in the middle. The third rib holds the
	# door to the fourth room.
	for z in [-12.0, -26.0, -42.0]:
		var width := HALF_W - DOOR_HALF
		for side in [-1.0, 1.0]:
			var at := Vector3(side * (DOOR_HALF + width * 0.5), HEIGHT * 0.5, z)
			var rib := Vector3(width, HEIGHT, 0.4)
			TownParts.box(self, "Rib", at, rib, _rock)
			TownParts.collision(self, rib, at)
		TownParts.box(
			self, "RibLintel", Vector3(0, HEIGHT - 0.3, z),
			Vector3(DOOR_HALF * 2.0, 0.6, 0.4), _rock
		)
		TownParts.collision(
			self, Vector3(DOOR_HALF * 2.0, 0.6, 0.4), Vector3(0, HEIGHT - 0.3, z)
		)


## Room markers, so the three parts are visible in the scene tree and a test can
## count them.
func _rooms() -> void:
	for data in [
		{"name": "RoomA", "z": -5.0},
		{"name": "RoomB", "z": -19.0},
		{"name": "RoomC", "z": -33.0},
		{"name": "RoomD", "z": -49.0},
	]:
		var marker := Node3D.new()
		marker.name = data["name"]
		marker.position = Vector3(0, 0.0, data["z"])
		add_child(marker)


func _content() -> void:
	# --- room 1: the listening chamber -----------------------------------
	_add_vent(
		"DeepVentListen", &"deep.vent.listen", Vector3(-3.6, 0.05, -5.4),
		"The Listening Floor",
		PackedStringArray(
			[
				"The floor here is not stone. It is old mycelium pressed flat by centuries of feet.",
				"Every step the Hollow takes passes through this room, and the network counts them.",
			]
		)
	)
	_add_cache(
		"DeepCacheFirst", &"deep.cache.first", Vector3(3.8, 0.05, -8.0),
		"The First Warden's Name",
		PackedStringArray(
			[
				"The Guardian has had other names. This room remembers three of them.",
				"The first was not a name a person would use. It was a sound the roots made when the warden was grown.",
			]
		),
		[&"item.heartspore", &"item.marrow_silk", &"item.guardians_cap"], [3, 2, 1]
	)
	_mushrooms(Vector3(-3.0, 0.0, -7.5), 5)
	_mushrooms(Vector3(4.0, 0.0, -4.0), 4)

	# --- room 2: the river chamber ---------------------------------------
	TownParts.box(
		self, "DeepWater", Vector3(0, 0.02, -19.0),
		Vector3(HALF_W * 2.0 - 1.0, 0.04, 10.0), _water
	)
	for i in 5:
		var z := -15.0 - float(i) * 1.8
		TownParts.sphere(
			self, "RiverStone%d" % i, Vector3(-2.6 + float(i % 3) * 2.0, 0.12, z),
			0.3, 0.4, _rock
		)
	_mushrooms(Vector3(-4.6, 0.0, -21.0), 6)
	_mushrooms(Vector3(4.4, 0.0, -16.5), 5)

	# The blocker: wide enough to fill the rib doorway.
	var blocker := SporeBloom.new()
	blocker.name = "DeepBloomGate"
	blocker.save_id = &"deep.bloom.gate"
	blocker.block_size = Vector3(DOOR_HALF * 2.0 + 0.3, 1.9, 0.9)
	add_child(blocker)
	blocker.position = Vector3(0, 0.0, -12.4)
	_blooms.append(blocker)

	var lurker_b := FungalLurker.new()
	lurker_b.name = "DeepLurkerB"
	lurker_b.save_id = &"deep.lurker.b"
	add_child(lurker_b)
	lurker_b.position = Vector3(-4.2, 0.0, -21.0)

	# --- room 3: the ancient chamber -------------------------------------
	TownParts.cylinder(
		self, "DeepPillar", Vector3(0, HEIGHT * 0.5, -33.0),
		1.15, 1.5, HEIGHT, _rock, Vector3.ZERO, 10
	)
	TownParts.collision(
		self, Vector3(2.4, HEIGHT, 2.4), Vector3(0, HEIGHT * 0.5, -33.0)
	)
	for i in 7:
		var angle := TAU * float(i) / 7.0
		TownParts.sphere(
			self, "PillarGrowth%d" % i,
			Vector3(cos(angle) * 1.2, 0.6 + float(i % 4) * 0.7, -33.0 + sin(angle) * 1.2),
			0.34, 0.5, _moss
		)

	var side_a := SporeBloom.new()
	side_a.name = "DeepBloomLeft"
	side_a.save_id = &"deep.bloom.left"
	add_child(side_a)
	side_a.position = Vector3(-3.2, 0.0, -30.5)
	_blooms.append(side_a)

	var side_b := SporeBloom.new()
	side_b.name = "DeepBloomRight"
	side_b.save_id = &"deep.bloom.right"
	add_child(side_b)
	side_b.position = Vector3(3.0, 0.0, -35.5)
	_blooms.append(side_b)

	_add_vent(
		"DeepVentWarden", &"deep.vent.warden", Vector3(0.0, 0.05, -38.6),
		"What the Warden Was For",
		PackedStringArray(
			[
				"The Guardian was grown to keep one thing separate from the rest of the network: the Hollow.",
				"Not to hide it. To keep the Hollow's worries from reaching the roots that go further down.",
				"Restoring the warden did not open that door. It made the roots willing to show you where it is.",
			]
		)
	)
	_add_cache(
		"DeepCacheLast", &"deep.cache.last", Vector3(4.2, 0.05, -39.0),
		"The Door Under Everything",
		PackedStringArray(
			[
				"There is a fourth room. The warden kept it, and the roots will not say its name yet.",
				"Three blooms hold the way shut. Settle all three and the root door will let you through.",
			]
		),
		[&"item.marrow_silk", &"item.heartspore", &"item.memory_honey"], [4, 4, 3]
	)
	_door_seal_build()
	# --- room 4: the door under everything -------------------------------
	# A colossal stone door, older than the Guardian, that this slice can show
	# but not open. It is the promise the room C cache makes.
	TownParts.box(
		self, "DeepDoor", Vector3(0, 1.9, -56.2),
		Vector3(9.4, 3.8, 0.8), _rock_dark
	)
	TownParts.collision(
		self, Vector3(9.4, 3.8, 0.8), Vector3(0, 1.9, -56.2)
	)
	for i in 3:
		TownParts.cylinder(
			self, "DoorRing%d" % i, Vector3(0, 1.9, -55.7),
			1.9 + float(i) * 0.7, 1.9 + float(i) * 0.7, 0.08,
			_moss, Vector3(PI * 0.5, 0.0, 0.0), 18
		)
	TownParts.box(
		self, "DoorSeam", Vector3(0, 1.9, -55.72),
		Vector3(0.12, 3.2, 0.06), _glow
	)

	var door_label := Label3D.new()
	door_label.name = "DoorLabel"
	door_label.text = "The Door Under Everything"
	door_label.position = Vector3(0, 4.3, -55.4)
	door_label.font_size = 38
	door_label.pixel_size = 0.004
	door_label.outline_size = 12
	door_label.modulate = Color(0.7, 0.95, 0.62, 1)
	door_label.outline_modulate = Color(0.03, 0.06, 0.03, 1)
	add_child(door_label)

	var lurker_d := FungalLurker.new()
	lurker_d.name = "DeepLurkerD"
	lurker_d.save_id = &"deep.lurker.d"
	add_child(lurker_d)
	lurker_d.position = Vector3(3.6, 0.0, -47.5)

	_add_vent(
		"DeepVentDoor", &"deep.vent.door", Vector3(0.0, 0.05, -52.0),
		"The Door Under Everything",
		PackedStringArray(
			[
				"The roots will not describe what is behind this door. They only say it is not a room.",
				"It is older than the Guardian and older than the Myceliad's memory of itself.",
				"The seam is warm. Something on the other side is holding it shut from the inside.",
			]
		)
	)
	_add_cache(
		"DeepCacheDoor", &"deep.cache.door", Vector3(-4.4, 0.05, -49.0),
		"A Name for the Fourth Room",
		PackedStringArray(
			[
				"Three blooms settle the root door, and the root door opens onto the fourth room.",
				"The room is not empty. It has been waiting with the patience of something that does not count time.",
				"This slice ends here. The door does not.",
			]
		),
		[&"item.strong_rootheart", &"item.heartspore", &"item.living_mycelium"], [1, 5, 5]
	)
	_add_cache(
		"DeepCacheCommonTable", &"deep.cache.common_table", Vector3(3.6, 0.05, -47.5),
		"The Common Table's Answer",
		PackedStringArray(
			[
				"It tells the Myceliad that it is mending the cut. It is not lying: the connections it makes are real, and the forest remembers again.",
				"But its kindness has no stopping point. It cannot understand why anyone would choose grief over forgetting, or a finite life over being held by everyone.",
				"Fern refused it. 'Because I need to know where I end,' they said. The Table was sincerely confused: 'You are already connected. Why do you keep leaving?'",
				"A restoration that cannot tell when to stop is still a restoration. Watch the roots after the Guardian kneels.",
			]
		),
		[&"item.living_mycelium", &"item.heartspore", &"item.memory_honey"], [4, 4, 2]
	)
	_add_cache(
		"DeepCacheDelayProtocol", &"deep.cache.delay_protocol", Vector3(0.4, 0.05, -52.5),
		"The Delay Protocol",
		PackedStringArray(
			[
				"A room older than the settlement. The words are cut into the stone in a hand that was not trying to be read.",
				"THE CHILD SURVIVED. CORRECTION FAILED. BEGIN DELAY PROTOCOL. DESIGNATION ASSIGNED: FERN.",
				"Before that there were the Bone Accountants. They built a system to force a classification on what could not be classified — an ending, a name, a place in the book. It worked for about three minutes.",
				"What failed did not break the world. It left the Margins: thin places where the old attempt still shows through. Fern is a success, not a mistake — a shape built to keep something unfinished from being forced to end.",
				"Whether the First Child was ever only one child is not written here. The stone stops at the designation.",
			]
		),
		[&"item.memory_thread", &"item.memory_honey", &"item.hearth_silk_thread"], [1, 2, 3]
	)
	_mushrooms(Vector3(4.0, 0.0, -50.0), 6)
	_mushrooms(Vector3(-4.8, 0.0, -54.0), 5)


## The root door between rooms 3 and 4. Solid until every bloom in the descent
## is settled; the fourth room is the reward for calming, not for killing.
func _door_seal_build() -> void:
	var seal := StaticBody3D.new()
	seal.name = "DeepDoorSeal"
	seal.collision_layer = 17
	seal.collision_mask = 0
	seal.position = Vector3(0, HEIGHT * 0.5, -42.0)

	var mesh := MeshInstance3D.new()
	mesh.name = "SealMesh"
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(DOOR_HALF * 2.0 + 0.2, HEIGHT, 0.35)
	mesh.mesh = box_mesh
	mesh.material_override = _moss
	seal.add_child(mesh)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(DOOR_HALF * 2.0 + 0.3, HEIGHT, 0.45)
	shape.shape = box
	seal.add_child(shape)
	add_child(seal)
	_door_seal = seal


## All three blooms settled, the root door goes slack.
func _process(delta: float) -> void:
	if _door_seal == null:
		return
	_door_poll -= delta
	if _door_poll > 0.0:
		return
	_door_poll = 0.5

	for bloom in _blooms:
		if not is_instance_valid(bloom) or not bloom.calmed:
			return
	_open_door()


func _open_door() -> void:
	if _door_seal != null:
		_door_seal.queue_free()
		_door_seal = null

	var light := OmniLight3D.new()
	light.name = "DoorLight"
	light.position = Vector3(0, 2.0, -43.0)
	light.light_color = Color(0.7, 1.0, 0.6, 1)
	light.light_energy = 1.4
	light.omni_range = 9.0
	light.shadow_enabled = false
	add_child(light)

	Events.notification_requested.emit("The root door settles. The fourth room is open.")


func _add_vent(
	node_name: String, save_id: StringName, at: Vector3,
	title: String, lines: PackedStringArray
) -> void:
	var vent := RootVent.new()
	vent.name = node_name
	vent.save_id = save_id
	vent.memory_title = title
	vent.memory_lines = lines
	add_child(vent)
	vent.position = at


func _add_cache(
	node_name: String, save_id: StringName, at: Vector3,
	title: String, lines: PackedStringArray,
	items: Array[StringName], amounts: Array[int]
) -> void:
	var cache := ThreadCache.new()
	cache.name = node_name
	cache.save_id = save_id
	cache.memory_title = title
	cache.memory_lines = lines
	cache.reward_items = items
	cache.reward_amounts = amounts
	if save_id == &"deep.cache.delay_protocol":
		cache.set("lore_entry", &"lore.first_child.delay_protocol")
	add_child(cache)
	cache.position = at


func _mushrooms(at: Vector3, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.z * 100.0) + count
	for i in count:
		var angle := TAU * float(i) / float(count)
		var radius := rng.randf_range(0.4, 1.4)
		var height := rng.randf_range(0.35, 1.0)
		var base := at + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		TownParts.cylinder(
			self, "DeepStem", base + Vector3(0, height * 0.5, 0),
			0.07, 0.1, height, _stem, Vector3.ZERO, 7
		)
		var cap := TownParts.sphere(
			self, "DeepCap", base + Vector3(0, height, 0),
			0.24, 0.14, _cap
		)
		cap.scale = Vector3(1.0, 0.45, 1.0)


func _lights() -> void:
	for i in 4:
		var light := OmniLight3D.new()
		light.name = "DeepLight%d" % i
		light.position = Vector3(0, 3.3, -5.0 - float(i) * 14.0)
		light.light_color = Color(0.72, 0.95, 0.64, 1) if i != 1 else Color(0.6, 0.85, 0.95, 1)
		light.light_energy = 1.15
		light.omni_range = 15.0
		light.shadow_enabled = false
		add_child(light)


func _exit() -> void:
	var exit := Area3D.new()
	exit.name = "ExitDoor"
	exit.position = Vector3(0, 1.1, 2.1)
	exit.collision_layer = 0
	exit.collision_mask = 2
	exit.set_script(EXIT_SCRIPT)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 2.2, 1.2)
	shape.shape = box
	exit.add_child(shape)
	add_child(exit)

	TownParts.box(
		self, "ExitGlow", Vector3(0, 1.2, 2.9),
		Vector3(2.4, 2.4, 0.12), _glow
	)
	var light := OmniLight3D.new()
	light.name = "ExitLight"
	light.position = Vector3(0, 1.8, 2.4)
	light.light_color = Color(1.0, 0.9, 0.7, 1)
	light.light_energy = 1.3
	light.omni_range = 7.0
	light.shadow_enabled = false
	add_child(light)
