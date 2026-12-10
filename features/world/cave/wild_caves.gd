class_name WildCaves
extends Node3D
## A cave under the Hollow that is a different cave every time the player enters.
##
## The Old Adit (`mine_cave.gd`) stays a hand-cut, stable mine with fixed seams
## and save ids. This is the wild rock: chambers are laid out with a fresh random
## seed on every entry, joined by wide natural passages, and nothing inside is
## persisted, because a cave that changes shape should not remember what you
## mined in a shape that no longer exists.
##
## The shell is built from overlapping circles. A chamber's wall is only placed
## where the boundary is not already inside a neighbour, so two circles that
## overlap leave a passage instead of a wall. That one rule is the whole cave:
## no corridor meshes, no doorway authoring, and no way to generate a sealed room
## or a hole into empty space.
##
## `spider_lair.tscn` reuses the same generator with a fixed seed, because the
## Spider Mother's lair should not move between visits.

const GATHER_SCENE := preload("res://features/gathering/gather_node.tscn")
const SPIDER_SCENE := preload("res://features/combat/ghost_spider.tscn")
const EXIT_SCRIPT := preload("res://features/world/interiors/interior_exit.gd")

const HEIGHT := 4.4
## Wall blocks are axis-aligned on purpose: their collision matches their art
## exactly, and a ring of jagged blocks reads as cut rock. Spacing around a
## circle is about 1.6 m, so blocks this wide always overlap.
const WALL_BLOCK := Vector3(2.6, HEIGHT, 1.9)

@export var fixed_seed: int = 0
@export var chamber_min: int = 4
@export var chamber_max: int = 7
@export var spider_count: int = 3
@export var seam_count: int = 4
## The lair is a fixed, dressed version of the same generator: violet web light,
## strands, sacs, and no random seams to distract from the Mother.
@export var is_lair: bool = false
## Keep the painted cave tileset to the Spider Mother's lair. Wild caves and
## the Web Below use the plain rock materials and never see these textures.
@export var lair_tileset: bool = false

const CAVE_TILES := preload("res://assets/from_2d/source/cave_tileset.png")

var _rng := RandomNumberGenerator.new()
var _chambers: Array[Dictionary] = []
## The lair's arena: the far chamber, kept clear of boulders, where the Mother
## waits. Empty in a wild cave.
var _arena: Dictionary = {}
## The ring of strands around the arena. It is a `Node3D` holding meshes rather
## than direct children, so `merge_children()` leaves it alone and the boss can
## still tighten it when she wakes.
var _web_curtain: Node3D = null
var _spawn := Vector3.ZERO
## Yaw of the surface exit, so a fresh arrival looks straight at the way out.
var _exit_yaw := 0.0
var _cave_seed := 0
var _wall_blocks := 0
var _rock: StandardMaterial3D
var _rock_dark: StandardMaterial3D
var _floor: StandardMaterial3D
var _iron: StandardMaterial3D
var _gem: StandardMaterial3D
var _glow: StandardMaterial3D
var _web: StandardMaterial3D


func _ready() -> void:
	Game.set_state(Game.State.PLAYING)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_cave_seed = fixed_seed if fixed_seed != 0 else _fresh_seed()
	_rng.seed = _cave_seed

	_materials()
	_environment()
	_chambers = _layout()
	if is_lair:
		_plan_lair_arena()
	_floors()
	_walls()
	_details()
	_lights()
	_seams()
	_enemies()
	if is_lair:
		_web_dressing()
		_lair_dressing()
		if lair_tileset:
			_lair_tileset_dressing()
	_exit_portal()
	_place_player()

	TownParts.merge_children(self)
	# The Mother is a node, not geometry, so she is positioned after the merge.
	if is_lair:
		_lair_stage()
		_lair_aftermath()


## Unix time mixed with a frame-time-based integer, so two entries in the same
## second still differ. No save field is written: the cave simply is what it is
## this visit.
func _fresh_seed() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0) ^ randi()


# --- read-only view, for tests and tools -----------------------------------


## The seed this cave was built from. Two visits to `wild_caves.tscn` differ;
## the lair's fixed seed never does.
func get_cave_seed() -> int:
	return _cave_seed


func get_chamber_count() -> int:
	return _chambers.size()


## How many rock blocks make up the chamber walls. Merged meshes hide them, so
## this counter is the only way to check a cave was actually built.
func get_wall_count() -> int:
	return _wall_blocks


