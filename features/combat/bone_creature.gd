class_name BoneCreature
extends CharacterBody3D
## The sound beneath the graveyard: pale, patient, and attracted to noise.
##
## Lore: "At night I swear I could hear the pitter pattering of boney feet"
## and "Never follow the sound of bones walking." The model is original
## code-built geometry; no enemy art or animation is reused from another
## creature. It walks in a straight line like the other placeholder enemies,
## so it can be blocked by walls (AGENTS.md 4 and 7).

enum State { IDLE, CHASE, ATTACK, DEAD }

@export var move_speed: float = 2.2
@export var chase_speed: float = 3.6
@export var aggro_range: float = 7.0
## Running makes considerably more noise than walking, so the creature
## notices the player much further away. Crouching is quiet.
@export var noise_multiplier: float = 1.8
@export var attack_range: float = 1.9
@export var attack_damage: float = 10.0
@export var attack_cooldown: float = 1.3
@export var gravity: float = 18.0
@export var save_id: StringName = &""
@export var xp_reward: int = 7
@export var coin_reward: int = 3

const DROP_SCENE := preload("res://features/interaction/world_pickup.tscn")
const HURT := preload("res://assets/audio/sfx/enemy_hurt.wav")
const DEATH := preload("res://assets/audio/sfx/enemy_death.wav")

var state: State = State.IDLE
var _health: HealthComponent
var _target: Node3D
var _cooldown := 0.0
var _visual: Node3D
var _notified := false


func _ready() -> void:
	add_to_group(&"enemy")
	if not save_id.is_empty():
		add_to_group(&"saveable")
	_health = $HealthComponent as HealthComponent
	if _health != null:
		_health.died.connect(_on_died)
	_target = get_tree().get_first_node_in_group("player") as Node3D
	_visual = Node3D.new()
	_visual.name = "BoneModel"
	add_child(_visual)
	_build_model()


func _build_model() -> void:
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.82, 0.79, 0.68, 1)
	bone.roughness = 0.95
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.16, 0.15, 0.14, 1)
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color(0.95, 0.7, 0.3, 1)
	ember.emission_enabled = true
	ember.emission = Color(0.9, 0.4, 0.12, 1)
	ember.emission_energy_multiplier = 2.2

	_box("Skull", Vector3(0, 1.62, 0), Vector3(0.34, 0.3, 0.32), bone)
	_box("Jaw", Vector3(0, 1.42, 0.04), Vector3(0.27, 0.09, 0.26), bone)
	for sx in [-0.09, 0.09]:
		_sphere("Socket", Vector3(sx, 1.64, -0.17), Vector3(0.075, 0.075, 0.075), dark)
		_sphere("Ember", Vector3(sx, 1.64, -0.19), Vector3(0.035, 0.035, 0.035), ember)
	for i in 5:
		var z := 0.12 + i * 0.14
		_box("Vertebra", Vector3(0, 1.28, z), Vector3(0.14, 0.12, 0.11), bone)
	for i in 4:
		var z := 0.18 + i * 0.16
		for sx in [-1.0, 1.0]:
			_box("Rib", Vector3(sx * 0.28, 1.12, z), Vector3(0.42, 0.045, 0.045), bone)
	_box("Pelvis", Vector3(0, 0.92, 0.7), Vector3(0.38, 0.16, 0.24), bone)
	for sx in [-1.0, 1.0]:
		_cylinder("Femur", Vector3(sx * 0.16, 0.52, 0.72), 0.055, 0.7, bone)
		_sphere("Knee", Vector3(sx * 0.16, 0.18, 0.72), Vector3(0.09, 0.09, 0.09), bone)
		_cylinder("Shin", Vector3(sx * 0.16, 0.09, 0.86), 0.045, 0.5, bone)
		_box("Foot", Vector3(sx * 0.16, 0.04, 1.0), Vector3(0.14, 0.07, 0.28), bone)
		_cylinder("Humerus", Vector3(sx * 0.36, 1.1, 0.25), 0.045, 0.62, bone)
		_cylinder("Forearm", Vector3(sx * 0.4, 0.7, 0.4), 0.04, 0.55, bone)


