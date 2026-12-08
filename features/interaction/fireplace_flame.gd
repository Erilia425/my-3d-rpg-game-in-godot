class_name FireplaceFlame
extends MeshInstance3D
## Small original flame block for testing-house fireplaces. `flame_height`
## scales only this added flame; all shipped sprite art and collision stays put.

@export var flame_height: float = 0.35
@export var flame_width: float = 0.14

var _material: StandardMaterial3D

func _ready() -> void:
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 8
	shape.rings = 4
	mesh = shape
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(1.0, 0.42, 0.12, 1.0)
	_material.emission = Color(1.0, 0.32, 0.08, 1.0)
	_material.emission_energy_multiplier = 1.8
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_override = _material
	apply_flame_size()


func apply_flame_size() -> void:
	scale = Vector3(maxf(flame_width, 0.01), maxf(flame_height, 0.01), maxf(flame_width, 0.01))


func set_flame_height(value: float) -> void:
	flame_height = maxf(value, 0.01)
	apply_flame_size()