## Where the Mother waits, as `{"index", "centre": Vector3, "radius": float}`.
## Empty in a wild cave. `SpiderMotherBoss` reads it to stage the fight.
func get_lair_arena() -> Dictionary:
	return _arena.duplicate()


# --- materials -------------------------------------------------------------


func _tile_region(x: float, y: float, width: float, height: float) -> AtlasTexture:
	var tile := AtlasTexture.new()
	tile.atlas = CAVE_TILES
	tile.region = Rect2(x, y, width, height)
	return tile


func _materials() -> void:
	if lair_tileset:
		# Solid rock only. The painted atlas has transparent pixels, so using it
		# as a world-triplanar albedo tore holes in the walls and stretched a
		# single tile across a whole chamber. The art belongs in placed props.
		_rock = TownParts.material(Color(0.3, 0.2, 0.19, 1), 0.99)
		_rock_dark = TownParts.material(Color(0.19, 0.12, 0.13, 1), 1.0)
		_floor = TownParts.material(Color(0.24, 0.16, 0.16, 1), 1.0)
		_iron = TownParts.material(Color(0.7, 0.42, 0.2, 1), 0.7)
		_gem = TownParts.material(Color(0.55, 0.78, 0.9, 1), 0.3, 1.2)
		_glow = TownParts.material(Color(0.72, 0.66, 1.0, 1), 0.5, 2.4)
		_web = TownParts.material(Color(0.82, 0.8, 0.86, 0.72), 0.95)
		_web.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_web.cull_mode = BaseMaterial3D.CULL_DISABLED
		return

	var tint := Color(0.2, 0.18, 0.24, 1) if is_lair else Color(0.26, 0.25, 0.23, 1)
	_rock = TownParts.material(tint, 0.99)
	_rock_dark = TownParts.material(tint.darkened(0.45), 1.0)
	_floor = TownParts.material(tint.darkened(0.18), 1.0)
	_iron = TownParts.material(Color(0.7, 0.42, 0.2, 1), 0.7)
	_gem = TownParts.material(Color(0.55, 0.78, 0.9, 1), 0.3, 1.2)
	_glow = TownParts.material(Color(0.72, 0.66, 1.0, 1), 0.5, 2.4)
	_web = TownParts.material(Color(0.82, 0.8, 0.86, 0.72), 0.95)
	_web.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_web.cull_mode = BaseMaterial3D.CULL_DISABLED


func _environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.008, 0.008, 0.012, 1)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.19, 0.17, 0.22, 1)
	environment.ambient_light_energy = 0.16
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.06, 0.055, 0.07, 1)
	environment.fog_density = 0.05
	environment.fog_sky_affect = 0.0

	var world := WorldEnvironment.new()
	world.name = "CaveEnvironment"
	world.environment = environment
	add_child(world)


# --- layout ----------------------------------------------------------------


## A random walk of circles. Each new chamber overlaps the previous one by three
## to four and a half metres, which is always wider than a player's shoulders.
func _layout() -> Array[Dictionary]:
	var chambers: Array[Dictionary] = []
	var count := _rng.randi_range(chamber_min, chamber_max)
	var radius := _rng.randf_range(7.0, 9.0)
	var centre := Vector2.ZERO
	chambers.append({"centre": centre, "radius": radius})

	var heading := _rng.randf() * TAU
	for i in range(1, count):
		heading += _rng.randf_range(-1.0, 1.0)
		var next_radius := _rng.randf_range(5.0, 8.5)
		var step := radius + next_radius - _rng.randf_range(3.4, 4.8)
		centre += Vector2(cos(heading), sin(heading)) * step
		chambers.append({"centre": centre, "radius": next_radius})
		radius = next_radius

	return chambers


func _bounds() -> Rect2:
	var min_point := Vector2(INF, INF)
	var max_point := Vector2(-INF, -INF)
	for chamber in _chambers:
		var centre: Vector2 = chamber["centre"]
		var radius: float = chamber["radius"] + 2.0
		min_point = min_point.min(centre - Vector2(radius, radius))
		max_point = max_point.max(centre + Vector2(radius, radius))
	return Rect2(min_point, max_point - min_point)


