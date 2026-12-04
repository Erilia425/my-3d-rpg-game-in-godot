extends Node3D
## The living storybook backdrop behind the main menu.
##
## A small, purpose-built village seen from just outside its entrance: a
## signpost and cobble path in front, crooked cottages and a bell tower in the
## middle, the Whispering Forest behind. It is deliberately not `town.tscn`:
## the full town carries 39 interiors, saveables and weather systems, while a
## menu needs a few dozen billboards, one camera and a handful of lights.
##
## Time of day comes from the newest save (twilight when there is no save), so
## the menu is a small window into the player's own Hollow.

const HOUSE_A := preload("res://assets/from_2d/sprites/cottage_a_cut.png")
const HOUSE_B := preload("res://assets/from_2d/sprites/cottage_b_cut.png")
const TOWER := preload("res://assets/from_2d/sprites/house3_cut.png")
const TREE := preload("res://assets/from_2d/sprites/tree.png")
const MUSHROOM := preload("res://assets/from_2d/sprites/mushroom.png")
const FLOWERS := preload("res://assets/from_2d/sprites/flower_cluster_a.png")
const GRASS_TEX := preload("res://assets/from_2d/materials/grass.png")
const COBBLE_TEX := preload("res://assets/from_2d/materials/path_cobble.png")
const TONGUE_ART := preload("res://assets/from_2d/sprites/guest.png")

var _sun: DirectionalLight3D
var _environment: Environment
var _window_lights: Array[OmniLight3D] = []
var _abandoned_light: OmniLight3D
var _bell_pivot: Node3D
var _bell_light: OmniLight3D
var _bell_repaired := false
var _dressing: Node3D
var _dressing_groups: Dictionary = {}
var _horizon: Node3D
var _figure: Node3D
var _figure_timer: Timer
var _tongue_art: Sprite3D
var _watcher_name: Label3D
var _repaired: Node3D
var _weather_nodes: Node3D
var _rain: CPUParticles3D
var _mist: Node3D
var _hidden_glow: OmniLight3D
var _story: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20261127
	_build_world_environment()
	_build_ground()
	_build_signpost()
	_build_village()
	_build_forest()
	_build_effects()
	_build_horizon()
	_build_dressing()
	_build_story_props()
	_build_mystery()
	_story = read_story()
	_apply_hour(menu_hour())
	_apply_story(_story)
	_start_animations()
	_start_figure_timer()


## The menu uses the saved clock rather than the live clock: the world clock is
## reset by `Game.new_game()`, and reading a save here cannot disturb it.
static func menu_hour() -> float:
	var slot := Game.newest_slot()
	if slot < 0:
		return 20.0
	var data := SaveManager.read_slot(slot)
	var world: Dictionary = data.get("world", {})
	var time_block: Dictionary = world.get("time", {})
	if time_block.is_empty():
		return 20.0
	return clampf(float(time_block.get("hour", 20.0)), 0.0, 24.0)


static func band_for_hour(hour: float) -> StringName:
	var value := fposmod(hour, 24.0)
	if value >= 5.0 and value < 10.0:
		return &"morning"
	if value >= 10.0 and value < 17.0:
		return &"afternoon"
	if value >= 17.0 and value < 21.0:
		return &"evening"
	return &"night"


## Read the bits of a save the menu is allowed to show. Nothing here loads a
## gameplay scene or changes any service - the menu only looks through the
## window. Missing blocks simply read as an untouched Hollow.
static func read_story() -> Dictionary:
	var slot := Game.newest_slot()
	if slot >= 0:
		return story_from_data(SaveManager.read_slot(slot))
	return {
		"flags": {}, "facts": {}, "outcomes": {}, "discovered": {},
		"discoveries": {}, "imbalance": 0.0, "day": 1,
	}


## The pure half of `read_story()`, so a test can check story reactions without
## writing a save slot. It only reads dictionaries - no gameplay service is
## loaded or changed.
static func story_from_data(data: Dictionary) -> Dictionary:
	var flags: Dictionary = {}
	var facts: Dictionary = {}
	var outcomes: Dictionary = {}
	var discovered: Dictionary = {}
	var discoveries: Dictionary = {}
	var world: Dictionary = data.get("world", {})
	var quests: Dictionary = world.get("quests", {})
	for flag in quests.get("flags", []):
		flags[String(flag)] = true
	var state: Dictionary = world.get("state", {})
	var fact_block: Dictionary = state.get("facts", {})
	for key in fact_block.keys():
		facts[String(key)] = bool(fact_block[key])
	var outcome_block: Dictionary = state.get("outcomes", {})
	for key in outcome_block.keys():
		outcomes[String(key)] = String(outcome_block[key])
	var locations: Dictionary = world.get("locations", {})
	for id in locations.get("discovered", []):
		discovered[String(id)] = true
	var discovery_block: Dictionary = world.get("discoveries", {})
	for id in discovery_block.get("unlocked", []):
		discoveries[String(id)] = true
	var ledger: Dictionary = world.get("ledger", {})
	var clock: Dictionary = world.get("time", {})
	return {
		"flags": flags, "facts": facts, "outcomes": outcomes, "discovered": discovered,
		"discoveries": discoveries,
		"imbalance": clampf(float(ledger.get("imbalance", 0.0)), 0.0, 100.0),
		"day": maxi(int(clock.get("day", 1)), 1),
	}


