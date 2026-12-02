extends Node
## Applies the sky profile chosen by `SkyDirector` to the town's WorldEnvironment
## and to every water material, so reflections show the same sky the player sees.
##
## Plain node, not a seventh autoload. `TownRealm` creates it as a sibling of
## WorldEnvironment and FogSurge; it reads their state twice a second, never per
## frame, and writes no save data.

const SKY_SHADER := preload("res://features/world/shaders/sky.gdshader")

## How far each profile hides the stars and planets.
const OBSCURITY: Dictionary = {
	SkyDirector.Profile.CLEAR: 0.0,
	SkyDirector.Profile.NIGHT: 0.15,
	SkyDirector.Profile.WEATHER: 0.65,
	SkyDirector.Profile.SURGE: 1.0,
}

var _skies: Dictionary = {}
var _textures: Dictionary = {}
var _world_environment: WorldEnvironment
var _fog_surge: Node
var _tick := 0.0
var _anim_time := 0.0
var _current := -1


func _ready() -> void:
	var parent := get_parent()
	_world_environment = parent.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_fog_surge = parent.get_node_or_null("FogSurge")

	for id in SkyDirector.PROFILES:
		var entry: Dictionary = SkyDirector.PROFILES[id]
		var texture := load(String(entry.get("hdri", ""))) as Texture2D
		if texture == null:
			push_warning("Sky profile '%s' has no HDRI" % String(id))
			continue
		_textures[id] = texture
		_skies[id] = _make_sky(texture, entry)

	_apply(SkyDirector.choose(_is_surging()), true)


func _make_sky(texture: Texture2D, entry: Dictionary) -> Sky:
	var material := ShaderMaterial.new()
	material.shader = SKY_SHADER
	material.set_shader_parameter("panorama", texture)
	material.set_shader_parameter("tint", entry.get("tint", Color.WHITE))

	var sky := Sky.new()
	sky.sky_material = material
	# The shader animates from a uniform that changes twice a second, not TIME,
	# so the radiance map does not rebuild on every frame. Incremental updates
	# spread that cost and 128 px is plenty for soft sky lighting.
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	return sky


func _process(delta: float) -> void:
	_anim_time += delta
	_tick += delta
	if _tick < 0.5:
		return
	_tick = 0.0
	_update_uniforms()
	_apply(SkyDirector.choose(_is_surging()), false)


func _is_surging() -> bool:
	return (
		_fog_surge != null
		and _fog_surge.has_method("is_surging")
		and bool(_fog_surge.call("is_surging"))
	)


func _apply(profile: int, force: bool) -> void:
	if profile == _current and not force:
		return
	_current = profile
	SkyDirector.set_active(profile)

	if _world_environment != null and _world_environment.environment != null:
		if _skies.has(profile):
			_world_environment.environment.sky = _skies[profile]

	if _textures.has(profile):
		var entry: Dictionary = SkyDirector.get_profile(profile)
		WaterMaterial.set_sky(_textures[profile], entry.get("tint", Color.WHITE))
	_update_uniforms()


## The sky shader draws the sun, moon and planets from the world clock. Updating
## twice a second is enough: an hour in game time takes a minute in real time.
func _update_uniforms() -> void:
	var current := SkyDirector.get_active()
	var obscurity := float(OBSCURITY.get(current, 0.0))
	var imbalance := clampf(Ledger.get_imbalance() / 100.0, 0.0, 1.0)
	for sky in _skies.values():
		var sky_resource := sky as Sky
		if sky_resource == null or sky_resource.sky_material == null:
			continue
		var material := sky_resource.sky_material as ShaderMaterial
		if material == null:
			continue
		material.set_shader_parameter("day", float(WorldClock.get_day()))
		material.set_shader_parameter("hour", WorldClock.get_hour())
		material.set_shader_parameter("obscurity", obscurity)
		material.set_shader_parameter("imbalance", imbalance)
		material.set_shader_parameter("anim_time", _anim_time)


## Lets a test or a scripted beat force a profile without waiting for the clock.
func refresh_now() -> void:
	_apply(SkyDirector.choose(_is_surging()), true)


func get_active_profile() -> int:
	return _current
