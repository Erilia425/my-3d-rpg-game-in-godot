class_name LanternMoth
extends CharacterBody3D
## Tracks an active flashlight. A missed dive leaves its luminous thorax exposed.
##
## The encounter is deliberately spare-only for now: the health floor prevents
## a kill and `BossRewards` records only `spared`. A kill ending would need a
## lore and reward decision before code is added.

enum State { DORMANT, STALK, WINDUP, DIVE, STAGGER, BEATEN }
const BOSS_ID := &"lantern_moth"
const BEATEN_FLOOR := 0.06
@export var max_health := 240.0
@export var detect_range := 24.0
@export var move_speed := 2.0
@export var dive_speed := 10.0
@export var dive_damage := 18.0
@export var weak_multiplier := 2.5
var _state := State.DORMANT
var _health: HealthComponent
var _weak: StaticBody3D
var _weak_health: HealthComponent
var _exposed := 0.0
var _windup := 0.0
var _cooldown := 0.0
var _stagger := 0.0
var _target := Vector3.ZERO
var _model: Node3D
var _thorax_material: StandardMaterial3D
var _dive_marker: MeshInstance3D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	add_to_group(&"boss")
	add_to_group(&"interactable")
	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.55
	capsule.height = 1.8
	body_shape.shape = capsule
	body_shape.position.y = 0.9
	add_child(body_shape)
	_build_model()
	_build_health()
	_build_weakpoint()
	_build_dive_marker()
	if BossRewards.has_outcome(BOSS_ID):
		_state = State.BEATEN
		visible = false
		set_physics_process(false)

func is_hostile() -> bool:
	return _state in [State.STALK, State.WINDUP, State.DIVE, State.STAGGER]

func is_beaten() -> bool:
	return _state == State.BEATEN

func is_weakpoint_exposed() -> bool:
	return _exposed > 0.0

func get_phase() -> int:
	return 2 if _health != null and _health.get_fraction() < 0.5 else 1

func _physics_process(delta: float) -> void:
	if Game.state != Game.State.PLAYING:
		velocity = Vector3.ZERO
		return
	var player := get_tree().get_first_node_in_group("player") as PlayerController
	if player == null:
		return
	if _state == State.BEATEN:
		velocity = Vector3.ZERO
		_dive_marker.visible = false
		return
	_exposed = maxf(_exposed - delta, 0.0)
	_cooldown = maxf(_cooldown - delta, 0.0)
	_stagger = maxf(_stagger - delta, 0.0)
	if _exposed <= 0.0:
		_weak.collision_layer = 0
		_weak.visible = false
		_thorax_material.emission_energy_multiplier = 0.0
	var light_on := player.is_flashlight_on() and _can_see_light(player)
	if _state == State.DORMANT:
		if not light_on:
			return
		_state = State.STALK
		_target = player.global_position
		Events.boss_engaged.emit("The Lantern Moth", max_health)
		Events.boss_health_changed.emit(max_health, max_health)
		Events.boss_phase_changed.emit("It has found the beam")
	if _state == State.STAGGER:
		if _stagger <= 0.0:
			_state = State.STALK
		return
	if _state == State.WINDUP:
		_dive_marker.visible = true
		_dive_marker.global_position = Vector3(_target.x, 0.025, _target.z)
		_windup -= delta
		if _windup <= 0.0:
			_dive_marker.visible = false
			_state = State.DIVE
			velocity = (_target - global_position).normalized() * dive_speed
			velocity.y = 0
		return
	if _state == State.DIVE:
		var to_target := _target - global_position
		to_target.y = 0
		velocity = to_target.normalized() * dive_speed
		move_and_slide()
		if global_position.distance_to(_target) < dive_speed * delta + 1.3 or get_slide_collision_count() > 0:
			if global_position.distance_to(player.global_position) < 2.4:
				_hurt_player(player, dive_damage)
				_state = State.STALK
			else:
				_open_weakpoint(3.5)
				_state = State.STAGGER
				_stagger = 1.3
			_dive_marker.visible = false
		_cooldown = 1.8
		return
	if light_on:
		_target = player.global_position
	var offset := _target - global_position
	offset.y = 0
	if offset.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-offset.x, -offset.z), clampf(5.0 * delta, 0.0, 1.0))
	if offset.length() > 2.3:
		velocity = offset.normalized() * move_speed
	else:
		velocity = Vector3.ZERO
	move_and_slide()
	if _cooldown <= 0.0 and light_on:
		_state = State.WINDUP
		_windup = 1.1
		_target = player.global_position
		_dive_marker.visible = true
		Events.boss_phase_changed.emit("Dive incoming — dodge the marked spot")