## The more of the Hollow the player has found, the likelier it is that someone
## is standing at the forest edge. Their identity is deliberately never named.
static func figure_chance(discovered_count: int) -> float:
	return clampf(0.4 + 0.12 * float(discovered_count), 0.0, 0.95)


func _apply_story(story: Dictionary) -> void:
	var flags: Dictionary = story.get("flags", {})
	var facts: Dictionary = story.get("facts", {})
	var outcomes: Dictionary = story.get("outcomes", {})
	var discovered: Dictionary = story.get("discovered", {})
	var imbalance := float(story.get("imbalance", 0.0))
	var day := maxi(int(story.get("day", 1)), 1)

	_bell_repaired = flags.has("quest.chapel_bell") or bool(facts.get("fact.chapel_bell.rings", false))
	if _bell_repaired:
		_bell_light.light_energy = 1.0

	var horizon_sites := {
		"loc.ashfall": "HorizonAshfall",
		"loc.thornridge": "HorizonThornridge",
		"loc.redmere": "HorizonRedmere",
		"loc.briarbank": "HorizonBriarbank",
	}
	for id in horizon_sites.keys():
		var prop := _horizon.get_node_or_null(String(horizon_sites[id]))
		if prop != null:
			prop.visible = discovered.has(id)

	var guardian := String(outcomes.get("myceliad_guardian", ""))
	var forest := get_node_or_null("WhisperingForest")
	if guardian == "restored" and forest != null:
		for child in forest.get_children():
			var sprite := child as Sprite3D
			if sprite != null:
				sprite.modulate = sprite.modulate.lerp(Color(0.44, 0.64, 0.42, 1.0), 0.35)
	elif guardian == "slain" and forest != null:
		for child in forest.get_children():
			var sprite := child as Sprite3D
			if sprite != null:
				sprite.modulate = sprite.modulate.lerp(Color(0.38, 0.39, 0.36, 1.0), 0.22)

	# The Ledger and the moth's hidden place also show in the trees, not only
	# the Myceliad's ending. A watched account makes the wood cold and thin.
	if forest != null and imbalance >= 20.0:
		for child in forest.get_children():
			var sprite := child as Sprite3D
			if sprite != null:
				var cold := Color(0.38, 0.44, 0.48, 1.0) if imbalance < 60.0 else Color(0.42, 0.35, 0.5, 1.0)
				sprite.modulate = sprite.modulate.lerp(cold, clampf(imbalance / 160.0, 0.15, 0.55))
	if _hidden_glow != null:
		_hidden_glow.visible = bool(facts.get("fact.moth.hidden_place", false))

	# Repairs the player made appear as small lit details, never as new quests.
	var market_fix := _repaired.get_node_or_null("MarketAwning0") as MeshInstance3D
	if market_fix != null:
		market_fix.visible = bool(facts.get("fact.lower_works.repaired", false))
	var crypt_glow := _repaired.get_node_or_null("CryptGlow") as OmniLight3D
	if crypt_glow != null:
		crypt_glow.visible = bool(facts.get("fact.chapel_crypt.open", false))
	var underroot_glow := _repaired.get_node_or_null("UnderrootGlow") as OmniLight3D
	if underroot_glow != null:
		underroot_glow.visible = flags.has("passage.underroot_open")
	var stall_lights := _repaired.find_children("StallLight*", "OmniLight3D", true, false)
	for light in stall_lights:
		light.visible = bool(facts.get("fact.lower_works.repaired", false))

	# Calendar weather is derived from the saved day, exactly like in the town.
	var weather_kind := Weather.kind_for_day(day)
	if _rain != null:
		_rain.visible = weather_kind == Weather.RAIN
	if _mist != null:
		_mist.visible = weather_kind == Weather.FOG
	_weather_nodes.visible = weather_kind != Weather.CLEAR
	if weather_kind == Weather.RAIN:
		_environment.fog_density = maxf(_environment.fog_density, 0.021)
	elif weather_kind == Weather.FOG:
		_environment.fog_density = maxf(_environment.fog_density, 0.03)

	# The watcher is nameless until the player has met the Tongue in the mist.
	var met_tongue := (
		flags.has("fog.first_encounter")
		or bool(facts.get("fact.story.mishap.triggered", false))
	)
	_apply_watcher_identity(met_tongue)


