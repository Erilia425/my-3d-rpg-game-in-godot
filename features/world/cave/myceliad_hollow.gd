extends Node3D
## The Myceliad Hollow: the Guardian's chamber and the first room of the Deep
## Network.
##
## Built from primitives, like the cave generator, but authored: this is a boss
## room, so its shape must not change between visits. It is entered through the
## fungal sinkhole in the town (an `AreaGate` with `interior = true`), and its
## own exit returns the player to that doorstep.
##
## The Guardian, the two root vents and the exit are authored nodes; only the
## rock, the mushrooms and the spores are generated here.

const EXIT_SCRIPT := preload("res://features/world/interiors/interior_exit.gd")
const CHEST := preload("res://features/interaction/chest.tscn")

const RADIUS := 15.0
const HEIGHT := 6.0
const DEEP_SCENE := "res://features/world/cave/deep_network.tscn"

var _rock: StandardMaterial3D
var _rock_dark: StandardMaterial3D
var _cap: StandardMaterial3D
var _stalk: StandardMaterial3D
var _glow: StandardMaterial3D
var _spore: StandardMaterial3D
var _deep_gate: AreaGate = null
var _deep_poll := 0.0


func _ready() -> void:
	Game.set_state(Game.State.PLAYING)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_materials()
	_environment()
	_shell()
	_fungi()
	_lights()
	_exit()
	_guardian_vents()
	_loot()
	TownParts.merge_children(self)
	# The Deep Network arch is a set of nodes and a gate that changes state, so
	# it is built after the merge.
	_deep_arch()


func _materials() -> void:
	_rock = TownParts.material(Color(0.26, 0.24, 0.29, 1), 0.98)
	_rock_dark = TownParts.material(Color(0.12, 0.11, 0.14, 1), 1.0)
	_cap = TownParts.material(Color(0.5, 0.34, 0.24, 1), 0.95)
	_stalk = TownParts.material(Color(0.82, 0.78, 0.66, 1), 0.92)
	_glow = TownParts.material(Color(0.6, 0.95, 0.45, 1), 0.35, 2.2)
	_spore = TownParts.material(Color(0.75, 1.0, 0.6, 0.85), 0.4, 1.6)
	_spore.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.01, 0.012, 0.01, 1)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.18, 0.22, 0.17, 1)
	environment.ambient_light_energy = 0.22
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.06, 0.09, 0.06, 1)
	environment.fog_density = 0.045
	environment.fog_sky_affect = 0.0

	var world := WorldEnvironment.new()
	world.name = "HollowEnvironment"
	world.environment = environment
	add_child(world)


func _shell() -> void:
	TownParts.box(
		self, "Floor", Vector3(0, -0.3, 0),
		Vector3(RADIUS * 2.0 + 2.0, 0.6, RADIUS * 2.0 + 2.0), _rock_dark
	)
	TownParts.collision(
		self, Vector3(RADIUS * 2.0 + 2.0, 0.6, RADIUS * 2.0 + 2.0), Vector3(0, -0.3, 0)
	)
	TownParts.box(
		self, "Ceiling", Vector3(0, HEIGHT + 0.3, 0),
		Vector3(RADIUS * 2.0 + 2.0, 0.6, RADIUS * 2.0 + 2.0), _rock
	)
	TownParts.collision(
		self, Vector3(RADIUS * 2.0 + 2.0, 0.6, RADIUS * 2.0 + 2.0),
		Vector3(0, HEIGHT + 0.3, 0)
	)

	var segments := 26
	for i in segments:
		var angle := TAU * float(i) / float(segments)
		var at := Vector3(cos(angle) * RADIUS, HEIGHT * 0.5, sin(angle) * RADIUS)
		var size := Vector3(4.4, HEIGHT, 3.4)
		TownParts.box(self, "Wall%d" % i, at, size, _rock)
		TownParts.collision(self, size, at)