func _can_see_light(player: PlayerController) -> bool:
	var distance := global_position.distance_to(player.global_position + Vector3.UP * 1.2)
	if distance > detect_range:
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var to_moth := (global_position + Vector3.UP * 0.8 - camera.global_position).normalized()
	if (-camera.global_basis.z).dot(to_moth) < cos(deg_to_rad(20.0)):
		return false
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, global_position + Vector3.UP * 0.8, 1)
	query.exclude = [player.get_rid()]
	return space.intersect_ray(query).is_empty()

func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "WingedSilhouette"
	add_child(_model)
	var body_mat := TownParts.material(Color(0.12, 0.16, 0.14), 0.85)
	var wing_mat := TownParts.material(Color(0.31, 0.37, 0.27), 0.82)
	for side in [-1.0, 1.0]:
		_build_wing(side, wing_mat)
	var eyespot_outer := TownParts.material(Color(0.7, 0.55, 0.28), 0.78)
	var eyespot_inner := TownParts.material(Color(0.1, 0.13, 0.12), 0.74)
	for side in [-1.0, 1.0]:
		TownParts.sphere(_model, "WingEyespotOuter", Vector3(side * 1.2, 0.46, -0.08), 0.22, 0.08, eyespot_outer)
		TownParts.sphere(_model, "WingEyespotInner", Vector3(side * 1.2, 0.46, -0.13), 0.11, 0.05, eyespot_inner)
	TownParts.sphere(_model, "Body", Vector3(0, 0.25, 0), 0.26, 0.7, body_mat)
	_thorax_material = TownParts.material(Color(0.82, 0.95, 0.34), 0.35).duplicate() as StandardMaterial3D
	_thorax_material.emission_enabled = true
	_thorax_material.emission = Color(0.82, 1.0, 0.25)
	_thorax_material.emission_energy_multiplier = 0.0
	TownParts.sphere(_model, "Thorax", Vector3(0, 0.15, -0.24), 0.23, 0.26, _thorax_material)
	for i in 2:
		var antenna := TownParts.cone(_model, "Antenna", Vector3((-0.15 if i == 0 else 0.15), 0.82, -0.05), 0.035, 0.75, body_mat)
		antenna.rotation.z = -0.18 if i == 0 else 0.18

func _build_wing(side: float, material: StandardMaterial3D) -> void:
	# Scalloped, fan-cut wings give the moth a clear silhouette in the beam.
	var outline := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(0.2, 0.43), Vector2(0.6, 0.78),
		Vector2(1.02, 0.72), Vector2(1.38, 0.43), Vector2(1.25, 0.18),
		Vector2(1.46, -0.08), Vector2(1.04, -0.19), Vector2(0.68, -0.5),
		Vector2(0.3, -0.43),
	])
	var center := Vector3(side * 0.25, 0.22, -0.04)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in outline.size():
		var a2 := outline[index]
		var b2 := outline[(index + 1) % outline.size()]
		var a := Vector3(side * (0.25 + a2.x), 0.22 + a2.y, -0.04)
		var b := Vector3(side * (0.25 + b2.x), 0.22 + b2.y, -0.04)
		surface.add_vertex(center)
		surface.add_vertex(a)
		surface.add_vertex(b)
	surface.generate_normals()
	var wing := MeshInstance3D.new()
	wing.name = "MothWingRight" if side > 0.0 else "MothWingLeft"
	wing.mesh = surface.commit()
	var wing_material := material.duplicate() as StandardMaterial3D
	wing_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	wing.material_override = wing_material
	_model.add_child(wing)

