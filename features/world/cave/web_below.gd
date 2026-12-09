extends Node3D
## The Web Below — stage 1 blockout.
##
## The first spider dungeon: a hand-authored chain of rooms under the Hollow.
## Stage 1 lays out the route, the two-key skeleton and the first three rooms;
## later rooms are plain geometry with their key doors and rewards in place.
## Nothing here changes the existing Spider Mother lair — that rework is a
## later, separately approved pass. See Shared_Lore/THE_WEB_BELOW.md.

const KEY_ONE := &"item.cave_key_one"
const KEY_TWO := &"item.cave_key_two"

const PICKUP_SCENE := preload("res://features/interaction/world_pickup.tscn")
const DOOR_SCENE := preload("res://features/interaction/locked_door.tscn")
const NOTE_SCRIPT := preload("res://features/interaction/cave_note.gd")
const TRIPWIRE_SCRIPT := preload("res://features/interaction/web_tripwire.gd")
const TRAPDOOR_SCENE := preload("res://features/world/cave/trapdoor_spider.tscn")
const BURN_SILK_SCRIPT := preload("res://features/interaction/burnable_silk.gd")
const RECOVERY_SCRIPT := preload("res://features/world/cave/chasm_recovery.gd")
const BOSS_SCENE := preload("res://features/world/cave/unremembered_child.tscn")
const EXIT_SCRIPT := preload("res://features/world/interiors/interior_exit.gd")
const STALKER_SCENE := preload("res://features/world/cave/threadstalker.tscn")
const THREADLING_SCENE := preload("res://features/world/cave/threadling.tscn")
const TEX_FIREPLACE := preload("res://assets/from_2d/sprites/fireplace.png")

## Direction is the side of the room the opening sits on: n = -z, s = +z,
## e = +x, w = -x. These match the hand-drawn route in the design document.
const ROOMS: Array = [
	{
		"name": "Old Foundations", "at": Vector3(0, 0, 0),
		"size": Vector2(16, 12), "open": ["n", "s"],
		"note": "The pale ones are not the ones you should fear. Leave their threads alone. The others have started nesting closer to the foundations.",
	},
	{
		"name": "Listening Tunnel", "at": Vector3(0, 0, -22),
		"size": Vector2(6, 20), "open": ["n", "s"],
	},
	{
		"name": "Burrow Hall", "at": Vector3(0, 0, -46),
		"size": Vector2(20, 16), "open": ["n", "s", "e"],
	},
	{
		"name": "Equipment Store", "at": Vector3(24, 0, -46),
		"size": Vector2(12, 10), "open": ["w"],
	},
	{
		"name": "Silkworks", "at": Vector3(0, 0, -70),
		"size": Vector2(16, 12), "open": ["n", "s"],
	},
	{
		"name": "Webbed Chasm", "at": Vector3(0, 0, -92),
		"size": Vector2(20, 20), "open": ["n", "s"], "floor": false,
	},
	{
		"name": "Last Threshold", "at": Vector3(0, 0, -114),
		"size": Vector2(12, 10), "open": ["n", "s"],
		"note": "It was only a little thing when we found it. It carried someone's laugh. It knew a lullaby. We should have left it alone.",
	},
	{
		"name": "The Nest", "at": Vector3(0, 0, -136),
		"size": Vector2(26, 22), "open": ["s"],
	},
	{
		"name": "Quiet Chamber", "at": Vector3(0, 0, -158),
		"size": Vector2(12, 10), "open": ["n"],
	},
]

const WALL_H := 4.0
const WALL_T := 0.4
const DOOR_GAP := 3.0

var _floor_mat: StandardMaterial3D
var _wall_mat: StandardMaterial3D
var _trim_mat: StandardMaterial3D