func _floors() -> void:
	var bounds := _bounds()
	var middle := bounds.position + bounds.size * 0.5
	var size := Vector3(bounds.size.x, 0.6, bounds.size.y)

	# One floor and one ceiling for the whole cave. The walls hide the overhang.
	TownParts.box(self, "CaveFloor", Vector3(middle.x, -0.3, middle.y), size, _floor)
	TownParts.collision(self, size, Vector3(middle.x, -0.3, middle.y))
	TownParts.box(self, "CaveCeiling", Vector3(middle.x, HEIGHT + 0.3, middle.y), size, _rock)
	TownParts.collision(self, size, Vector3(middle.x, HEIGHT + 0.3, middle.y))


## Ring of rock blocks around every chamber, minus the arcs that fall inside a
## neighbour. This is what turns overlapping circles into a connected cave.
func _walls() -> void:
	for index in _chambers.size():
		var chamber := _chambers[index]
		var centre: Vector2 = chamber["centre"]
		var radius: float = chamber["radius"]
		var segments := maxi(12, int(radius * 4.0))
		for step in segments:
			var angle := TAU * float(step) / float(segments)
			var point := centre + Vector2(cos(angle), sin(angle)) * radius
			if _inside_other(point, index):
				continue
			TownParts.box(
				self, "Wall%d_%d" % [index, step],
				Vector3(point.x, HEIGHT * 0.5, point.y), WALL_BLOCK, _rock
			)
			TownParts.collision(
				self, WALL_BLOCK, Vector3(point.x, HEIGHT * 0.5, point.y)
			)
			_wall_blocks += 1


func _inside_other(point: Vector2, skip: int) -> bool:
	for index in _chambers.size():
		if index == skip:
			continue
		var other := _chambers[index]
		if point.distance_to(other["centre"]) < float(other["radius"]) - 0.4:
			return true
	return false


## A floor point inside a chamber, kept away from the wall by `edge` (0 centre,
## 1 wall).
func _spot(index: int, edge: float) -> Vector2:
	var chamber := _chambers[index]
	var centre: Vector2 = chamber["centre"]
	var radius: float = chamber["radius"]
	var angle := _rng.randf() * TAU
	return centre + Vector2(cos(angle), sin(angle)) * radius * edge


func _add_body(
	node_name: String, at: Vector3, radius: float, height: float, mat: Material
) -> MeshInstance3D:
	return TownParts.sphere(self, node_name, at, radius, height, mat)


# --- detail ----------------------------------------------------------------


func _details() -> void:
	var boulders := 0
	var spikes := 0
	for index in _chambers.size():
		var radius: float = _chambers[index]["radius"]

		# Boulders at the foot of the wall.
		for i in 5:
			var point := _spot(index, _rng.randf_range(0.72, 0.95))
			_add_body(
				"Boulder%d" % boulders, Vector3(point.x, 0.35, point.y),
				_rng.randf_range(0.45, 0.95), _rng.randf_range(0.6, 1.3), _rock_dark
			)
			boulders += 1

		# Stalagmites on the floor and their mirrors overhead.
		for i in 4:
			var point := _spot(index, _rng.randf_range(0.3, 0.9))
			# The arena floor belongs to the fight: no spikes under her feet.
			if is_lair and _in_arena(point, 0.6):
				continue
			var height := _rng.randf_range(0.5, 1.6)
			TownParts.cone(
				self, "Stalagmite%d" % spikes,
				Vector3(point.x, height * 0.5, point.y),
				_rng.randf_range(0.16, 0.4), height, _rock, 6
			)
			spikes += 1

			var hang := _rng.randf_range(0.4, 1.2)
			var tip := TownParts.cone(
				self, "Stalactite%d" % spikes,
				Vector3(point.x, HEIGHT - hang * 0.5, point.y),
				_rng.randf_range(0.12, 0.3), hang, _rock_dark, 6
			)
			tip.rotation.x = PI
			spikes += 1

		# A low ceiling crack, so no chamber reads as a box.
		var lump := _spot(index, _rng.randf_range(0.2, 0.6))
		TownParts.sphere(
			self, "RoofLump%d" % index, Vector3(lump.x, HEIGHT - 0.5, lump.y),
			_rng.randf_range(1.4, 2.6), _rng.randf_range(1.1, 1.8), _rock_dark
		)

		if is_lair:
			_add_cocoon(index, radius)


func _add_cocoon(index: int, radius: float) -> void:
	var point := _spot(index, 0.62)
	var at := Vector3(point.x, 1.6, point.y)
	TownParts.sphere(self, "Cocoon%d" % index, at, 0.55, 1.9, _web)
	TownParts.sphere(self, "CocoonTip%d" % index, at + Vector3(0, 0.9, 0), 0.22, 0.4, _web)