func _build_health() -> void:
	_health = HealthComponent.new()
	_health.name = "HealthComponent"
	_health.max_health = max_health
	add_child(_health)
	_health.set_health(max_health)
	_health.health_changed.connect(func(current: float, maximum: float) -> void: Events.boss_health_changed.emit(current, maximum))
	_health.died.connect(_finish)

func _build_weakpoint() -> void:
	_weak = StaticBody3D.new()
	_weak.name = "GlowingThorax"
	_weak.set_script(load("res://features/world/cave/lantern_weakpoint.gd"))
	_weak.position = Vector3(0, 0.15, -0.25)
	_weak.collision_layer = 0
	_weak.collision_mask = 0
	_weak.add_to_group(&"enemy")
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.35
	shape.shape = sphere
	_weak.add_child(shape)
	_weak_health = HealthComponent.new()
	_weak_health.name = "HealthComponent"
	_weak_health.max_health = 9999
	_weak.add_child(_weak_health)
	_weak_health.set_health(9999)
	_weak_health.damaged.connect(_on_weakpoint_hit)
	_model.add_child(_weak)

func _build_dive_marker() -> void:
	_dive_marker = MeshInstance3D.new()
	_dive_marker.name = "DiveLandingMarker"
	var ring := TorusMesh.new()
	ring.inner_radius = 0.72
	ring.outer_radius = 0.82
	_dive_marker.mesh = ring
	_dive_marker.rotation.x = deg_to_rad(90.0)
	var marker_mat := TownParts.material(Color(0.85, 0.72, 0.34, 0.7), 0.45).duplicate() as StandardMaterial3D
	marker_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker_mat.emission_enabled = true
	marker_mat.emission = Color(0.85, 0.58, 0.22)
	marker_mat.emission_energy_multiplier = 1.2
	_dive_marker.material_override = marker_mat
	_dive_marker.visible = false
	add_child(_dive_marker)

func _open_weakpoint(seconds: float) -> void:
	_exposed = seconds
	_weak.visible = true
	_weak.collision_layer = 4
	_thorax_material.emission_energy_multiplier = 2.2
	Events.boss_phase_changed.emit("Thorax exposed — strike now")

func _on_weakpoint_hit(amount: float) -> void:
	_weak_health.set_health(9999)
	if _exposed <= 0.0 or amount <= 0.0 or _health == null:
		return
	var allowed := maxf(_health.get_health() - max_health * BEATEN_FLOOR, 0.0)
	_health.take_damage(minf(amount * weak_multiplier, allowed))
	_exposed = 0
	_weak.collision_layer = 0
	_weak.visible = false
	_thorax_material.emission_energy_multiplier = 0.0
	Events.boss_phase_changed.emit("The thorax closes")
	if _health.get_fraction() <= 0.12:
		_state = State.BEATEN
		velocity = Vector3.ZERO
		_dive_marker.visible = false
		set_physics_process(false)
		collision_layer = 16
		Events.boss_phase_changed.emit("The moth falters — E to spare")
	else:
		_state = State.STAGGER
		_stagger = 1.0

func _hurt_player(player: PlayerController, amount: float) -> void:
	var armor := 0.0
	var equipment := player.get_equipment_component()
	if equipment != null:
		armor = equipment.get_armor_value()
	var health := player.get_health_component()
	if health != null:
		health.take_damage(maxf(amount - armor, 1.0))

func _finish() -> void:
	if _state == State.BEATEN:
		return
	_state = State.BEATEN
	velocity = Vector3.ZERO
	_dive_marker.visible = false
	set_physics_process(false)
	collision_layer = 16
	Events.boss_phase_changed.emit("The moth falters — E to spare")

func get_interaction_text() -> String:
	return "Let the moth return to the dark" if _state == State.BEATEN else ""

func interact(interactor: Node) -> void:
	if _state != State.BEATEN:
		return
	if BossRewards.complete(BOSS_ID, &"spared", interactor):
		Events.dialogue_requested.emit("The Lantern Moth", "A pale witness", PackedStringArray(["It folds its wings around the light. For a moment, the dark remembers a room that was here before the Hollow."]))
	visible = false
	set_physics_process(false)
	Events.boss_disengaged.emit()