func _ready() -> void:
	_floor_mat = TownParts.material(Color(0.24, 0.21, 0.18, 1), 0.98)
	_wall_mat = TownParts.material(Color(0.33, 0.29, 0.25, 1), 0.98)
	_trim_mat = TownParts.material(Color(0.45, 0.36, 0.24, 1), 0.92)

	add_to_group(&"web_below")
	_build_environment()

	var shell := Node3D.new()
	shell.name = "Shell"
	add_child(shell)
	for room in ROOMS:
		_build_room(shell, room)
	_build_connectors(shell)
	_build_chasm(shell)

	_build_cave_art()
	_build_tripwire()
	_build_trapdoors()
	_build_keys_and_rewards()
	_build_doors()
	_build_burnable_silk()
	_build_arena()
	_build_reward_chamber()
	_build_stalkers()
	_build_notes()


## The cave had no lighting of its own, so every room rendered black. A dim
## ambient base plus one warm lamp per room keeps the blockout readable without
## washing out the violet spider-cave mood.
func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.014, 0.02, 1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.44, 0.42, 0.52)
	env.ambient_light_energy = 1.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.name = "CaveEnvironment"
	world.environment = env
	add_child(world)

	var tints: Array[Color] = [
		Color(1.0, 0.78, 0.5), Color(0.76, 0.7, 1.0), Color(1.0, 0.7, 0.58),
	]
	for i in ROOMS.size():
		var room: Dictionary = ROOMS[i]
		var at: Vector3 = room["at"]
		var light := OmniLight3D.new()
		light.name = "RoomLight%d" % i
		light.position = Vector3(at.x, 2.6, at.z)
		light.light_color = tints[i % tints.size()]
		light.light_energy = 2.4
		light.omni_range = maxf(14.0, float((room["size"] as Vector2).length()) * 1.2)
		light.shadow_enabled = false
		add_child(light)


## One rectangular room: floor, four walls with gaps where routes join, and a
## subtle strip of darker stone at the doorway so the exit reads at a glance.
func _build_room(parent: Node3D, room: Dictionary) -> void:
	var at: Vector3 = room["at"]
	var size: Vector2 = room["size"]
	var half := size * 0.5
	var holder := Node3D.new()
	holder.name = String(room["name"]).replace(" ", "")
	holder.position = at
	parent.add_child(holder)

	if bool(room.get("floor", true)):
		TownParts.box(holder, "Floor", Vector3(0, -0.2, 0), Vector3(size.x, 0.4, size.y), _floor_mat)
		TownParts.collision(holder, Vector3(size.x, 0.4, size.y), Vector3(0, -0.2, 0))

	var openings: Array = room.get("open", [])
	for side in ["n", "s", "e", "w"]:
		var gap := openings.has(side)
		match side:
			"n": _wall_run(holder, "WallN", Vector3(0, WALL_H * 0.5, -half.y),
				Vector3(size.x, WALL_H, WALL_T), gap, true)
			"s": _wall_run(holder, "WallS", Vector3(0, WALL_H * 0.5, half.y),
				Vector3(size.x, WALL_H, WALL_T), gap, true)
			"w": _wall_run(holder, "WallW", Vector3(-half.x, WALL_H * 0.5, 0),
				Vector3(WALL_T, WALL_H, size.y), gap, false)
			"e": _wall_run(holder, "WallE", Vector3(half.x, WALL_H * 0.5, 0),
				Vector3(WALL_T, WALL_H, size.y), gap, false)


## A wall is either solid or split into two pieces around a centred doorway.
func _wall_run(
	parent: Node3D, name: String, at: Vector3, size: Vector3, gap: bool, horizontal: bool
) -> void:
	if not gap:
		_wall_piece(parent, name, at, size)
		return
	var length := size.x if horizontal else size.z
	var remaining := maxf(length - DOOR_GAP, 0.5) * 0.5
	var offset := DOOR_GAP * 0.5 + remaining
	for side in [-1.0, 1.0]:
		var shift := Vector3(side * offset, 0.0, 0.0) if horizontal else Vector3(0.0, 0.0, side * offset)
		var piece := Vector3(remaining, size.y, size.z) if horizontal else Vector3(size.x, size.y, remaining)
		_wall_piece(parent, "%s%d" % [name, int(side)], at + shift, piece)
	# A lintel above the gap keeps the wall continuous from the ceiling down.
	var lintel_size := Vector3(DOOR_GAP, WALL_H - 2.4, size.z) if horizontal else Vector3(size.x, WALL_H - 2.4, DOOR_GAP)
	_wall_piece(parent, "%sLintel" % name, at + Vector3(0, 2.4, 0), lintel_size)