## --- the lair -------------------------------------------------------------


## The arena is the chamber furthest from the entrance, so the player walks the
## whole cave to reach her. Choosing by distance rather than by index means the
## random walk can bend any way it likes and the far room is still the far room.
func _plan_lair_arena() -> void:
	var entrance: Vector2 = _chambers[0]["centre"]
	var best := 0
	var best_distance := -1.0

	for index in _chambers.size():
		var centre: Vector2 = _chambers[index]["centre"]
		var distance := centre.distance_to(entrance)
		if distance > best_distance:
			best_distance = distance
			best = index

	var chamber := _chambers[best]
	_arena = {
		"index": best,
		"centre": Vector3(float(chamber["centre"].x), 0.0, float(chamber["centre"].y)),
		"radius": float(chamber["radius"]),
	}


## True when a floor point sits inside the arena's clear middle. `fraction` 0.6
## means the inner 60% of the chamber.
func _in_arena(point: Vector2, fraction: float) -> bool:
	if _arena.is_empty():
		return false
	var centre: Vector3 = _arena["centre"]
	var radius: float = float(_arena["radius"])
	return Vector2(point.x - centre.x, point.y - centre.z).length() < radius * fraction


## Silk around the arena and a funnel in the ceiling above it, so the Mother has
## somewhere to come down from. Built under child nodes so `merge_children()`
## cannot bake the curtain away before it performs.
## Painted barrels, torches and a column from the cave tileset. They stand at
## chamber edges against the rock, never in the arena or in a passage.
func _lair_tileset_dressing() -> void:
	var props := Node3D.new()
	props.name = "LairTiledProps"
	add_child(props)
	var barrel := _tile_region(190, 108, 44, 72)
	var torch := _tile_region(238, 84, 24, 40)
	var column := _tile_region(166, 100, 22, 86)
	var rock_big := _tile_region(4, 14, 92, 74)
	var rock_small := _tile_region(108, 20, 64, 62)

	for i in _chambers.size():
		for j in 4:
			var rp := _spot(i, 0.9)
			var big := j % 2 == 0
			var tile := rock_big if big else rock_small
			var height := 74.0 if big else 62.0
			_tile_sprite(
				props, "LairRockCluster", tile,
				Vector3(rp.x, height * 0.008, rp.y), 0.016
			)

		for j in 3:
			var p := _spot(i, 0.84 + float(j) * 0.02)
			_tile_sprite(props, "LairBarrel", barrel, Vector3(p.x, 0.8, p.y), 0.022)
		var tp := _spot(i, 0.9)
		_tile_sprite(props, "LairTorch", torch, Vector3(tp.x, 1.5, tp.y), 0.022)
		var light := OmniLight3D.new()
		light.name = "LairTorchLight"
		light.light_color = Color(1.0, 0.66, 0.32, 1)
		light.light_energy = 0.55
		light.omni_range = 5.0
		light.shadow_enabled = false
		light.position = Vector3(tp.x, 1.7, tp.y)
		props.add_child(light)

	if not _arena.is_empty():
		var centre: Vector3 = _arena["centre"]
		var radius: float = float(_arena["radius"])
		var cp := Vector2(centre.x - radius * 0.8, centre.z)
		_tile_sprite(props, "LairColumn", column, Vector3(cp.x, 1.0, cp.y), 0.024)


func _tile_sprite(parent: Node3D, node_name: String, tile: Texture2D, at: Vector3, pixel_size: float) -> void:
	var sprite := Sprite3D.new()
	sprite.name = node_name
	sprite.texture = tile
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.double_sided = true
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.pixel_size = pixel_size
	sprite.position = at
	parent.add_child(sprite)


