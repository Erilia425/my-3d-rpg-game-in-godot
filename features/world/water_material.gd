class_name WaterMaterial
extends RefCounted
## One shader resource for every stretch of water in the Hollow.
##
## A static service like `QuestLog` (no autoload). The shader animates itself
## from Godot's built-in `TIME`, so no script edits a uniform per frame. Each
## surface gets its own ShaderMaterial only because the tint and the bank-depth
## profile differ between a river, a lake and the ocean.

const SHADER := preload("res://features/world/shaders/water.gdshader")

## Every living water material, held weakly so a freed scene leaves no stale ref.
static var _materials: Array[WeakRef] = []
static var _sky_texture: Texture2D = null
static var _sky_tint: Color = Color.WHITE


static func make(tint: Color, banded: bool = true, alpha: float = 0.82) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	# Lifted toward teal and blue: the authored rivers carry a low alpha, and a
	# literal tint let the grass checkerboard show through as green water.
	material.set_shader_parameter("shallow_color", Color(
		clampf(0.28 + tint.r * 0.15, 0.0, 1.0),
		clampf(0.52 + tint.g * 0.20, 0.0, 1.0),
		clampf(0.62 + tint.b * 0.25, 0.0, 1.0),
		1.0
	))
	material.set_shader_parameter("deep_color", Color(
		0.02 + tint.r * 0.10, 0.10 + tint.g * 0.15, 0.20 + tint.b * 0.25, 1.0
	))
	material.set_shader_parameter("foam_color", Color(0.78, 0.90, 0.92, 1.0))
	material.set_shader_parameter("flow_speed", 0.35)
	material.set_shader_parameter("wave_scale", 1.6)
	material.set_shader_parameter("reflection_strength", 0.55)
	material.set_shader_parameter("refraction_strength", 0.012)
	material.set_shader_parameter("band_depth", 1.0 if banded else 0.0)
	# Water must hide the ground's tile pattern; a hint of the bed is enough.
	material.set_shader_parameter("base_alpha", maxf(alpha, 0.9))
	material.set_shader_parameter("time_offset", float(abs(hash(tint)) % 1000) / 100.0)
	if _sky_texture != null:
		material.set_shader_parameter("sky_texture", _sky_texture)
		material.set_shader_parameter("sky_tint", _sky_tint)
		material.set_shader_parameter("use_sky", 1.0)
	else:
		material.set_shader_parameter("use_sky", 0.0)
	_materials.append(weakref(material))
	return material


## Called by SkyDirectorNode whenever the sky profile changes. The same HDRI
## the player sees overhead is then reflected by every river, lake and ocean.
static func set_sky(texture: Texture2D, tint: Color) -> void:
	_sky_texture = texture
	_sky_tint = tint
	var living: Array[WeakRef] = []
	for ref in _materials:
		var material := ref.get_ref() as ShaderMaterial
		if material == null:
			continue
		living.append(ref)
		material.set_shader_parameter("sky_texture", texture)
		material.set_shader_parameter("sky_tint", tint)
		material.set_shader_parameter("use_sky", 1.0)
	_materials = living


static func get_sky_texture() -> Texture2D:
	return _sky_texture