func _build_world_environment() -> void:
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Color(0.16, 0.22, 0.25, 1.0)
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color(0.35, 0.42, 0.45, 1.0)
	_environment.ambient_light_energy = 0.7
	_environment.fog_enabled = true
	_environment.fog_light_color = Color(0.29, 0.31, 0.34, 1.0)
	_environment.fog_density = 0.014
	_environment.fog_sky_affect = 0.0

	var holder := WorldEnvironment.new()
	holder.name = "MenuEnvironment"
	holder.environment = _environment
	add_child(holder)

	_sun = DirectionalLight3D.new()
	_sun.name = "TwilightSun"
	_sun.light_color = Color(1.0, 0.72, 0.45, 1.0)
	_sun.light_energy = 0.95
	_sun.rotation_degrees = Vector3(-32.0, 24.0, 0.0)
	add_child(_sun)

	var camera := Camera3D.new()
	camera.name = "MenuCamera"
	camera.fov = 52.0
	camera.position = Vector3(0.0, 4.4, 34.0)
	camera.look_at_from_position(camera.position, Vector3(0.0, 3.0, -14.0), Vector3.UP)
	add_child(camera)


func _build_ground() -> void:
	var grass := StandardMaterial3D.new()
	grass.albedo_texture = GRASS_TEX
	grass.albedo_color = Color(0.21, 0.31, 0.22, 1.0)
	grass.uv1_scale = Vector3(20.0, 14.0, 1.0)
	grass.roughness = 1.0
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(150.0, 120.0)
	var floor_node := MeshInstance3D.new()
	floor_node.name = "Ground"
	floor_node.mesh = floor_mesh
	floor_node.material_override = grass
	floor_node.position = Vector3(0.0, -0.03, -12.0)
	add_child(floor_node)

	var cobble := StandardMaterial3D.new()
	cobble.albedo_texture = COBBLE_TEX
	cobble.albedo_color = Color(0.48, 0.46, 0.39, 1.0)
	cobble.uv1_scale = Vector3(1.0, 12.0, 1.0)
	var path := MeshInstance3D.new()
	path.name = "CobblePath"
	var box := BoxMesh.new()
	box.size = Vector3(3.4, 0.05, 62.0)
	path.mesh = box
	path.material_override = cobble
	path.position = Vector3(0.0, 0.02, 12.0)
	add_child(path)


func _billboard(name: String, texture: Texture2D, at: Vector3, height: float, tint: Color) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = name
	sprite.texture = texture
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.centered = true
	sprite.pixel_size = height / float(texture.get_height())
	sprite.position = at + Vector3(0.0, height * 0.5, 0.0)
	sprite.modulate = tint
	add_child(sprite)
	return sprite


