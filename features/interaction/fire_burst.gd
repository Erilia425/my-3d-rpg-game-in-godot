class_name FireBurst
extends Node3D
## A short fire burst for the Cinder Wand. Pure feedback: gameplay damage and
## fuel spending happen in the calling code, so this never changes balance.
## No recorded art — a small glowing sphere and a puff of particles.

const CORE := Color(1.0, 0.62, 0.22, 1)
const HOT := Color(1.0, 0.92, 0.65, 1)


static func spawn(scene: Node, from: Vector3, to: Vector3) -> void:
	if scene == null:
		return
	var burst := FireBurst.new()
	burst.name = "FireBurst"
	scene.add_child(burst)
	burst.global_position = from
	burst._play(to)


func _play(to: Vector3) -> void:
	var core := MeshInstance3D.new()
	core.name = "Core"
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	sphere.radial_segments = 10
	core.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = CORE
	mat.emission_enabled = true
	mat.emission = CORE
	mat.emission_energy_multiplier = 2.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core.material_override = mat
	add_child(core)

	var particles := CPUParticles3D.new()
	particles.name = "Sparks"
	particles.emitting = true
	particles.one_shot = true
	particles.lifetime = 0.35
	particles.amount = 18
	particles.direction = Vector3.UP
	particles.spread = 55.0
	particles.initial_velocity_min = 1.2
	particles.initial_velocity_max = 2.8
	particles.gravity = Vector3(0, -2.0, 0)
	particles.scale_amount_min = 0.04
	particles.scale_amount_max = 0.1
	var spark := StandardMaterial3D.new()
	spark.albedo_color = HOT
	spark.emission_enabled = true
	spark.emission = HOT
	spark.emission_energy_multiplier = 1.5
	particles.material_override = spark
	add_child(particles)

	var fly := create_tween()
	fly.tween_property(self, "global_position", to, 0.22)
	fly.tween_property(core, "scale", Vector3(1.8, 1.8, 1.8), 0.12)
	fly.tween_property(mat, "albedo_color:a", 0.0, 0.2)
	fly.tween_callback(queue_free)