func _lair_dressing() -> void:
	if _arena.is_empty():
		return

	var centre: Vector3 = _arena["centre"]
	var radius: float = float(_arena["radius"])

	_web_curtain = Node3D.new()
	_web_curtain.name = "LairCurtain"
	add_child(_web_curtain)

	for i in 18:
		var angle := TAU * float(i) / 18.0
		var at := centre + Vector3(cos(angle), 0.0, sin(angle)) * radius * 0.8
		var height := _rng.randf_range(HEIGHT * 0.5, HEIGHT - 0.2)
		var strand := TownParts.box(
			_web_curtain, "Curtain%d" % i,
			Vector3(at.x, height * 0.5, at.z),
			Vector3(0.07, height, 0.07), _web
		)
		strand.rotation = Vector3(
			_rng.randf_range(-0.06, 0.06), _rng.randf_range(0.0, TAU),
			_rng.randf_range(-0.06, 0.06)
		)

	# Egg sacs against the curtain, close enough to read as hers.
	for i in 6:
		var angle := TAU * float(i) / 6.0 + 0.3
		var at := centre + Vector3(cos(angle), 0.0, sin(angle)) * radius * 0.72
		TownParts.sphere(
			_web_curtain, "EggSac%d" % i,
			Vector3(at.x, 0.55, at.z), 0.34, 1.1, _web
		)

	# A silk funnel at the ceiling. It hides where she comes through and gives
	# the eye a reason for her to be up there.
	var funnel := TownParts.cone(
		_web_curtain, "CeilingFunnel",
		centre + Vector3(0, HEIGHT - 0.45, 0),
		radius * 0.5, 1.3, _web, 10
	)
	funnel.rotation.x = PI


## The Mother's body is placed after the merge, in the arena, facing the way in.
func _lair_stage() -> void:
	if _arena.is_empty():
		return

	var mother := get_node_or_null("SpiderMother") as Node3D
	if mother == null:
		return

	var centre: Vector3 = _arena["centre"]
	var radius: float = float(_arena["radius"])
	mother.global_position = centre + Vector3(0.0, 0.05, radius * 0.35)

	var player := get_node_or_null("Player") as Node3D
	if player == null:
		return
	var flat := player.global_position - mother.global_position
	flat.y = 0.0
	if flat.length_squared() > 0.01:
		mother.rotation.y = atan2(-flat.x, -flat.z)


## The boss reward trail in the room: two silk memories Thread Sight can find,
## and the sealed Underroot Passage. They are invisible until the spindle is
## won, so the arena looks ordinary on the first visit.
func _lair_aftermath() -> void:
	if _arena.is_empty():
		return

	var centre: Vector3 = _arena["centre"]
	var radius: float = float(_arena["radius"])

	_add_thread_cache(
		"SilkCacheFirstStep", &"lair.cache.first_step",
		centre + Vector3(radius * 0.5, 0.05, -radius * 0.18),
		"A Child's First Step",
		PackedStringArray(
			[
				"A small foot on cold stone, and a hand that was not hers steadying it.",
				"She kept this one because it was the first thing one of her children ever learned.",
			]
		)
	)
	_add_thread_cache(
		"SilkCacheMargin", &"lair.cache.margin",
		centre + Vector3(-radius * 0.3, 0.05, radius * 0.5),
		"The Margin of an Account",
		PackedStringArray(
			[
				"A page of the Ledger, copied by someone who was not allowed to copy it.",
				"In the margin, in a careful hand: I did not make them. I only remembered them into walking.",
			]
		)
	)

	var seal := UnderrootSeal.new()
	seal.name = "UnderrootSeal"
	seal.save_id = &"lair.underroot.seal"
	seal.position = centre + Vector3(-radius * 0.62, 0.0, -radius * 0.45)
	add_child(seal)
	seal.look_at(Vector3(centre.x, seal.global_position.y, centre.z), Vector3.UP)


func _add_thread_cache(
	node_name: String, save_id: StringName, at: Vector3, title: String, lines: PackedStringArray
) -> void:
	var cache := ThreadCache.new()
	cache.name = node_name
	cache.save_id = save_id
	cache.memory_title = title
	cache.memory_lines = lines
	add_child(cache)
	cache.position = at


## Called by `SpiderMotherBoss` when the cave starts to shake: every strand in
## the ring pulls in at once.
func tighten_webs() -> void:
	if not is_instance_valid(_web_curtain):
		return
	var tween := create_tween()
	tween.tween_property(_web_curtain, "scale", Vector3(0.82, 1.0, 0.82), 1.4)
	tween.parallel().tween_property(_web_curtain, "rotation:y", 0.16, 1.4)


## The web goes slack when the fight is over.
func loosen_webs() -> void:
	if not is_instance_valid(_web_curtain):
		return
	var tween := create_tween()
	tween.tween_property(_web_curtain, "scale", Vector3.ONE, 2.6)
	tween.parallel().tween_property(_web_curtain, "rotation:y", 0.0, 2.6)