func _build_signpost() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.27, 0.19, 0.13, 1.0)
	var post := MeshInstance3D.new()
	post.name = "Signpost"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.08
	cylinder.bottom_radius = 0.11
	cylinder.height = 2.6
	post.mesh = cylinder
	post.material_override = wood
	post.position = Vector3(-3.1, 1.3, 25.0)
	add_child(post)

	var board := MeshInstance3D.new()
	board.name = "Signboard"
	var plank := BoxMesh.new()
	plank.size = Vector3(2.2, 0.5, 0.1)
	board.mesh = plank
	board.material_override = wood
	board.position = Vector3(-3.1, 2.35, 25.0)
	board.rotation_degrees = Vector3(0.0, -12.0, 3.0)
	add_child(board)

	var label := Label3D.new()
	label.name = "SignboardLabel"
	label.text = "MYCELGROVE HOLLOW"
	label.font_size = 40
	label.modulate = Color(0.87, 0.78, 0.58, 1.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(-3.1, 2.35, 25.1)
	label.rotation_degrees = Vector3(0.0, -12.0, 0.0)
	add_child(label)

	# A tiny watcher under the sign, barely visible until you look for it.
	for i in 5:
		var cap := _billboard(
			"SignMushroom%d" % i, MUSHROOM,
			Vector3(-4.4 + i * 0.55, 0.0, 24.0 + _rng.randf_range(-0.5, 0.5)),
			_rng.randf_range(0.22, 0.4), Color(0.95, 0.88, 0.75, 1.0)
		)
		cap.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func _build_village() -> void:
	var homes := [
		{ "at": Vector3(-13.0, 0.0, 8.0), "texture": HOUSE_A, "height": 5.2, "tint": Color(0.96, 0.9, 0.78) },
		{ "at": Vector3(12.5, 0.0, 5.0), "texture": HOUSE_B, "height": 5.6, "tint": Color(0.98, 0.92, 0.8) },
		{ "at": Vector3(-20.0, 0.0, -4.0), "texture": HOUSE_B, "height": 5.0, "tint": Color(0.87, 0.86, 0.76) },
		{ "at": Vector3(19.0, 0.0, -7.0), "texture": HOUSE_A, "height": 5.4, "tint": Color(0.94, 0.88, 0.74) },
		{ "at": Vector3(-9.0, 0.0, -16.0), "texture": HOUSE_A, "height": 5.8, "tint": Color(0.9, 0.87, 0.75) },
		{ "at": Vector3(8.0, 0.0, -18.0), "texture": HOUSE_B, "height": 5.6, "tint": Color(0.96, 0.89, 0.75) },
		{ "at": Vector3(-1.5, 0.0, -28.0), "texture": TOWER, "height": 9.5, "tint": Color(0.9, 0.92, 0.83) },
	]
	for i in homes.size():
		var entry: Dictionary = homes[i]
		var at: Vector3 = entry["at"]
		var height: float = entry["height"]
		var tint: Color = entry["tint"]
		_billboard("Cottage%d" % i, entry["texture"], at, height, tint)
		var window := OmniLight3D.new()
		window.name = "WindowLight%d" % i
		window.light_color = Color(1.0, 0.72, 0.35, 1.0)
		window.light_energy = 0.8
		window.omni_range = 6.0
		window.position = at + Vector3(0.0, height * 0.42, 1.6)
		add_child(window)
		_window_lights.append(window)
		if i != 3:
			_build_smoke("ChimneySmoke%d" % i, at + Vector3(-0.8, height * 0.92, -0.4))

	# One house in the row is empty - until it briefly isn't.
	_abandoned_light = OmniLight3D.new()
	_abandoned_light.name = "AbandonedWindow"
	_abandoned_light.light_color = Color(1.0, 0.68, 0.3, 1.0)
	_abandoned_light.light_energy = 0.0
	_abandoned_light.omni_range = 5.0
	_abandoned_light.position = homes[3]["at"] + Vector3(0.0, 2.2, 1.6)
	add_child(_abandoned_light)

	# Market stalls read as warm, inhabited shapes in the middle distance.
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.42, 0.27, 0.19, 1.0)
	for i in 3:
		var stall := MeshInstance3D.new()
		stall.name = "MarketStall%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(3.0, 1.4, 1.8)
		stall.mesh = box
		stall.material_override = cloth
		stall.position = Vector3(-6.0 + i * 6.0, 0.7, -11.0)
		add_child(stall)

	# The bell hangs under the tower's opening and sways on its loop.
	_bell_pivot = Node3D.new()
	_bell_pivot.name = "BellPivot"
	_bell_pivot.position = Vector3(-1.5, 6.2, -28.0)
	add_child(_bell_pivot)
	_bell_light = OmniLight3D.new()
	_bell_light.name = "BellLight"
	_bell_light.light_color = Color(1.0, 0.82, 0.48, 1.0)
	_bell_light.light_energy = 0.12
	_bell_light.omni_range = 9.0
	_bell_light.position = Vector3(-1.5, 5.6, -28.0)
	add_child(_bell_light)
	var bell := MeshInstance3D.new()
	bell.name = "Bell"
	var bell_mesh := CylinderMesh.new()
	bell_mesh.top_radius = 0.18
	bell_mesh.bottom_radius = 0.48
	bell_mesh.height = 0.8
	bell.mesh = bell_mesh
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.55, 0.4, 0.18, 1.0)
	bell.material_override = brass
	bell.position = Vector3(0.0, -0.5, 0.0)
	_bell_pivot.add_child(bell)


func _build_smoke(name: String, at: Vector3) -> void:
	var smoke := CPUParticles3D.new()
	smoke.name = name
	smoke.position = at
	smoke.amount = 10
	smoke.lifetime = 4.5
	smoke.lifetime_randomness = 0.4
	smoke.direction = Vector3(0.0, 1.0, 0.0)
	smoke.spread = 22.0
	smoke.gravity = Vector3(0.0, 0.12, 0.0)
	smoke.initial_velocity_min = 0.35
	smoke.initial_velocity_max = 0.8
	smoke.scale_amount_min = 0.18
	smoke.scale_amount_max = 0.5
	smoke.color = Color(0.77, 0.76, 0.71, 0.38)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 0.5)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.8, 0.79, 0.75, 0.35)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = material
	smoke.mesh = quad
	add_child(smoke)


func _build_forest() -> void:
	var forest := Node3D.new()
	forest.name = "WhisperingForest"
	add_child(forest)
	for i in 42:
		var x := _rng.randf_range(-62.0, 62.0)
		var z := _rng.randf_range(-62.0, -32.0)
		if absf(x) < 5.0:
			x += 10.0 if x > 0.0 else -10.0
		var height := _rng.randf_range(8.0, 15.0)
		var tint := Color(
			_rng.randf_range(0.3, 0.55), _rng.randf_range(0.42, 0.68),
			_rng.randf_range(0.32, 0.48), 1.0
		)
		_billboard_in(forest, "ForestTree%d" % i, TREE, Vector3(x, 0.0, z), height, tint)
	for i in 10:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * _rng.randf_range(17.0, 27.0)
		var z := _rng.randf_range(2.0, 30.0)
		_billboard_in(
			forest, "FrameTree%d" % i, TREE, Vector3(x, 0.0, z),
			_rng.randf_range(10.0, 16.0), Color(0.28, 0.4, 0.31, 1.0)
		)
	for i in 24:
		var side := -1.0 if i % 2 == 0 else 1.0
		_billboard(
			"PathMushroom%d" % i, MUSHROOM,
			Vector3(side * _rng.randf_range(2.3, 7.0), 0.0, _rng.randf_range(-22.0, 31.0)),
			_rng.randf_range(0.25, 0.6), Color(0.95, 0.9, 0.78, 1.0)
		)
	for i in 12:
		var side := -1.0 if i % 2 == 0 else 1.0
		_billboard(
			"PathFlowers%d" % i, FLOWERS,
			Vector3(side * _rng.randf_range(1.9, 5.5), 0.0, _rng.randf_range(-18.0, 28.0)),
			_rng.randf_range(0.5, 0.9), Color(0.92, 0.87, 0.78, 1.0)
		)