func _fungi() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261114

	for i in 18:
		var angle := rng.randf() * TAU
		var distance := rng.randf_range(4.0, RADIUS - 3.0)
		var at := Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
		var height := rng.randf_range(0.6, 2.6)
		var radius := rng.randf_range(0.18, 0.5)

		TownParts.cylinder(
			self, "Stem%d" % i, at + Vector3(0, height * 0.5, 0),
			radius * 0.55, radius * 0.7, height, _stalk, Vector3.ZERO, 8
		)
		var dome := TownParts.sphere(
			self, "Dome%d" % i, at + Vector3(0, height, 0),
			radius * 2.3, radius * 0.9, _cap
		)
		dome.scale = Vector3(1.0, 0.45, 1.0)

	# Glowing spore clusters, low to the ground.
	for i in 14:
		var angle := rng.randf() * TAU
		var distance := rng.randf_range(3.0, RADIUS - 2.0)
		var at := Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
		for j in 3:
			TownParts.sphere(
				self, "Spore%d_%d" % [i, j],
				at + Vector3(rng.randf_range(-0.4, 0.4), 0.2 + j * 0.16, rng.randf_range(-0.4, 0.4)),
				rng.randf_range(0.06, 0.12), 0.16, _spore
			)

	var floor_light := OmniLight3D.new()
	floor_light.name = "SporeLight"
	floor_light.position = Vector3(0, 2.4, 2.0)
	floor_light.light_color = Color(0.6, 0.95, 0.5, 1)
	floor_light.light_energy = 1.3
	floor_light.omni_range = 12.0
	floor_light.shadow_enabled = false
	add_child(floor_light)


func _lights() -> void:
	for i in 3:
		var angle := TAU * float(i) / 3.0
		var light := OmniLight3D.new()
		light.name = "HollowLight%d" % i
		light.position = Vector3(cos(angle) * 7.0, 4.2, sin(angle) * 7.0)
		light.light_color = Color(0.92, 0.8, 0.55, 1)
		light.light_energy = 1.2
		light.omni_range = 14.0
		light.shadow_enabled = false
		add_child(light)


## Two root vents: one in the open, one behind the Guardian's mound. Root
## Listening reveals them; a Rootwick Lantern reads them.
func _guardian_vents() -> void:
	var near := RootVent.new()
	near.name = "RootVentNear"
	near.save_id = &"myceliad.vent.near"
	near.memory_title = "The First Cut"
	near.memory_lines = PackedStringArray(
		[
			"The network remembers being severed here, and the memory is still sore.",
			"Something wearing a blade walked through twice. The second time it did not stop to listen.",
		]
	)
	add_child(near)
	near.position = Vector3(5.6, 0.05, 3.2)

	var deep := RootVent.new()
	deep.name = "RootVentDeep"
	deep.save_id = &"myceliad.vent.deep"
	deep.memory_title = "What Waits Below"
	deep.memory_lines = PackedStringArray(
		[
			"Past the Guardian's chamber the roots go down further than the Hollow has cellars.",
			"Something down there is answering, slowly, the way an old person answers a door.",
			"Restore the warden and it will let you through.",
		]
	)
	deep.reward_items = [&"item.heartspore", &"item.living_mycelium", &"item.guardians_cap"]
	deep.reward_amounts = [3, 3, 1]
	add_child(deep)
	deep.position = Vector3(-5.2, 0.05, -6.4)


func _loot() -> void:
	var chest := CHEST.instantiate() as Node3D
	chest.name = "SporeStaffChest"
	chest.position = Vector3(5.4, 0.05, -33.0)
	chest.rotation.y = deg_to_rad(-90.0)
	chest.set("save_id", &"myceliad.spore_staff_chest")
	chest.set("loot_id", &"item.spore_staff")
	add_child(chest)