## Low floors between the rooms. Without these the player falls into the void
## in the gaps between blockout boxes, which would make the route untestable.
func _build_connectors(parent: Node3D) -> void:
	var links: Array = [
		[Vector3(0, 0, -9.0), Vector2(6, 6)],
		[Vector3(0, 0, -35.0), Vector2(6, 6)],
		[Vector3(14, 0, -46.0), Vector2(8, 4)],
		[Vector3(0, 0, -59.0), Vector2(6, 10)],
		[Vector3(0, 0, -79.0), Vector2(6, 6)],
		[Vector3(0, 0, -105.5), Vector2(6, 7)],
		[Vector3(0, 0, -122.0), Vector2(6, 6)],
		[Vector3(0, 0, -150.0), Vector2(6, 6)],
	]
	for i in links.size():
		var entry: Array = links[i]
		var at: Vector3 = entry[0]
		var size: Vector2 = entry[1]
		var holder := Node3D.new()
		holder.name = "Connector%d" % i
		holder.position = at
		parent.add_child(holder)
		TownParts.box(holder, "Floor", Vector3(0, -0.2, 0),
			Vector3(size.x, 0.4, size.y), _floor_mat)
		TownParts.collision(holder, Vector3(size.x, 0.4, size.y), Vector3(0, -0.2, 0))


## The chasm replaces one flat floor with small islands and a lower recovery
## ledge. A fall costs a short walk, never the run: an area returns the player
## to the near ledge after a moment, with the camera fade left alone.
func _build_chasm(parent: Node3D) -> void:
	var chasm := Node3D.new()
	chasm.name = "Chasm"
	chasm.position = Vector3(0, 0, -92)
	parent.add_child(chasm)

	_ledge(chasm, "NearLedge", Vector3(0, 0, 8), Vector3(8, 0.4, 6))
	_ledge(chasm, "FarLedge", Vector3(0, 0, -7.5), Vector3(8, 0.4, 5))
	_ledge(chasm, "RecoveryLedge", Vector3(0, -4, 0), Vector3(16, 0.4, 13))

	var stones: Array = [
		[Vector3(-2.0, 0.3, 4.0), Vector3(2.6, 0.4, 2.2)],
		[Vector3(3.0, 0.8, 1.0), Vector3(2.4, 0.4, 2.0)],
		[Vector3(-3.0, 1.2, -2.0), Vector3(2.2, 0.4, 2.0)],
		[Vector3(2.0, 0.6, -5.0), Vector3(2.4, 0.4, 2.0)],
	]
	for i in stones.size():
		var entry: Array = stones[i]
		_ledge(chasm, "Island%d" % i, entry[0], entry[1])

	# Hanging silk: one safe strand, one tension line that twangs if touched.
	var silk := TownParts.material(Color(0.82, 0.8, 0.86, 0.85), 0.95)
	for side in [-1.0, 1.0]:
		TownParts.cylinder(
			chasm, "HangingSilk%d" % int(side), Vector3(side * 3.0, 3.0, 0.0),
			0.02, 0.02, 6.0, silk, Vector3(0, 0, deg_to_rad(85.0)), 6
		)
	var trap := Area3D.new()
	trap.name = "ChasmTripwire"
	trap.position = Vector3(0, 0.7, 1.0)
	trap.set_script(TRIPWIRE_SCRIPT)
	trap.set("trigger_message", "A silk strand snaps taut above the chasm.")
	trap.set("flag_id", &"web_below.chasm_tripwire")
	chasm.add_child(trap)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.0, 1.4, 0.3)
	shape.shape = box
	trap.add_child(shape)

	var recovery := Area3D.new()
	recovery.name = "FallRecovery"
	recovery.position = Vector3(0, -3.4, 0)
	recovery.set_script(RECOVERY_SCRIPT)
	recovery.set("return_position", Vector3(0, 0.2, -82.0))
	chasm.add_child(recovery)
	var recovery_shape := CollisionShape3D.new()
	var recovery_box := BoxShape3D.new()
	recovery_box.size = Vector3(18.0, 1.0, 15.0)
	recovery_shape.shape = recovery_box
	recovery.add_child(recovery_shape)