func _billboard_in(
	parent: Node3D, name: String, texture: Texture2D,
	at: Vector3, height: float, tint: Color
) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = name
	sprite.texture = texture
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.centered = true
	sprite.pixel_size = height / float(texture.get_height())
	sprite.position = at + Vector3(0.0, height * 0.5, 0.0)
	sprite.modulate = tint
	parent.add_child(sprite)
	return sprite


func _build_effects() -> void:
	var spores := CPUParticles3D.new()
	spores.name = "DriftingSpores"
	spores.position = Vector3(0.0, 1.2, 6.0)
	spores.amount = 26
	spores.lifetime = 9.0
	spores.lifetime_randomness = 0.7
	spores.direction = Vector3(0.0, 0.35, 0.0)
	spores.spread = 180.0
	spores.gravity = Vector3(0.0, 0.02, 0.0)
	spores.initial_velocity_min = 0.1
	spores.initial_velocity_max = 0.5
	spores.scale_amount_min = 0.06
	spores.scale_amount_max = 0.16
	spores.color = Color(0.95, 0.83, 0.5, 0.7)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.2, 0.2)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.86, 0.52, 0.8)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = material
	spores.mesh = quad
	spores.visibility_aabb = AABB(Vector3(-60.0, -2.0, -60.0), Vector3(120.0, 25.0, 120.0))
	add_child(spores)


func _build_horizon() -> void:
	_horizon = Node3D.new()
	_horizon.name = "Horizon"
	add_child(_horizon)
	var sites := [
		["HorizonAshfall", -46.0, -74.0, HOUSE_B],
		["HorizonThornridge", 44.0, -78.0, TOWER],
		["HorizonRedmere", 62.0, -70.0, HOUSE_A],
		["HorizonBriarbank", -64.0, -72.0, HOUSE_B],
	]
	for entry in sites:
		var texture := entry[3] as Texture2D
		var sprite := Sprite3D.new()
		sprite.name = String(entry[0])
		sprite.texture = texture
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.pixel_size = 4.0 / float(texture.get_height())
		sprite.position = Vector3(float(entry[1]), 2.0, float(entry[2]))
		sprite.modulate = Color(0.34, 0.39, 0.4, 0.8)
		sprite.visible = false
		_horizon.add_child(sprite)
		var glow := OmniLight3D.new()
		glow.name = "WindowGlow"
		glow.light_color = Color(0.95, 0.72, 0.4, 1.0)
		glow.light_energy = 0.4
		glow.omni_range = 5.0
		glow.position = Vector3(0.0, 1.5, 1.0)
		sprite.add_child(glow)


func _make_silhouette(
	parent: Node, name: String, at: Vector3, height: float, tint: Color
) -> Node3D:
	var figure := Node3D.new()
	figure.name = name
	figure.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var body := MeshInstance3D.new()
	body.name = "Body"
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16 * height * 0.5
	trunk.bottom_radius = 0.26 * height * 0.5
	trunk.height = 0.58 * height
	body.mesh = trunk
	body.material_override = material
	body.position = Vector3(0.0, 0.29 * height, 0.0)
	figure.add_child(body)
	var head := MeshInstance3D.new()
	head.name = "Head"
	var sphere := SphereMesh.new()
	sphere.radius = 0.11 * height
	head.mesh = sphere
	head.material_override = material
	head.position = Vector3(0.0, 0.68 * height, 0.0)
	figure.add_child(head)
	parent.add_child(figure)
	return figure


func _mist_plane(parent: Node, name: String, at: Vector3, alpha: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.76, 0.8, 0.82, alpha)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var plane := PlaneMesh.new()
	plane.size = Vector2(95.0, 28.0)
	var mist := MeshInstance3D.new()
	mist.name = name
	mist.mesh = plane
	mist.material_override = material
	mist.position = at
	mist.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	parent.add_child(mist)