func _box(name_text: String, at: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_part(name_text, mesh, at, mat)


func _sphere(name_text: String, at: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = maxf(size.x, size.y) * 0.5
	mesh.height = size.y
	_part(name_text, mesh, at, mat)


func _cylinder(name_text: String, at: Vector3, radius: float, height: float, mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	_part(name_text, mesh, at, mat)


func _part(name_text: String, mesh: Mesh, at: Vector3, mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = name_text
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	_visual.add_child(node)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	var horizontal := Vector3.ZERO
	if is_instance_valid(_target):
		var to_player := _target.global_position - global_position
		var distance := Vector2(to_player.x, to_player.z).length()
		var notice_range := aggro_range
		if _target.has_method("is_running") and bool(_target.call("is_running")):
			notice_range *= noise_multiplier
		elif _target.has_method("is_crouching") and bool(_target.call("is_crouching")):
			notice_range *= 0.6
		if distance <= notice_range and not HidingState.is_hidden():
			if not _notified:
				_notified = true
				GameplaySfx.enemy_alert(global_position)
			if distance <= attack_range:
				_attack()
			else:
				state = State.CHASE
				var direction := Vector3(to_player.x, 0.0, to_player.z).normalized()
				horizontal = direction * chase_speed
		else:
			state = State.IDLE
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()


func _attack() -> void:
	state = State.ATTACK
	if _cooldown > 0.0:
		return
	_cooldown = attack_cooldown
	var health := _target.get_node_or_null("HealthComponent") as HealthComponent
	if health == null:
		return
	var equipment := _target.get_node_or_null("EquipmentComponent") as EquipmentComponent
	var armor := equipment.get_armor_value() if equipment != null else 0.0
	health.take_damage(maxf(attack_damage - armor, 1.0))
	CombatAudio.play_at(HURT, global_position, -7.0)


func _on_died() -> void:
	_finish_death("The bones go still", true)


## Shared defeat path for the bone creature and its root-grown cousin. Hiding
## the model matters as much as disabling the body: a reloaded corpse must not
## stand upright in the cemetery.
func _finish_death(message: String, drop_shard: bool) -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	velocity = Vector3.ZERO
	_collision.set_deferred("disabled", true)
	set_physics_process(false)
	CombatAudio.play_at(DEATH, global_position)
	Events.notification_requested.emit(message)
	if drop_shard:
		_drop_shard()
	if _visual != null:
		_visual.visible = false


func _drop_shard() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var drop := DROP_SCENE.instantiate() as StaticBody3D
	drop.set("item_id", &"item.bone_shard")
	drop.set("amount", 1)
	if not save_id.is_empty():
		drop.set("save_id", StringName("%s.drop" % save_id))
	scene.add_child(drop)
	drop.global_position = global_position + Vector3(0.35, 0.0, 0.35)


@onready var _collision: CollisionShape3D = $CollisionShape3D


# --- persistence -----------------------------------------------------------


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": rotation.y,
		"health": _health.get_health() if _health != null else 0.0,
		"dead": state == State.DEAD,
	}


func load_data(data: Dictionary) -> void:
	if data.has("pos") and data["pos"] is Array:
		var p: Array = data["pos"]
		if p.size() == 3:
			global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	if data.has("yaw"):
		rotation.y = float(data["yaw"])
	if _health != null and data.has("health"):
		_health.set_health(float(data["health"]))
	if bool(data.get("dead", false)):
		state = State.DEAD
		velocity = Vector3.ZERO
		_collision.set_deferred("disabled", true)
		set_physics_process(false)
		if _health != null:
			_health.set_health(0.0)
		if _visual != null:
			_visual.visible = false
		return

	state = State.IDLE
	_collision.set_deferred("disabled", false)
	set_physics_process(true)
	if _visual != null:
		_visual.visible = true