func _ledge(parent: Node3D, name: String, at: Vector3, size: Vector3) -> void:
	TownParts.box(parent, name, at, size, _floor_mat)
	TownParts.collision(parent, size, at)


func _wall_piece(parent: Node3D, name: String, at: Vector3, size: Vector3) -> void:
	TownParts.box(parent, name, at, size, _wall_mat)
	# Walls are collision too. Without this the blockout had floors but no
	# barriers, so the player could walk straight through every wall and skip
	# both key doors.
	var body := parent.get_node_or_null("WallCollision") as StaticBody3D
	if body == null:
		body = StaticBody3D.new()
		body.name = "WallCollision"
		body.collision_layer = 1
		body.collision_mask = 0
		parent.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
	TownParts.collision(parent, size, at)


## Existing art placed where it belongs: pale Ghost Spiders are decorations,
## never enemies; fireplaces light the safe rooms; threadlings sit in nests.
func _build_cave_art() -> void:
	var art := Node3D.new()
	art.name = "CaveArt"
	add_child(art)

	# Pale Ghost Spiders are NOT floating enemies. Their threads are scenery in
	# the design, but a sprite hanging in mid-air read as a bug, so it is gone.
	# The drop-down Threadstalkers are the only creatures overhead now.

	for at in [Vector3(6.5, 0.0, -1.0), Vector3(-4.5, 0.0, -114)]:
		_painted(art, "Brazier", TEX_FIREPLACE, at, 2.0, Color(1, 0.85, 0.7, 1))
		var glow := OmniLight3D.new()
		glow.name = "BrazierLight"
		glow.position = at + Vector3(0, 1.2, 0)
		glow.light_color = Color(1.0, 0.62, 0.32)
		glow.light_energy = 1.3
		glow.omni_range = 8.0
		glow.shadow_enabled = false
		art.add_child(glow)

	# These used to be static pale sprites, which read as broken spiders. They
	# are real hostiles now: they wake when Rowan comes close and drop thread.
	var i := 0
	for at in [Vector3(2.5, 1.2, -22), Vector3(-5, 1.2, -68), Vector3(5, 1.2, -72)]:
		var threadling := THREADLING_SCENE.instantiate() as CharacterBody3D
		if threadling == null:
			continue
		threadling.name = "Threadling%d" % (i + 1)
		threadling.position = at
		threadling.set("save_id", StringName("cave.threadling.%d" % (i + 1)))
		add_child(threadling)
		i += 1


func _painted(
	parent: Node3D, name: String, texture: Texture2D,
	at: Vector3, height: float, tint: Color
) -> void:
	if texture == null:
		return
	var sprite := Sprite3D.new()
	sprite.name = name
	sprite.texture = texture
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.double_sided = true
	sprite.modulate = tint
	sprite.pixel_size = height / float(maxi(texture.get_height(), 1))
	sprite.position = at + Vector3(0, height * 0.5, 0)
	parent.add_child(sprite)


func _build_tripwire() -> void:
	var wire := Area3D.new()
	wire.name = "ListeningTripwire"
	wire.position = Vector3(0, 0.6, -22)
	wire.set_script(TRIPWIRE_SCRIPT)
	wire.set("trigger_message", "A strand twangs across the tunnel. Something shifts in the dark.")
	wire.set("flag_id", &"web_below.tunnel_tripwire")
	add_child(wire)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.0, 1.2, 0.25)
	shape.shape = box
	wire.add_child(shape)

	# The visible strand. Grey-white and physical: not a Ghost Spider thread.
	TownParts.cylinder(
		self, "TripwireStrand", Vector3(0, 0.85, -22),
		0.02, 0.02, 6.0, _trim_mat, Vector3(0, 0, deg_to_rad(90.0)), 6
	)