func _build_dressing() -> void:
	_dressing = Node3D.new()
	_dressing.name = "TimeDressing"
	add_child(_dressing)
	for key in ["Morning", "Afternoon", "Evening", "Night"]:
		var group := Node3D.new()
		group.name = key + "Dressing"
		_dressing.add_child(group)
		_dressing_groups[key] = group

	var morning := _dressing_groups["Morning"] as Node3D
	_mist_plane(morning, "MorningMistNear", Vector3(0.0, 0.7, -8.0), 0.15)
	_mist_plane(morning, "MorningMistFar", Vector3(0.0, 1.4, -38.0), 0.12)
	var birds := CPUParticles3D.new()
	birds.name = "MorningBirds"
	birds.position = Vector3(-30.0, 9.0, -30.0)
	birds.amount = 8
	birds.lifetime = 7.0
	birds.direction = Vector3(1.0, 0.2, 0.0)
	birds.spread = 18.0
	birds.initial_velocity_min = 2.4
	birds.initial_velocity_max = 4.0
	birds.scale_amount_min = 0.04
	birds.scale_amount_max = 0.1
	birds.color = Color(0.2, 0.22, 0.21, 0.7)
	var bird_mesh := QuadMesh.new()
	bird_mesh.size = Vector2(0.3, 0.12)
	var bird_mat := StandardMaterial3D.new()
	bird_mat.albedo_color = Color(0.18, 0.2, 0.19, 0.8)
	bird_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bird_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bird_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bird_mesh.material = bird_mat
	birds.mesh = bird_mesh
	morning.add_child(birds)

	var afternoon := _dressing_groups["Afternoon"] as Node3D
	_make_silhouette(afternoon, "VillagerA", Vector3(-2.4, 0.0, 6.0), 1.7, Color(0.28, 0.23, 0.18))
	_make_silhouette(afternoon, "VillagerB", Vector3(2.7, 0.0, -5.0), 1.6, Color(0.33, 0.27, 0.21))
	_make_silhouette(afternoon, "VillagerC", Vector3(-3.1, 0.0, -15.0), 1.75, Color(0.25, 0.27, 0.2))

	var evening := _dressing_groups["Evening"] as Node3D
	for i in 4:
		var lantern := OmniLight3D.new()
		lantern.name = "PathLantern%d" % i
		lantern.light_color = Color(1.0, 0.7, 0.32, 1.0)
		lantern.light_energy = 0.7
		lantern.omni_range = 7.0
		var side := -1.0 if i % 2 == 0 else 1.0
		lantern.position = Vector3(side * 2.4, 1.8, 18.0 - i * 12.0)
		evening.add_child(lantern)

	var night := _dressing_groups["Night"] as Node3D
	for i in 2:
		var strange := OmniLight3D.new()
		strange.name = "ForestLight%d" % i
		strange.light_color = Color(0.55, 0.48, 0.8, 1.0)
		strange.light_energy = 0.6
		strange.omni_range = 10.0
		strange.position = Vector3(-20.0 + 36.0 * i, 1.4, -39.0 - i * 4.0)
		night.add_child(strange)
	for i in 8:
		var star := MeshInstance3D.new()
		star.name = "UnsteadyStar%d" % i
		var star_mesh := SphereMesh.new()
		star_mesh.radius = 0.16
		star.mesh = star_mesh
		var star_mat := StandardMaterial3D.new()
		star_mat.albedo_color = Color(0.85, 0.88, 0.75, 1.0)
		star_mat.emission_enabled = true
		star_mat.emission = Color(0.7, 0.75, 0.62, 1.0)
		star.material_override = star_mat
		star.position = Vector3(-40.0 + i * 11.0, 20.0 + (i % 3) * 3.0, -62.0)
		night.add_child(star)
	_make_silhouette(night, "NightWalkerA", Vector3(-22.0, 0.0, -31.0), 1.9, Color(0.1, 0.1, 0.14))
	_make_silhouette(night, "NightWalkerB", Vector3(19.0, 0.0, -35.0), 1.8, Color(0.11, 0.1, 0.15))


