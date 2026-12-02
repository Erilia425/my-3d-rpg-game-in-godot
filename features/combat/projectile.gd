class_name Projectile
extends Area3D
## One arrow, bolt, or spore in flight.
##
## Built in code and added to the current scene, so a shot needs no scene file.
## It only collides with the world and enemies; the player's own body is on a
## different layer, so a shot never hits the archer.

const ARROW_IMPACT := preload("res://assets/audio/sfx/arrow_impact.wav")
const BOLT_IMPACT := preload("res://assets/audio/sfx/bolt_impact.wav")
const SPORE_IMPACT := preload("res://assets/audio/sfx/spore_impact.wav")

var damage: float = 10.0
var speed: float = 28.0
var lifetime: float = 0.8
var kind: StringName = &"arrow"
var memory_shot: bool = false
## Marrow's four-piece proc: a hit reveals memories within this radius. Zero
## keeps the weapon's own `memory_shot` behaviour only.
var reveal_radius: float = 0.0
## Myceliad's four-piece proc: spore shots damage other enemies this close.
var splash_radius: float = 0.0
var splash_damage: float = 0.0

var _direction := Vector3.FORWARD


func _ready() -> void:
	collision_layer = 0
	collision_mask = 5 # world + enemy
	monitoring = true
	body_entered.connect(_on_body_entered)


func launch(
	direction: Vector3, shot_damage: float, shot_speed: float,
	shot_lifetime: float, shot_kind: StringName, shot_memory: bool = false
) -> void:
	_direction = direction.normalized()
	damage = shot_damage
	speed = maxf(shot_speed, 1.0)
	lifetime = maxf(shot_lifetime, 0.2)
	kind = shot_kind
	memory_shot = shot_memory
	_build()


func _build() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.16
	shape.shape = sphere
	add_child(shape)

	var body := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.roughness = 0.6

	match kind:
		&"bolt":
			var box := BoxMesh.new()
			box.size = Vector3(0.07, 0.07, 0.5)
			body.mesh = box
			material.albedo_color = Color(0.55, 0.57, 0.6, 1)
		&"spore":
			var orb := SphereMesh.new()
			orb.radius = 0.14
			orb.height = 0.28
			body.mesh = orb
			material.albedo_color = Color(0.72, 0.98, 0.55, 1)
			material.emission_enabled = true
			material.emission = Color(0.6, 1.0, 0.45, 1)
			material.emission_energy_multiplier = 1.4
		_:
			var arrow := BoxMesh.new()
			arrow.size = Vector3(0.035, 0.035, 0.65)
			body.mesh = arrow
			material.albedo_color = Color(0.72, 0.62, 0.44, 1)

	body.material_override = material
	add_child(body)

	# Point the long axis down the flight path.
	look_at(global_position + _direction, Vector3.UP)


func _physics_process(delta: float) -> void:
	global_position += _direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body == null:
		return

	if body.is_in_group(&"player"):
		return

	if memory_shot or reveal_radius > 0.0:
		MemoryReveal.pulse(
			global_position, maxf(reveal_radius, 10.0 if memory_shot else 0.0)
		)

	_play_impact()

	if body.is_in_group(&"enemy"):
		var health := body.get_node_or_null("HealthComponent") as HealthComponent
		if health != null:
			health.take_damage(damage)
		_splash(body)
		queue_free()
		return

	queue_free()


## Myceliad's Sporeburst: damage neighbouring enemies without hitting the one
## already struck by the shot itself.
func _splash(primary: Node3D) -> void:
	if splash_radius <= 0.0 or splash_damage <= 0.0:
		return
	for enemy in get_tree().get_nodes_in_group(&"enemy"):
		if not enemy is Node3D or enemy == primary:
			continue
		var node := enemy as Node3D
		if node.global_position.distance_to(global_position) > splash_radius:
			continue
		var health := node.get_node_or_null("HealthComponent") as HealthComponent
		if health != null and not health.is_dead():
			health.take_damage(splash_damage)


## A short 3D impact where the shot lands. The stream is chosen by projectile
## kind, so a bolt sounds heavier than an arrow and a spore hisses.
func _play_impact() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return

	var stream := AudioLibrary.resolve("arrow_impact", ARROW_IMPACT)
	match kind:
		&"bolt":
			stream = AudioLibrary.resolve("bolt_impact", BOLT_IMPACT)
		&"spore":
			stream = AudioLibrary.resolve("spore_impact", SPORE_IMPACT)

	var player := AudioStreamPlayer3D.new()
	player.name = "Impact"
	player.stream = stream
	player.volume_db = -4.0
	player.max_distance = 32.0
	player.bus = &"SFX"
	scene.add_child(player)
	player.global_position = global_position
	player.finished.connect(player.queue_free)
	player.play()