## The Burrow Hall's ambushes. The last spider drops Key One, so the player
## must actually clear the room rather than walk straight to the store door.
func _build_trapdoors() -> void:
	var spots := [
		Vector3(-5.0, 0.0, -43.0),
		Vector3(4.0, 0.0, -49.0),
		Vector3(8.0, 0.0, -45.0),
	]
	for i in spots.size():
		var spider := TRAPDOOR_SCENE.instantiate() as CharacterBody3D
		if spider == null:
			continue
		spider.name = "Trapdoor%d" % (i + 1)
		spider.position = spots[i]
		spider.set("save_id", StringName("cave.trapdoor.%d" % (i + 1)))
		if i == spots.size() - 1:
			spider.set("drops_item", KEY_ONE)
			spider.set("drops_save_id", &"save.cave.key_one")
		add_child(spider)


## Keys and rewards are ordinary world pickups: they already save through the
## inventory, so the dungeon needs no new save field for progression.
func _build_keys_and_rewards() -> void:
	_pickup(&"item.cinder_wand", "save.cave.cinder_wand", Vector3(24, 0.4, -46))
	_pickup(&"item.health_potion", "save.cave.potion_one", Vector3(22, 0.4, -45))
	_pickup(&"item.health_potion", "save.cave.potion_two", Vector3(26, 0.4, -45))
	_pickup(&"item.cinder_fuel", "save.cave.fuel_one", Vector3(23, 0.4, -44))
	_pickup(&"item.wand_fuel_pouch", "save.cave.upgrade_fuel", Vector3(25.5, 0.4, -44.5))
	_pickup(&"item.wand_ember_core", "save.cave.upgrade_flame", Vector3(-5, 0.4, -68))
	_pickup(KEY_TWO, "save.cave.key_two", Vector3(0, 0.4, -100))


func _pickup(
	item_id: StringName, save_id: StringName, at: Vector3, parent: Node = null
) -> void:
	var pickup := PICKUP_SCENE.instantiate() as StaticBody3D
	if pickup == null:
		return
	# Node names cannot contain dots; the save_id itself still carries them.
	pickup.name = String(save_id).replace(".", "_")
	pickup.position = at
	pickup.set("item_id", item_id)
	pickup.set("save_id", save_id)
	var data := ItemDatabase.get_item(item_id)
	if data != null and data.icon != null:
		pickup.set("sprite_texture", data.icon)
	if parent == null:
		parent = self
	parent.add_child(pickup)


## Two locked doors reuse the bakery key door: Key One opens the store, Key Two
## opens the nest. Each keeps its own unlocked state in the save.
func _build_doors() -> void:
	_door("EquipmentDoor", KEY_ONE, "save.cave.door.equipment",
		"The label on the lock reads EQUIPMENT STORE.", Vector3(10, 0, -46), 90.0)
	_door("NestDoor", KEY_TWO, "save.cave.door.nest",
		"A strand of grey silk is tied to the lock. The nest key fits.", Vector3(0, 0, -108), 0.0)


func _door(
	name: String, item_id: StringName, save_id: StringName,
	message: String, at: Vector3, angle: float
) -> void:
	var door := DOOR_SCENE.instantiate() as StaticBody3D
	if door == null:
		return
	door.name = name
	door.position = at
	door.rotation.y = deg_to_rad(angle)
	door.set("required_item", item_id)
	door.set("save_id", save_id)
	door.set("locked_message", message)
	door.set("consume_key", true)
	add_child(door)


## Ordinary silk that must be burned. A Ghost Spider thread is never here:
## those stay scenery and no tool can touch them.
func _build_burnable_silk() -> void:
	_burn_curtain("SilkworksFrame", "save.cave.silk.frame", Vector3(0, 0, -76.0), 5.0)
	_burn_curtain("ChasmBarrier", "save.cave.silk.chasm", Vector3(0, 0, -98.0), 5.0)


func _burn_curtain(name: String, save_id: StringName, at: Vector3, width: float) -> void:
	var curtain := BURN_SILK_SCRIPT.new() as StaticBody3D
	if curtain == null:
		return
	curtain.name = name
	curtain.position = at
	curtain.set("save_id", save_id)
	curtain.set("curtain_width", width)
	add_child(curtain)


