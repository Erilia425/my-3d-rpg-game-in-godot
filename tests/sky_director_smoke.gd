extends Node
## Checks the four sky profiles, how they are chosen, and that the town applies
## one to the visible sky and the same HDRI to water reflections.

var _checks := 0
var _failed := 0


func _ready() -> void:
	await get_tree().process_frame
	WorldClock.reset()
	_check_profiles()
	_check_celestial()
	_check_choices()
	await _check_town()
	print("CHECKS=%d FAILED=%d" % [_checks, _failed])
	if _failed == 0:
		print("SKY_DIRECTOR_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("SKY_DIRECTOR_SMOKE_FAILED")
		get_tree().quit(1)


func _check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		push_error("FAIL: %s" % label)


func _check_profiles() -> void:
	_check("four sky profiles are defined", SkyDirector.PROFILES.size() == 4)
	var clear_path := String(SkyDirector.get_profile(SkyDirector.Profile.CLEAR).get("hdri", ""))
	_check("the clear sky has no baked-in sun glare", clear_path.contains("qwantani_dawn"))
	for id in SkyDirector.PROFILES:
		var entry: Dictionary = SkyDirector.PROFILES[id]
		var texture := load(String(entry.get("hdri", ""))) as Texture2D
		_check("%s HDRI loads" % SkyDirector.profile_name(id), texture != null)


func _check_celestial() -> void:
	_check("seven sky bodies are defined", CelestialBodies.get_bodies().size() == 7)
	for id in [&"sun", &"moon", &"vermis", &"glissen", &"shroud", &"ebonlight", &"fallow_twin"]:
		_check("%s has written lore" % String(id), not String(CelestialBodies.get_body(id).get("lore", "")).is_empty())
	_check("the Moon can be double", CelestialBodies.moon_variant(3) == "double")
	_check("the Moon can be pale green", CelestialBodies.moon_variant(4) == "pale green")
	_check("the Moon can be shadowed", CelestialBodies.moon_variant(5) == "shadowed")
	_check("constellations shift on some nights", CelestialBodies.constellations_shift(3))
	_check("an imbalance night can be marked", CelestialBodies.is_imbalance_night(11))
	_check("the sky has three written notes", CelestialBodies.get_notes().size() == 3)


func _check_choices() -> void:
	WorldClock.set_day(1) # day 1 is a clear day
	WorldClock.hour = 9.0
	_check("a clear morning uses the clear sky", SkyDirector.choose() == SkyDirector.Profile.CLEAR)

	WorldClock.hour = 22.0
	_check("night uses the night sky", SkyDirector.choose() == SkyDirector.Profile.NIGHT)

	WorldClock.hour = 9.0
	WorldClock.set_day(2) # day 2 is a mist day
	_check("rain or mist uses the overcast sky", SkyDirector.choose() == SkyDirector.Profile.WEATHER)

	_check("a fog surge owns the sky", SkyDirector.choose(true) == SkyDirector.Profile.SURGE)
	WorldClock.set_day(1)
	WorldClock.hour = 8.0


func _check_town() -> void:
	var packed := load("res://scenes/town.tscn") as PackedScene
	var town := packed.instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame
	await get_tree().process_frame

	var director := town.get_node_or_null("SkyDirector")
	_check("the town has a sky director", director != null)
	var world_env := town.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_check("the town has a world environment", world_env != null and world_env.environment != null)
	if world_env == null or world_env.environment == null:
		town.queue_free()
		return

	var sky := world_env.environment.sky as Sky
	_check("the visible background is a Sky", sky != null)
	if sky != null:
		var material := sky.sky_material as ShaderMaterial
		_check("the sky uses the panorama shader", material != null)
		if material != null:
			_check("the sky samples an HDRI", material.get_shader_parameter("panorama") != null)
			_check("the sky knows the day and hour", material.get_shader_parameter("day") != null)
			_check("the sky knows how obscured it is", material.get_shader_parameter("obscurity") != null)

	_check("a clear morning is active", SkyDirector.get_active() == SkyDirector.Profile.CLEAR)

	WorldClock.hour = 22.0
	if director != null:
		director.call("refresh_now")
	_check("the night profile is applied to the sky", SkyDirector.get_active() == SkyDirector.Profile.NIGHT)
	var reflection := WaterMaterial.get_sky_texture()
	_check("water receives a sky reflection map", reflection != null)
	_check(
		"water reflects the night HDRI",
		reflection != null and String(reflection.resource_path).contains("night")
	)

	var surge := town.get_node_or_null("FogSurge")
	_check("the surge reports its phase", surge != null and surge.has_method("is_surging"))
	if surge != null:
		surge.call("force_surge")
		_check("a forced surge is active", bool(surge.call("is_surging")))
		if director != null:
			director.call("refresh_now")
		_check("the surge sky is applied", SkyDirector.get_active() == SkyDirector.Profile.SURGE)

	WorldClock.set_day(1)
	WorldClock.hour = 8.0
	town.queue_free()
	await get_tree().process_frame
