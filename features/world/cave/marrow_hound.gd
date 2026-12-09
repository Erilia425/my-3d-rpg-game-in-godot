class_name MarrowHound
extends CharacterBody3D
## A bone hound from the Bone Meadow: four legs, no skin, and a patience that
## ends when the player comes within reach.
##
## Simple melee AI like `enemy.gd`, but with its own bone silhouette and a drop
## of bone shards. Dead hounds stay dead through a save, so the meadow can be
## cleared once. Capturable placements can instead leave intact, disabled and
## hidden; `captured` satisfies verified kill-or-capture quest objectives without
## paying kill rewards.

signal capture_completed

const DROP_SCENE := preload("res://features/interaction/world_pickup.tscn")
const HURT := preload("res://assets/audio/sfx/enemy_hurt.wav")
const DEATH := preload("res://assets/audio/sfx/enemy_death.wav")

@export var save_id: StringName = &""
@export var max_health: float = 55.0
@export var move_speed: float = 2.7
@export var aggro_range: float = 9.0
@export var attack_range: float = 2.0
@export var attack_damage: float = 8.0
@export var attack_cooldown: float = 1.5
@export var xp_reward: int = 18
@export var coin_reward: int = 6
@export var capturable: bool = false

var dead := false
var captured := false

var _health: HealthComponent
var _player: PlayerController
var _cooldown := 0.0
var _model: Node3D


func _ready() -> void:
	add_to_group(&"enemy")
	add_to_group(&"interactable")
	if not save_id.is_empty():
		add_to_group(&"saveable")
	collision_layer = 4 | (16 if capturable else 0)
	collision_mask = 1
	floor_snap_length = 0.25

	_build_model()
	_health = HealthComponent.new()
	_health.name = "HealthComponent"
	_health.max_health = max_health
	add_child(_health)
	_health.set_health(max_health)
	_health.died.connect(_on_died)
	_health.damaged.connect(_on_damaged)

	if dead:
		_apply_dead(false)


func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)

	var bone := _material(Color(0.86, 0.84, 0.75, 1), 0.9)
	var bone_dark := _material(Color(0.62, 0.59, 0.5, 1), 0.95)
	var socket := _material(Color(0.06, 0.05, 0.05, 1), 0.9)

	var body := _box("Body", Vector3(0.52, 0.4, 1.15), bone)
	body.position = Vector3(0, 0.72, 0)
	for i in 4:
		var rib := _box("Rib%d" % i, Vector3(0.6, 0.06, 0.08), bone_dark)
		rib.position = Vector3(0, 0.92, -0.32 + float(i) * 0.22)
		_model.add_child(rib)

	var head := _box("Skull", Vector3(0.36, 0.3, 0.42), bone)
	head.position = Vector3(0, 0.82, -0.78)
	_model.add_child(head)
	var jaw := _box("Jaw", Vector3(0.3, 0.1, 0.34), bone_dark)
	jaw.position = Vector3(0, 0.64, -0.86)
	_model.add_child(jaw)
	for side in [-1.0, 1.0]:
		var eye := _box("Eye", Vector3(0.06, 0.06, 0.04), socket)
		eye.position = Vector3(side * 0.1, 0.86, -0.99)
		_model.add_child(eye)
		for front in [-1.0, 1.0]:
			var leg := _box("Leg", Vector3(0.1, 0.55, 0.12), bone_dark)
			leg.position = Vector3(side * 0.22, 0.3, front * 0.42)
			leg.rotation.z = side * deg_to_rad(6.0)
			_model.add_child(leg)

	# A ridge of spines, so the silhouette is not a box.
	for i in 5:
		var spine := _box("Spine%d" % i, Vector3(0.06, 0.18, 0.06), bone_dark)
		spine.position = Vector3(0, 1.02, -0.4 + float(i) * 0.2)
		spine.rotation.x = deg_to_rad(18.0)
		_model.add_child(spine)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.1
	shape.shape = capsule
	shape.position = Vector3(0, 0.65, 0)
	add_child(shape)


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _box(node_name: String, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	return instance


func get_interaction_text() -> String:
	if dead or captured or not capturable:
		return ""
	return "Capture"


func interact(_interactor: Node) -> void:
	if capturable:
		capture()


func capture() -> void:
	if dead or captured or not capturable:
		return
	captured = true
	dead = true
	visible = false
	collision_layer = 0
	velocity = Vector3.ZERO
	set_physics_process(false)
	capture_completed.emit()


func _physics_process(delta: float) -> void:
	if dead:
		return
	if Game.state != Game.State.PLAYING:
		velocity = Vector3.ZERO
		return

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
	if HidingState.is_hidden():
		distance = INF

	if distance > aggro_range:
		velocity.x = 0.0
		velocity.z = 0.0
	elif distance <= attack_range:
		velocity.x = 0.0
		velocity.z = 0.0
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


func _try_attack() -> void:
	if _cooldown > 0.0 or not is_instance_valid(_player):
		return
	_cooldown = attack_cooldown

	var health := _player.get_health_component()
	if health == null or health.is_dead():
		return
	var armor := 0.0
	var equipment := _player.get_equipment_component()
	if equipment != null:
		armor = equipment.get_armor_value()
	health.take_damage(maxf(attack_damage - armor, 1.0))


func _on_died() -> void:
	CombatAudio.play_at(DEATH, global_position)
	_apply_dead(true)


func _on_damaged(_amount: float) -> void:
	CombatAudio.play_at(HURT, global_position, -7.0)


func _apply_dead(notify: bool) -> void:
	dead = true
	collision_layer = 0
	velocity = Vector3.ZERO
	set_physics_process(false)

	if notify:
		Progression.award_kill_xp(xp_reward, &"enemy.marrow_hound")
		Progression.add_coins(coin_reward)
		_drop()
		Events.notification_requested.emit("The bone hound comes apart")

	var tween := create_tween()
	tween.tween_property(_model, "scale", Vector3(1.1, 0.04, 1.1), 0.5)


func _drop() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var drop := DROP_SCENE.instantiate() as StaticBody3D
	drop.set("item_id", &"item.bone_shard")
	drop.set("amount", 2)
	scene.add_child(drop)
	drop.global_position = global_position + Vector3(0.3, 0.0, 0.3)


# --- persistence -----------------------------------------------------------


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"dead": dead, "captured": captured}


func load_data(data: Dictionary) -> void:
	if bool(data.get("captured", false)):
		captured = true
		dead = true
		visible = false
		collision_layer = 0
		velocity = Vector3.ZERO
		set_physics_process(false)
	elif bool(data.get("dead", false)):
		_apply_dead(false)