## The Nest: three silk pillars for cover, a memory nest at the centre, and
## the offspring itself. Health is not saved; the defeat flag is.
func _build_arena() -> void:
	var arena := Node3D.new()
	arena.name = "Arena"
	arena.position = Vector3(0, 0, -136)
	add_child(arena)

	var pillar := TownParts.material(Color(0.58, 0.54, 0.58, 1), 0.96)
	var nest_mat := TownParts.material(Color(0.82, 0.78, 0.84, 0.9), 0.95)
	for side in [-1.0, 1.0]:
		var at := Vector3(side * 6.0, 1.6, -3.0)
		TownParts.cylinder(arena, "WebPillar%d" % int(side), at,
			0.55, 0.7, 3.2, pillar, Vector3.ZERO, 8)
		TownParts.collision(arena, Vector3(1.4, 3.2, 1.4), at)
	TownParts.sphere(arena, "MemoryNest", Vector3(0, 0.5, 2.5), 1.4, 0.9, nest_mat)

	# Two guards stand openly in front of the boss, facing the way the player
	# enters. They are trapdoor spiders in guard mode, so they still lunge and
	# leave themselves open after a missed strike.
	for i in 2:
		var guard := TRAPDOOR_SCENE.instantiate() as CharacterBody3D
		if guard == null:
			continue
		guard.name = "NestGuard%d" % (i + 1)
		guard.position = Vector3(-2.2 + float(i) * 4.4, 0.2, 5.0)
		guard.set("save_id", StringName("cave.nest_guard.%d" % (i + 1)))
		guard.set("guard_mode", true)
		arena.add_child(guard)

	var boss := BOSS_SCENE.instantiate() as CharacterBody3D
	if boss == null:
		return
	boss.name = "UnrememberedChild"
	boss.position = Vector3(0, 0.2, 0)
	arena.add_child(boss)


## Beyond the Nest: an older room with a cradle, a sealed memory container and
## the quiet rewards. It deliberately does not explain the offspring; the name
## in the writing is the only link to Lirael Marrow.
func _build_reward_chamber() -> void:
	var room := Node3D.new()
	room.name = "QuietChamber"
	room.position = Vector3(0, 0, -158)
	add_child(room)

	var wood := TownParts.material(Color(0.42, 0.3, 0.18, 1), 0.96)
	var linen := TownParts.material(Color(0.8, 0.76, 0.64, 1), 0.98)
	var brass := TownParts.material(Color(0.72, 0.56, 0.24, 1), 0.45, 0.7)
	var silk := TownParts.material(Color(0.86, 0.84, 0.88, 0.9), 0.95)

	# An abandoned wooden cradle, older than the rest of the cave.
	TownParts.box(room, "CradleBase", Vector3(-3, 0.22, -1.5), Vector3(1.6, 0.35, 0.9), wood)
	for side in [-1.0, 1.0]:
		TownParts.box(room, "CradleEnd", Vector3(-3 + side * 0.78, 0.55, -1.5),
			Vector3(0.14, 0.75, 0.9), wood)
		TownParts.box(room, "Rocker", Vector3(-3 + side * 0.6, 0.06, -1.5),
			Vector3(0.14, 0.12, 1.2), wood)
	TownParts.box(room, "CradleLinen", Vector3(-3, 0.45, -1.5), Vector3(1.2, 0.1, 0.7), linen)

	# The sealed brass container is scenery; the resin is a real pickup inside it.
	TownParts.cylinder(room, "SealedContainer", Vector3(2.4, 0.28, -1.6),
		0.28, 0.32, 0.55, brass, Vector3.ZERO, 10)
	TownParts.cylinder(room, "SealedLid", Vector3(2.4, 0.6, -1.6),
		0.3, 0.3, 0.1, brass, Vector3.ZERO, 10)

	# These belong to THIS room, not to the cave root. Putting them at root
	# coordinates left the visible bundle with no pickup behind it.
	_pickup(&"item.missing_button", "save.cave.button", Vector3(-2.2, 0.4, -0.6), room)
	_pickup(&"item.spider_silk_bundle", "save.cave.silk_bundle", Vector3(-1.7, 0.4, -1.2), room)
	_pickup(&"item.cave_keepers_token", "save.cave.token", Vector3(2.7, 0.4, 1.0), room)
	_pickup(&"item.memory_resin", "save.cave.resin", Vector3(2.4, 0.8, -1.6), room)
	_pickup(&"item.wand_long_nozzle", "save.cave.upgrade_reach", Vector3(4.2, 0.4, 1.6), room)

	var note := NOTE_SCRIPT.new() as StaticBody3D
	if note != null:
		note.name = "LiraelNote"
		note.position = Vector3(-3.0, 0.55, -1.5)
		note.set("note_title", "A name in the silk")
		note.set("note_role", "Old writing, under the cradle")
		note.set("lines", PackedStringArray([
			"Lirael Marrow. The name is written here and crossed out twice.",
			"Whatever this child was carrying, it was gentle. We should not have kept it.",
		]))
		room.add_child(note)

	var exit := Area3D.new()
	exit.name = "QuietChamberExit"
	exit.position = Vector3(0, 1.2, -4.0)
	exit.collision_layer = 0
	exit.collision_mask = 2
	exit.set_script(EXIT_SCRIPT)
	room.add_child(exit)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 2.2, 1.0)
	shape.shape = box
	exit.add_child(shape)