## One pool of light per chamber, plus glowing crystals. Deliberately few: the
## darkness is the point, and a cave lit like a street is not a cave.
func _lights() -> void:
	for index in _chambers.size():
		var centre: Vector2 = _chambers[index]["centre"]

		var light := OmniLight3D.new()
		light.name = "CaveLight%d" % index
		light.position = Vector3(centre.x, HEIGHT - 0.9, centre.y)
		light.light_color = Color(0.62, 0.66, 0.95, 1) if is_lair else Color(1.0, 0.7, 0.4, 1)
		light.light_energy = 1.5 if is_lair else 1.25
		light.omni_range = 14.0
		light.shadow_enabled = false
		add_child(light)

		for i in 2:
			var point := _spot(index, _rng.randf_range(0.7, 0.92))
			for shard in 4:
				var angle := TAU * float(shard) / 4.0
				var crystal := TownParts.cone(
					self, "Crystal%d_%d" % [index, i * 4 + shard],
					Vector3(point.x + cos(angle) * 0.16, 0.38, point.y + sin(angle) * 0.16),
					0.1, _rng.randf_range(0.5, 0.9), _glow, 5
				)
				crystal.rotation = Vector3(
					deg_to_rad(_rng.randf_range(-16.0, 16.0)), angle,
					deg_to_rad(_rng.randf_range(-16.0, 16.0))
				)


# --- content ---------------------------------------------------------------


## Ore and glass seams. No `save_id`: the cave is rebuilt under the player, so a
## remembered "already mined" flag would belong to a passage that is gone. They
## are here to be mined this visit.
func _seams() -> void:
	const DROPS: Array[StringName] = [
		&"item.iron_ore", &"item.gemstone", &"item.seaglass",
		&"item.amethyst", &"item.emerald", &"item.ruby", &"item.sapphire",
	]
	var count := seam_count
	for i in count:
		var index := _rng.randi_range(0, _chambers.size() - 1)
		var point := _spot(index, _rng.randf_range(0.7, 0.9))
		var drop: StringName = DROPS[_rng.randi_range(0, DROPS.size() - 1)]
		var crystal := drop != &"item.iron_ore"
		_add_seam("Seam%d" % i, Vector3(point.x, 0, point.y), drop, crystal)


func _add_seam(node_name: String, at: Vector3, drop: StringName, crystal: bool) -> void:
	var seam := GATHER_SCENE.instantiate() as GatherNode
	seam.name = node_name
	seam.position = at
	seam.save_id = &""
	seam.kind = GatherNode.Kind.CRYSTAL if crystal else GatherNode.Kind.ORE
	seam.required_tool_tag = &"pickaxe"
	seam.hits_required = _rng.randi_range(2, 4)
	seam.drop_item = drop
	seam.drop_amount = 1 if crystal else 2
	seam.extra_drop_item = &"item.gemstone" if drop == &"item.seaglass" else &""
	seam.extra_drop_amount = 1 if seam.extra_drop_item != &"" else 0
	seam.regrow_days = 0
	seam.verb = "Mine"
	seam.missing_tool_hint = "You need a pickaxe for this"
	seam.depleted_message = (
		"The crystal comes free with a clean ring"
		if crystal
		else "The seam breaks down to rubble"
	)
	seam.collision_radius = 0.85
	seam.collision_height = 1.3

	var art := Node3D.new()
	art.name = "SeamArt"
	TownParts.sphere(art, "Boulder", Vector3(0, 0.55, 0), 0.82, 1.35, _rock)
	TownParts.sphere(art, "BoulderB", Vector3(0.52, 0.34, 0.28), 0.52, 0.85, _rock_dark)
	if crystal:
		for i in 5:
			var angle := TAU * float(i) / 5.0 + 0.4
			var shard := TownParts.cone(
				art, "Shard%d" % i,
				Vector3(cos(angle) * 0.42, 0.95, sin(angle) * 0.42),
				0.13, 0.72, _gem, 5
			)
			shard.rotation = Vector3(deg_to_rad(-18.0), angle, deg_to_rad(14.0))
	else:
		for i in 7:
			var angle := TAU * float(i) / 7.0
			TownParts.sphere(
				art, "Ore%d" % i,
				Vector3(cos(angle) * 0.55, 0.45 + (i % 3) * 0.26, sin(angle) * 0.55),
				0.11, 0.2, _iron
			)
	seam.proxy_visual = art
	seam.add_child(art)
	add_child(seam)