func _build_story_props() -> void:
	_repaired = Node3D.new()
	_repaired.name = "RepairedStructures"
	add_child(_repaired)
	for i in 3:
		var awning := MeshInstance3D.new()
		awning.name = "MarketAwning%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(3.2, 0.08, 2.0)
		awning.mesh = box
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = Color(0.42, 0.25, 0.16, 1.0)
		awning.material_override = cloth
		awning.position = Vector3(-6.0 + i * 6.0, 1.55, -11.0)
		awning.rotation_degrees = Vector3(0.0, 0.0, 4.0 - 4.0 * i)
		_repaired.add_child(awning)
		var light := OmniLight3D.new()
		light.name = "StallLight%d" % i
		light.light_color = Color(1.0, 0.74, 0.4, 1.0)
		light.light_energy = 0.45
		light.omni_range = 5.0
		light.position = awning.position + Vector3(0.0, -0.3, 0.8)
		_repaired.add_child(light)
	var crypt := OmniLight3D.new()
	crypt.name = "CryptGlow"
	crypt.light_color = Color(0.95, 0.72, 0.38, 1.0)
	crypt.light_energy = 0.6
	crypt.omni_range = 6.0
	crypt.position = Vector3(-13.0, 1.2, -6.0)
	_repaired.add_child(crypt)
	var underroot := OmniLight3D.new()
	underroot.name = "UnderrootGlow"
	underroot.light_color = Color(0.55, 0.78, 0.58, 1.0)
	underroot.light_energy = 0.7
	underroot.omni_range = 8.0
	underroot.position = Vector3(-1.5, 0.8, -26.0)
	_repaired.add_child(underroot)
	for node in _repaired.get_children():
		node.visible = false

	_weather_nodes = Node3D.new()
	_weather_nodes.name = "CalendarWeather"
	add_child(_weather_nodes)
	_mist = Node3D.new()
	_mist.name = "MistWeather"
	_weather_nodes.add_child(_mist)
	_mist_plane(_mist, "WeatherMistNear", Vector3(0.0, 1.0, -3.0), 0.19)
	_mist_plane(_mist, "WeatherMistFar", Vector3(0.0, 2.2, -32.0), 0.15)
	_rain = CPUParticles3D.new()
	_rain.name = "RainWeather"
	_rain.position = Vector3(0.0, 16.0, 8.0)
	_rain.amount = 140
	_rain.lifetime = 2.2
	_rain.direction = Vector3(0.0, -1.0, 0.0)
	_rain.spread = 6.0
	_rain.initial_velocity_min = 7.0
	_rain.initial_velocity_max = 11.0
	_rain.scale_amount_min = 0.25
	_rain.scale_amount_max = 0.5
	_rain.color = Color(0.72, 0.8, 0.85, 0.55)
	var drop := QuadMesh.new()
	drop.size = Vector2(0.04, 0.3)
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.72, 0.8, 0.85, 0.55)
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	drop.material = drop_mat
	_rain.mesh = drop
	_rain.visibility_aabb = AABB(Vector3(-60.0, -2.0, -60.0), Vector3(120.0, 30.0, 120.0))
	_weather_nodes.add_child(_rain)
	_weather_nodes.visible = false

	_hidden_glow = OmniLight3D.new()
	_hidden_glow.name = "HiddenPlaceGlow"
	_hidden_glow.light_color = Color(0.6, 0.5, 0.85, 1.0)
	_hidden_glow.light_energy = 0.45
	_hidden_glow.omni_range = 7.0
	_hidden_glow.position = Vector3(4.5, 0.8, 18.0)
	add_child(_hidden_glow)
	_hidden_glow.visible = false


func _build_mystery() -> void:
	_figure = _make_silhouette(
		self, "ForestWatcher", Vector3(-25.0, 0.0, -30.0), 2.15, Color(0.12, 0.1, 0.16)
	)
	_figure.visible = false
	_tongue_art = Sprite3D.new()
	_tongue_art.name = "TongueArt"
	_tongue_art.texture = TONGUE_ART
	_tongue_art.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tongue_art.pixel_size = 1.9 / float(TONGUE_ART.get_height())
	_tongue_art.position = Vector3(0.0, 1.05, 0.0)
	_tongue_art.modulate = Color(0.78, 0.84, 0.8, 1.0)
	_tongue_art.visible = false
	_figure.add_child(_tongue_art)
	_watcher_name = Label3D.new()
	_watcher_name.name = "WatcherName"
	_watcher_name.text = "THE HOLLOW'S TONGUE"
	_watcher_name.font_size = 26
	_watcher_name.modulate = Color(0.78, 0.68, 0.86, 1.0)
	_watcher_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_watcher_name.position = Vector3(0.0, 2.35, 0.0)
	_watcher_name.visible = false
	_figure.add_child(_watcher_name)


func _apply_watcher_identity(revealed: bool) -> void:
	var body := _figure.get_node_or_null("Body") as MeshInstance3D
	var head := _figure.get_node_or_null("Head") as MeshInstance3D
	if body != null:
		body.visible = not revealed
	if head != null:
		head.visible = not revealed
	if _tongue_art != null:
		_tongue_art.visible = revealed
	if _watcher_name != null:
		_watcher_name.visible = revealed


func _start_figure_timer() -> void:
	_figure_timer = Timer.new()
	_figure_timer.name = "FigureTimer"
	_figure_timer.wait_time = 18.0
	add_child(_figure_timer)
	_figure_timer.timeout.connect(_on_figure_timer)
	_figure_timer.start()


func _on_figure_timer() -> void:
	if _figure.visible:
		_hide_figure()
		_figure_timer.start(24.0)
		return
	var discovered: Dictionary = _story.get("discovered", {})
	if randf() > figure_chance(discovered.size()):
		_figure_timer.start(randf_range(14.0, 26.0))
		return
	_figure.position = Vector3(-25.0, 0.0, -30.0)
	_figure.rotation.y = 0.0 if randf() < 0.5 else 1.35
	_figure.visible = true
	var tween := create_tween()
	tween.tween_interval(7.5)
	tween.tween_callback(_hide_figure)
	_figure_timer.start(randf_range(26.0, 40.0))