## Ceiling ambushes. Placed after the chasm and before the Nest, so the player
## has already met a trapline and a burrow by the time one drops behind them.
func _build_stalkers() -> void:
	var spots := [
		Vector3(4.0, 3.4, -70.0),
		Vector3(-3.0, 3.4, -112.0),
	]
	for i in spots.size():
		var stalker := STALKER_SCENE.instantiate() as CharacterBody3D
		if stalker == null:
			continue
		stalker.name = "Threadstalker%d" % (i + 1)
		stalker.position = spots[i]
		stalker.set("save_id", StringName("cave.stalker.%d" % (i + 1)))
		add_child(stalker)


func _build_notes() -> void:
	_note("FoundationsNote", Vector3(-4, 0.4, -2),
		"Maintenance note",
		PackedStringArray([
			"The pale ones are not the ones you should fear. Leave their threads alone.",
			"The others have started nesting closer to the foundations. Someone should have told the village.",
		])
	)
	_note("ThresholdNote", Vector3(-3, 0.4, -114),
		"Last page of the journal",
		PackedStringArray([
			"It was only a little thing when we found it. It carried someone's laugh.",
			"It knew a lullaby. We thought it was harmless. We should have left it alone.",
		])
	)


func _note(name: String, at: Vector3, title: String, text: PackedStringArray) -> void:
	var note := NOTE_SCRIPT.new() as StaticBody3D
	if note == null:
		return
	note.name = name
	note.position = at
	note.set("note_title", title)
	note.set("lines", text)
	add_child(note)


## Small helpers used by the blockout smoke test.
func get_room_count() -> int:
	return ROOMS.size()


func has_room(name: String) -> bool:
	for room in ROOMS:
		if String(room["name"]) == name:
			return true
	return false


## Used by the F4 test warp so a room can be checked without replaying the cave.
func get_room_position(index: int) -> Vector3:
	if index < 0 or index >= ROOMS.size():
		return Vector3.ZERO
	var room: Dictionary = ROOMS[index]
	var at: Vector3 = room["at"]
	return Vector3(at.x, 0.2, at.z)


func get_room_titles() -> Array[String]:
	var names: Array[String] = []
	for room in ROOMS:
		names.append(String(room["name"]))
	return names


func get_stalker_count() -> int:
	var count := 0
	for child in get_children():
		if String(child.name).begins_with("Threadstalker"):
			count += 1
	return count


func get_boss() -> Node:
	return get_node_or_null("Arena/UnrememberedChild")


func get_burnable_count() -> int:
	var count := 0
	for child in get_children():
		if child.is_in_group(&"burnable_silk"):
			count += 1
	return count


func get_trapdoor_count() -> int:
	var count := 0
	for child in get_children():
		if String(child.name).begins_with("Trapdoor"):
			count += 1
	return count
