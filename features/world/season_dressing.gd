class_name SeasonDressing
extends Node3D
## The visible part of a season: pollen in spring, heat-quiet in summer, leaves
## in autumn and snow in winter. Derived from the calendar, never saved.
##
## One particle emitter follows the player on a slow tick. It has no collision,
## joins no group and changes no gameplay. Seasons are ordinary weather, not a
## survival system.

const TICK := 0.5

var _season := -1
var _particles: CPUParticles3D
var _tick := 0.0
var _player: Node3D


func _ready() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Node3D
	_refresh(true)


func _process(delta: float) -> void:
	_tick += delta
	if _tick < TICK:
		return
	_tick = 0.0
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
	if _season != Seasons.index_for_day(WorldClock.get_day()):
		_refresh(true)
	elif _particles != null and _particles.emitting:
		global_position = _player.global_position if _player != null else global_position


func get_season_index() -> int:
	return _season


func redress_now() -> void:
	_refresh(true)


func _refresh(rebuild: bool) -> void:
	var index := Seasons.index_for_day(WorldClock.get_day())
	if index == _season and not rebuild:
		return
	_season = index
	if _particles != null:
		# Detach before freeing so a same-frame lookup cannot still find last
		# season's emitter.
		remove_child(_particles)
		_particles.queue_free()
		_particles = null
	if index == 1:
		# Summer: no falling particles. The long light is the season.
		return
	_particles = CPUParticles3D.new()
	_particles.name = "SeasonParticles"
	_particles.amount = 90
	_particles.lifetime = 9.0
	_particles.lifetime_randomness = 0.5
	_particles.local_coords = false
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_particles.emission_box_extents = Vector3(26.0, 4.0, 26.0)
	_particles.direction = Vector3(0, -1, 0)
	_particles.gravity = Vector3(0, -0.35, 0)

	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	match index:
		0:
			# Pollen: pale, slow, drifting up.
			mat.albedo_color = Color(0.95, 0.9, 0.62, 0.75)
			quad.size = Vector2(0.06, 0.06)
			_particles.direction = Vector3(0, 1, 0)
			_particles.gravity = Vector3(0.1, 0.15, 0)
			_particles.initial_velocity_min = 0.1
			_particles.initial_velocity_max = 0.3
		2:
			# Autumn leaves: larger, tumbling down.
			mat.albedo_color = Color(0.82, 0.45, 0.2, 0.95)
			quad.size = Vector2(0.13, 0.1)
			_particles.initial_velocity_min = 0.3
			_particles.initial_velocity_max = 0.7
			_particles.angular_velocity_min = -90.0
			_particles.angular_velocity_max = 90.0
		_:
			# Snow: small, slow, white.
			mat.albedo_color = Color(0.96, 0.97, 1.0, 0.9)
			quad.size = Vector2(0.05, 0.05)
			_particles.initial_velocity_min = 0.2
			_particles.initial_velocity_max = 0.5
	quad.material = mat
	_particles.mesh = quad
	_particles.position = Vector3(0, 6.0, 0)
	_particles.emitting = true
	add_child(_particles)