func _hide_figure() -> void:
	if not _figure.visible:
		return
	var tween := create_tween()
	tween.tween_property(_figure, "position:x", _figure.position.x - 5.0, 1.6)
	tween.tween_callback(_finish_hide)


func _finish_hide() -> void:
	_figure.visible = false
	_figure.position = Vector3(-25.0, 0.0, -30.0)


func _apply_hour(hour: float) -> void:
	var band := band_for_hour(hour)
	match band:
		&"morning":
			_sun.light_color = Color(1.0, 0.88, 0.7, 1.0)
			_sun.light_energy = 1.05
			_environment.background_color = Color(0.42, 0.5, 0.53, 1.0)
			_environment.ambient_light_color = Color(0.5, 0.56, 0.56, 1.0)
			_environment.fog_light_color = Color(0.53, 0.57, 0.56, 1.0)
			_environment.fog_density = 0.011
		&"afternoon":
			_sun.light_color = Color(1.0, 0.94, 0.82, 1.0)
			_sun.light_energy = 1.3
			_environment.background_color = Color(0.47, 0.55, 0.57, 1.0)
			_environment.ambient_light_color = Color(0.55, 0.6, 0.58, 1.0)
			_environment.fog_light_color = Color(0.55, 0.59, 0.58, 1.0)
			_environment.fog_density = 0.008
		&"evening":
			_sun.light_color = Color(1.0, 0.72, 0.45, 1.0)
			_sun.light_energy = 0.95
			_environment.background_color = Color(0.16, 0.22, 0.25, 1.0)
			_environment.ambient_light_color = Color(0.35, 0.42, 0.45, 1.0)
			_environment.fog_light_color = Color(0.29, 0.31, 0.34, 1.0)
			_environment.fog_density = 0.014
		&"night":
			_sun.light_color = Color(0.48, 0.62, 0.85, 1.0)
			_sun.light_energy = 0.3
			_environment.background_color = Color(0.05, 0.07, 0.12, 1.0)
			_environment.ambient_light_color = Color(0.16, 0.2, 0.28, 1.0)
			_environment.fog_light_color = Color(0.1, 0.13, 0.18, 1.0)
			_environment.fog_density = 0.018
	var window_energy := 1.15 if band == &"night" else (0.95 if band == &"evening" else 0.35)
	for light in _window_lights:
		light.light_energy = window_energy

	# Only one set of small dressing is visible at a time: mist and birds in the
	# morning, people in the afternoon, lanterns at dusk, strange lights at night.
	var active := "Evening"
	match band:
		&"morning":
			active = "Morning"
		&"afternoon":
			active = "Afternoon"
		&"night":
			active = "Night"
	for key in _dressing_groups.keys():
		var group := _dressing_groups[key] as Node3D
		if group != null:
			group.visible = key == active


func _start_animations() -> void:
	if _bell_pivot != null:
		# A repaired bell swings properly; an unrepaired one only trembles.
		var swing := 0.15 if _bell_repaired else 0.09
		var pace := 1.25 if _bell_repaired else 1.9
		var bell_tween := create_tween().set_loops()
		bell_tween.tween_property(_bell_pivot, "rotation:z", -swing, pace)
		bell_tween.tween_property(_bell_pivot, "rotation:z", swing, pace)

	for light in _window_lights:
		var flicker := create_tween().set_loops()
		flicker.tween_interval(_rng.randf_range(0.4, 2.4))
		flicker.tween_property(light, "light_energy", light.light_energy * 0.88, 0.22)
		flicker.tween_property(light, "light_energy", light.light_energy, 0.32)

	var forest := get_node_or_null("WhisperingForest")
	if forest != null:
		for i in mini(6, forest.get_child_count()):
			var tree := forest.get_child(i)
			var sway := create_tween().set_loops()
			sway.tween_property(tree, "rotation:z", 0.012, 3.2 + i * 0.3)
			sway.tween_property(tree, "rotation:z", -0.012, 3.2 + i * 0.3)

	var night := _dressing_groups.get("Night") as Node3D
	if night != null:
		var walker := night.get_node_or_null("NightWalkerA") as Node3D
		if walker != null:
			var walk := create_tween().set_loops()
			walk.tween_property(walker, "position:x", 18.0, 11.0)
			walk.tween_property(walker, "position:x", -22.0, 11.0)

	var timer := Timer.new()
	timer.name = "AbandonedWindowTimer"
	timer.wait_time = 7.0
	add_child(timer)
	timer.timeout.connect(_on_abandoned_window)
	timer.start()


func _on_abandoned_window() -> void:
	if _abandoned_light == null:
		return
	var tween := create_tween()
	tween.tween_property(_abandoned_light, "light_energy", 1.1, 0.9)
	tween.tween_interval(2.6)
	tween.tween_property(_abandoned_light, "light_energy", 0.0, 1.2)
