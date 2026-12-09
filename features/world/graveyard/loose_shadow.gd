class_name LooseShadow
extends CharacterBody3D
## A Loose Shadow: the Hollow's own lore for a Wolding's shadow that stays after
## the body is gone ("Some appear with no body at all; villagers call those
## Unbodied Woldings"). Canon also says a shadow may point at "a buried thing",
## which is why one belongs among the graves.
##
## This is a new enemy with its own code-built silhouette, not reused spider or
## hound art: a tall, thin, hooded absence with no eyes that reflect light. It
## drifts toward Rowan and its touch is cold — it takes health and memory.
##
## It is a normal saveable enemy: killed once, it stays gone.

@export var save_id: StringName = &"enemy.town.cemetery.shadow"
@export var max_health: float = 30.0
@export var move_speed: float = 1.9
@export var aggro_range: float = 10.0
@export var attack_range: float = 2.2
@export var attack_damage: float = 6.0
@export var attack_cooldown: float = 1.6
@export var memory_drain: float = 4.0

var dead := false

var _health: HealthComponent
var _player: PlayerController
var _cooldown := 0.0
var _model: Node3D
var _shiver := 0.0


func _ready() -> void:
	add_to_group(&"enemy")
	if not save_id.is_empty():
		add_to_group(&"saveable")
	collision_layer = 4
	collision_mask = 3
	floor_snap_length = 0.2
	_build_model()
	_health = HealthComponent.new()
	_health.name = "HealthComponent"
	_health.max_health = max_health
	add_child(_health)
	_health.set_health(max_health)
	_health.died.connect(_on_died)
	if dead:
		_apply_dead(false)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if Game.state != Game.State.PLAYING:
		velocity = Vector3.ZERO
		return

	_shiver += delta
	_model.position.y = sin(_shiver * 2.2) * 0.03

	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0

	_cooldown = maxf(_cooldown - delta, 0.0)

	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as PlayerController

	var distance := INF
	if is_instance_valid(_player):
		distance = global_position.distance_to(_player.global_position)
	# A cabinet hides Rowan from a shadow as completely as from anything else.
	if HidingState.is_hidden():
		distance = INF

	if distance > aggro_range:
		velocity.x = 0.0
		velocity.z = 0.0
	elif distance <= attack_range:
		velocity.x = 0.0
		velocity.z = 0.0
		_face(_player.global_position, delta)
		_try_attack()
	else:
		var offset := _player.global_position - global_position
		offset.y = 0.0
		if offset.length_squared() > 0.0001:
			var direction := offset.normalized()
			velocity.x = direction.x * move_speed
			velocity.z = direction.z * move_speed
			rotation.y = atan2(-direction.x, -direction.z)

	move_and_slide()


func _face(at: Vector3, delta: float) -> void:
	var flat := at - global_position
	flat.y = 0.0
	if flat.length_squared() > 0.0001:
		rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.z), delta * 6.0)


func _try_attack() -> void:
	if _cooldown > 0.0 or not is_instance_valid(_player):
		return
	_cooldown = attack_cooldown
	var target := _player.get_node_or_null("HealthComponent") as HealthComponent
	if target != null:
		target.take_damage(attack_damage)
	var stats := _player.get_node_or_null("StatsComponent") as StatsComponent
	if stats != null and memory_drain > 0.0:
		stats.set_memory(maxf(stats.get_memory() - memory_drain, 0.0))
	Events.notification_requested.emit("The Loose Shadow's cold passes through you.")


func get_state_name() -> StringName:
	return &"dead" if dead else &"drifting"


func _on_died() -> void:
	_apply_dead(true)
	Events.notification_requested.emit("The shadow thins into the mist.")


func _apply_dead(animate: bool) -> void:
	dead = true
	if is_in_group(&"enemy"):
		remove_from_group(&"enemy")
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	if not animate:
		_model.visible = false
		return
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_model, "scale", Vector3(1.4, 0.05, 1.4), 0.7)
	tween.tween_property(_model, "position:y", -0.3, 0.7)
	tween.chain().tween_callback(_hide_model)


func _hide_model() -> void:
	_model.visible = false


func _material(colour: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(colour.r, colour.g, colour.b, alpha)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _part(name: String, size: Vector3, at: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.name = name
	part.mesh = mesh
	part.position = at
	part.material_override = mat
	_model.add_child(part)
	return part


func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)

	var shade := _material(Color(0.05, 0.05, 0.07), 0.92)
	var edge := _material(Color(0.12, 0.12, 0.16), 0.75)

	# A tall, narrow absence. No arms held out, no weapon: it simply leans close.
	_part("Robe", Vector3(0.62, 1.5, 0.34), Vector3(0, 0.92, 0), shade)
	_part("Hem", Vector3(0.86, 0.5, 0.5), Vector3(0, 0.25, 0), edge)
	_part("Shoulders", Vector3(0.78, 0.18, 0.4), Vector3(0, 1.62, 0), shade)

	# The hood, with a face-shaped hollow that has no eyes reflecting light.
	_part("Hood", Vector3(0.5, 0.56, 0.46), Vector3(0, 1.92, 0.02), shade)
	_part("Hollow", Vector3(0.34, 0.4, 0.06), Vector3(0, 1.9, -0.22), _material(Color(0.0, 0.0, 0.01), 0.98))

	# Two thin trailing strips so the silhouette reads as a shadow, not a post.
	for side in [-1.0, 1.0]:
		var trail := _part("Trail", Vector3(0.12, 0.9, 0.08), Vector3(side * 0.32, 0.55, 0.14), edge)
		trail.rotation.z = side * deg_to_rad(9.0)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.7
	shape.shape = capsule
	shape.position = Vector3(0, 0.95, 0)
	add_child(shape)


# --- Saveable contract -------------------------------------------------------

func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"dead": dead}


func load_data(data: Dictionary) -> void:
	dead = bool(data.get("dead", false))
	if dead and not _model.visible:
		return
	if dead:
		_apply_dead(false)