## Ghost spiders, not the surface's mist creatures: the caves have their own
## things in them, and none of these are saved because the cave is not.
func _enemies() -> void:
	var count := spider_count
	for i in count:
		if _chambers.size() < 2:
			break
		var index := _rng.randi_range(1, _chambers.size() - 1)
		var point := _spot(index, _rng.randf_range(0.15, 0.6))
		var spider := SPIDER_SCENE.instantiate() as Node3D
		spider.name = "CaveSpider%d" % i
		(spider as Node).set("save_id", &"")
		# Every one of these is one of her children. Killing enough of them is
		# what wakes her, so a cave spider counts toward `CaveHunt`.
		spider.set(&"counts_for_hunt", true)
		add_child(spider)
		spider.position = Vector3(point.x, 0.05, point.y)


func _web_dressing() -> void:
	for index in _chambers.size():
		for i in 7:
			var point := _spot(index, _rng.randf_range(0.2, 0.9))
			var height := _rng.randf_range(2.2, HEIGHT)
			var strand := TownParts.box(
				self, "Strand%d_%d" % [index, i],
				Vector3(point.x, height * 0.5, point.y),
				Vector3(0.05, height, 0.05), _web
			)
			strand.rotation = Vector3(
				_rng.randf_range(-0.12, 0.12), _rng.randf_range(0.0, TAU),
				_rng.randf_range(-0.12, 0.12)
			)


# --- exit ------------------------------------------------------------------


## True when a floor point lies in the clear corridor from the spawn to the
## exit. Used before the merge to strip rocks that would hide the way out.
func _blocks_exit(point: Vector2, centre: Vector2, sightline: Vector2, sightline_sq: float) -> bool:
	var along := clampf((point - centre).dot(sightline) / sightline_sq, 0.0, 1.0)
	return (centre + sightline * along).distance_to(point) < 2.2