func _exit() -> void:
	var exit := Area3D.new()
	exit.name = "ExitDoor"
	exit.position = Vector3(0, 1.1, 13.4)
	exit.collision_layer = 0
	exit.collision_mask = 2
	exit.set_script(EXIT_SCRIPT)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 2.2, 1.4)
	shape.shape = box
	exit.add_child(shape)
	add_child(exit)

	# A lit way out, so the chamber reads as entered rather than sealed.
	TownParts.box(
		self, "ExitGlow", Vector3(0, 1.2, 14.1),
		Vector3(2.4, 2.4, 0.12), _glow
	)
	var light := OmniLight3D.new()
	light.name = "ExitLight"
	light.position = Vector3(0, 1.8, 13.6)
	light.light_color = Color(1.0, 0.9, 0.7, 1)
	light.light_energy = 1.4
	light.omni_range = 7.0
	light.shadow_enabled = false
	add_child(light)


## A sealed arch behind the Guardian. It is visible from the first visit, so the
## player knows there is something further down, and it opens only for a
## restored Guardian (`world.myceliad.deep_network_open`).
func _deep_arch() -> void:
	var stone := TownParts.material(Color(0.3, 0.29, 0.32, 1), 0.98)
	var root := TownParts.material(Color(0.3, 0.42, 0.28, 1), 0.95)

	for side in [-1.0, 1.0]:
		var at := Vector3(side * 1.8, 1.35, -13.4)
		TownParts.box(self, "DeepPost", at, Vector3(0.6, 2.7, 0.8), stone)
		TownParts.collision(self, Vector3(0.6, 2.7, 0.8), at)
	TownParts.box(
		self, "DeepLintel", Vector3(0, 2.85, -13.4),
		Vector3(4.2, 0.5, 0.9), stone
	)
	TownParts.collision(self, Vector3(4.2, 0.5, 0.9), Vector3(0, 2.85, -13.4))

	# The seal itself: a wall of woven root that has to be removed, not walked
	# through. It is a body so the arch really is closed before the reward.
	var seal := StaticBody3D.new()
	seal.name = "DeepSeal"
	seal.collision_layer = 17
	seal.collision_mask = 0
	seal.position = Vector3(0, 1.35, -13.4)

	var mesh := MeshInstance3D.new()
	mesh.name = "SealMesh"
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(3.0, 2.7, 0.35)
	mesh.mesh = box_mesh
	mesh.material_override = root
	seal.add_child(mesh)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 2.7, 0.45)
	shape.shape = box
	seal.add_child(shape)
	add_child(seal)

	var label := Label3D.new()
	label.name = "DeepSign"
	label.text = "The Deep Network — sealed"
	label.position = Vector3(0, 3.45, -13.0)
	label.font_size = 34
	label.pixel_size = 0.0038
	label.outline_size = 12
	label.modulate = Color(0.72, 0.9, 0.64, 1)
	label.outline_modulate = Color(0.04, 0.07, 0.03, 1)
	add_child(label)


## Polled rather than set once, because `BossRewards` is applied after the scene
## loads. Half a second is invisible to the player.
func _process(delta: float) -> void:
	if _deep_gate != null:
		return
	_deep_poll -= delta
	if _deep_poll > 0.0:
		return
	_deep_poll = 0.5
	if BossRewards.has_world_flag(&"world.myceliad.deep_network_open"):
		_open_deep_gate()


func _open_deep_gate() -> void:
	if _deep_gate != null:
		return

	var seal := get_node_or_null("DeepSeal")
	if seal != null:
		seal.queue_free()

	var label := get_node_or_null("DeepSign") as Label3D
	if label != null:
		label.text = "The Deep Network"

	var gate := AreaGate.new()
	gate.name = "DeepGate"
	gate.target_scene = DEEP_SCENE
	gate.interior = true
	gate.position = Vector3(0, 1.1, -13.4)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 2.4, 1.2)
	shape.shape = box
	gate.add_child(shape)
	add_child(gate)
	_deep_gate = gate

	var light := OmniLight3D.new()
	light.name = "DeepLight"
	light.position = Vector3(0, 1.8, -13.8)
	light.light_color = Color(0.7, 1.0, 0.6, 1)
	light.light_energy = 1.2
	light.omni_range = 7.0
	light.shadow_enabled = false
	add_child(light)

	Events.notification_requested.emit("Somewhere behind the Guardian, the roots open a way down.")