## A real opening to the surface in the entrance chamber, not a glowing slab.
##
## The door faces away from the rest of the cave, where the entrance chamber's
## wall is solid and no neighbouring room can get in the way. The wall blocks and
## loose rock in front of it are cleared before the frame is built, so the way
## out is visible from the spawn. Beyond the gap sits a small lit patch of
## surface (ground, trees and sky), because the cave's own background is black.
## The trigger stands inside the chamber, a couple of metres from the spawn, so
## arriving never bounces straight back to the surface.
func _exit_portal() -> void:
	var chamber := _chambers[0]
	var centre: Vector2 = chamber["centre"]
	var radius: float = chamber["radius"]

	# Opposite the passage into the deeper cave: guaranteed solid wall there.
	var outward := Vector2(0.0, -1.0)
	if _chambers.size() > 1:
		var other: Vector2 = _chambers[1]["centre"]
		var away := centre - other
		if away.length_squared() > 0.01:
			outward = away.normalized()
	var right := Vector2(-outward.y, outward.x)
	var door := centre + outward * (radius - 0.35)
	var yaw := atan2(outward.x, outward.y)
	# A camera looks along its local -Z, so the player's yaw is half a turn from
	# the wall's facing direction.
	_exit_yaw = yaw + PI

	# Clear the wall arc and every rock or prop along the sightline from the
	# spawn to the opening, so the way out is plain to see and walk to. Walls and
	# props are still direct children here; the merge that bakes them into
	# batches happens later in `_ready()`.
	var sightline := door - centre
	var sightline_sq := maxf(sightline.length_squared(), 0.01)
	for child in get_children():
		var node := child as Node3D
		if node == null:
			continue
		var p: Vector3 = node.position
		if _blocks_exit(Vector2(p.x, p.z), centre, sightline, sightline_sq):
			var mesh := node as MeshInstance3D
			if mesh != null:
				if not mesh.name.begins_with("Cave"):
					mesh.free()
				continue
			var body := node as StaticBody3D
			if body != null and absf(p.y - HEIGHT * 0.5) < 1.2:
				body.free()
	var tiled := get_node_or_null("LairTiledProps")
	if tiled != null:
		for prop_node in tiled.get_children():
			var prop := prop_node as Node3D
			if prop == null:
				continue
			var p: Vector3 = prop.position
			if _blocks_exit(Vector2(p.x, p.z), centre, sightline, sightline_sq):
				prop.free()

	# Uneven rock around a 2.7 m wide, 2.8 m tall gap. Pieces are turned to face
	# the wall so the frame reads as part of the chamber ring.
	var frame_rng := RandomNumberGenerator.new()
	frame_rng.seed = 4231 + int(centre.x) * 17 + int(centre.y) * 7
	for side in [-1.0, 1.0]:
		for i in 3:
			var lateral: float = float(side) * (1.72 + frame_rng.randf() * 0.12)
			var depth := frame_rng.randf_range(-0.15, 0.15)
			var at := door + right * lateral + outward * depth
			var jamb := TownParts.box(
				self, "ExitJamb_%d_%d" % [int(side), i],
				Vector3(at.x, 0.48 + float(i) * 0.94, at.y),
				Vector3(0.8 + frame_rng.randf() * 0.22, 0.96, 1.5),
				_rock if i % 2 == 0 else _rock_dark
			)
			jamb.rotation.y = yaw
			jamb.rotation.z = deg_to_rad(frame_rng.randf_range(-6.0, 6.0))
	for i in 4:
		var lateral := -1.44 + float(i) * 0.96
		var at := door + right * lateral + outward * frame_rng.randf_range(-0.1, 0.1)
		var crown := TownParts.box(
			self, "ExitCrown_%d" % i,
			Vector3(at.x, 2.92 + frame_rng.randf() * 0.12, at.y),
			Vector3(1.0, 0.6 + frame_rng.randf() * 0.2, 1.5),
			_rock if i % 2 == 0 else _rock_dark
		)
		crown.rotation.y = yaw

	# The surface seen through the gap: a ground strip, tree silhouettes and a
	# bright sky card. The sky card stands past the cave's floor/ceiling bounds
	# so the shell cannot cut across the view.
	var grass := TownParts.material(Color(0.31, 0.46, 0.27, 1), 0.96)
	var leaves := TownParts.material(Color(0.16, 0.3, 0.17, 1), 0.96)
	var bark := TownParts.material(Color(0.3, 0.21, 0.15, 1), 0.98)
	var sky := TownParts.material(Color(0.44, 0.68, 0.92, 1), 0.95, 0.9)
	var horizon := TownParts.material(Color(0.86, 0.87, 0.76, 1), 0.95, 0.7)
	var outside := door + outward * 5.0
	var ground := TownParts.box(
		self, "ExitOutsideGround", Vector3(outside.x, -0.12, outside.y),
		Vector3(9.0, 0.24, 9.0), grass
	)
	ground.rotation.y = yaw
	var backdrop := TownParts.box(
		self, "ExitOutsideSky", Vector3(door.x + outward.x * 9.4, 4.8, door.y + outward.y * 9.4),
		Vector3(15.0, 3.6, 0.3), sky
	)
	backdrop.rotation.y = yaw
	var low_sky := TownParts.box(
		self, "ExitOutsideHorizon", Vector3(door.x + outward.x * 9.4, 1.4, door.y + outward.y * 9.4),
		Vector3(15.0, 3.2, 0.3), horizon
	)
	low_sky.rotation.y = yaw
	for i in 5:
		var lateral := -3.2 + float(i) * 1.6
		var at := door + right * lateral + outward * (5.2 + float(i % 2) * 1.4)
		TownParts.box(
			self, "ExitTreeTrunk_%d" % i, Vector3(at.x, 0.75, at.y),
			Vector3(0.28, 1.5, 0.28), bark
		)
		TownParts.cone(
			self, "ExitTreeCrown_%d" % i, Vector3(at.x, 2.5, at.y),
			0.95, 2.7, leaves, 7
		)

	var glow := OmniLight3D.new()
	glow.name = "ExitLight"
	glow.position = Vector3(door.x, 2.0, door.y)
	glow.light_color = Color(1.0, 0.94, 0.78, 1)
	glow.light_energy = 1.9
	glow.omni_range = 10.0
	glow.shadow_enabled = false
	add_child(glow)

	var exit := Area3D.new()
	exit.name = "ExitDoor"
	exit.position = Vector3(door.x - outward.x * 0.9, 1.15, door.y - outward.y * 0.9)
	exit.rotation.y = yaw
	exit.collision_layer = 0
	exit.collision_mask = 2
	exit.set_script(EXIT_SCRIPT)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box := BoxShape3D.new()
	box.size = Vector3(2.5, 2.6, 1.4)
	shape.shape = box
	exit.add_child(shape)
	add_child(exit)

	_spawn = Vector3(centre.x, 0.2, centre.y)


func _place_player() -> void:
	var player := get_node_or_null("Player") as Node3D
	if player != null:
		player.global_position = _spawn
		player.rotation.y = _exit_yaw

	Events.notification_requested.emit(
		"The passages have moved since anyone last walked them."
	)
