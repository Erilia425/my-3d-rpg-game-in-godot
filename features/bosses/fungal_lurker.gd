class_name FungalLurker
extends CharacterBody3D
## A sporeling: a small, hostile stalk of the Myceliad that guards a passage.
##
## It can be fought like any enemy, or **calmed** by a player carrying a
## Rootheart. Calming is the point: it gives the Rootheart a living thing to
## settle, not only a static bloom. A calmed sporeling stops attacking, stays
## where it is, and gives up a spore.
##
## It sits on `world + enemy + interactable` (1 + 4 + 16), so the same body is
## reachable by the interaction ray, the melee probe, and the player's feet.

const DROP_SCENE := preload("res://features/interaction/world_pickup.tscn")
const HURT := preload("res://assets/audio/sfx/enemy_hurt.wav")
const DEATH := preload("res://assets/audio/sfx/enemy_death.wav")
const ROOTHEART_TAG := &"rootheart"

@export var save_id: StringName = &""
@export var max_health: float = 48.0
@export var move_speed: float = 2.1
@export var aggro_range: float = 7.0
@export var attack_range: float = 1.9
@export var attack_damage: float = 7.0
@export var attack_cooldown: float = 1.6
@export var xp_reward: int = 14
@export var coin_reward: int = 5

var calmed := false
var dead := false

var _health: HealthComponent
var _player: PlayerController
var _cooldown := 0.0
var _model: Node3D
var _cap: MeshInstance3D
var _eyes: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group(&"enemy")
	add_to_group(&"interactable")
	if not save_id.is_empty():
		add_to_group(&"saveable")

	collision_layer = 21 # world + enemy + interactable
	collision_mask = 1
	floor_snap_length = 0.25

	_build_model()
	_build_health()

	if calmed:
		_apply_calmed()
	if dead:
		_apply_dead(false)


# --- look ------------------------------------------------------------------


func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)

	var flesh := _material(Color(0.72, 0.68, 0.56, 1), 0.92)
	var cap := _material(Color(0.54, 0.4, 0.26, 1), 0.94)
	var glow := _material(Color(0.9, 1.0, 0.55, 1), 0.4)
	glow.emission_enabled = true
	glow.emission = Color(0.75, 1.0, 0.4, 1)
	glow.emission_energy_multiplier = 1.4

	var body := MeshInstance3D.new()
	body.name = "Stalk"
	var stalk := CylinderMesh.new()
	stalk.top_radius = 0.26
	stalk.bottom_radius = 0.34
	stalk.height = 0.95
	body.mesh = stalk
	body.material_override = flesh
	body.position = Vector3(0, 0.75, 0)
	_model.add_child(body)

	_cap = MeshInstance3D.new()
	_cap.name = "Cap"
	var dome := SphereMesh.new()
	dome.radius = 0.5
	dome.height = 0.5
	_cap.mesh = dome
	_cap.material_override = cap
	_cap.position = Vector3(0, 1.3, 0)
	_cap.scale = Vector3(1.0, 0.45, 1.0)
	_model.add_child(_cap)

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		eye.name = "Eye"
		var orb := SphereMesh.new()
		orb.radius = 0.055
		orb.height = 0.11
		eye.mesh = orb
		eye.material_override = glow
		eye.position = Vector3(side * 0.11, 0.95, -0.26)
		_model.add_child(eye)
		_eyes.append(eye)

		for i in 2:
			var leg := MeshInstance3D.new()
			leg.name = "Leg"
			var box := BoxMesh.new()
			box.size = Vector3(0.12, 0.5, 0.12)
			leg.mesh = box
			leg.material_override = flesh
			leg.position = Vector3(side * 0.18, 0.25, -0.05 + float(i) * 0.22)
			leg.rotation.z = side * deg_to_rad(8.0)
			_model.add_child(leg)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.5
	shape.shape = capsule
	shape.position = Vector3(0, 0.75, 0)
	add_child(shape)


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _build_health() -> void:
	_health = HealthComponent.new()
	_health.name = "HealthComponent"
	_health.max_health = max_health
	add_child(_health)
	_health.set_health(max_health)
	_health.died.connect(_on_died)
	_health.damaged.connect(_on_damaged)


# --- behaviour -------------------------------------------------------------


func _physics_process(delta: float) -> void:
	if dead or calmed:
		velocity = Vector3.ZERO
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
		Progression.award_kill_xp(xp_reward, &"enemy.sporeling")
		Progression.add_coins(coin_reward)
		Events.notification_requested.emit("The sporeling comes apart")
		_drop()

	var tween := create_tween()
	tween.tween_property(_model, "scale", Vector3(1.15, 0.05, 1.15), 0.5)


func _drop() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var drop := DROP_SCENE.instantiate() as StaticBody3D
	drop.set("item_id", &"item.heartspore")
	drop.set("amount", 1)
	scene.add_child(drop)
	drop.global_position = global_position + Vector3(0.3, 0.0, 0.3)


# --- calming ---------------------------------------------------------------


func get_interaction_text() -> String:
	if calmed or dead:
		return ""
	var inventory := _inventory_of(get_tree().get_first_node_in_group(&"player"))
	if inventory != null and inventory.get_amount_with_tag(ROOTHEART_TAG) > 0:
		return "Calm the sporeling with the Rootheart"
	return "A hostile sporeling"


func interact(interactor: Node) -> void:
	if calmed or dead:
		return
	var inventory := _inventory_of(interactor)
	if inventory == null or inventory.get_amount_with_tag(ROOTHEART_TAG) <= 0:
		Events.notification_requested.emit(
			"The sporeling only hears a Rootheart."
		)
		return
	calm(inventory)


## Public for tests and other systems; the interaction path checks the Rootheart.
func calm(inventory: InventoryComponent = null) -> void:
	if calmed or dead:
		return
	calmed = true
	_apply_calmed()
	Events.notification_requested.emit("The sporeling settles and stops guarding the path.")

	if inventory == null:
		return
	for id in [&"item.heartspore", &"item.living_mycelium"]:
		var data := ItemDatabase.get_item(id)
		if data != null and inventory.add_item(data, 1) > 0:
			Events.notification_requested.emit("%s acquired" % data.display_name)


func _apply_calmed() -> void:
	calmed = true
	remove_from_group(&"enemy")
	collision_layer = 17
	velocity = Vector3.ZERO
	if _cap != null:
		_cap.scale = Vector3(1.0, 0.3, 1.0)
	for eye in _eyes:
		if is_instance_valid(eye):
			eye.visible = false


func _inventory_of(interactor: Node) -> InventoryComponent:
	if interactor == null or not is_instance_valid(interactor):
		return null
	if interactor.has_method("get_inventory_component"):
		return interactor.call("get_inventory_component") as InventoryComponent
	return interactor.get_node_or_null("InventoryComponent") as InventoryComponent


# --- persistence -----------------------------------------------------------


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"calmed": calmed, "dead": dead}


func load_data(data: Dictionary) -> void:
	calmed = bool(data.get("calmed", false))
	dead = bool(data.get("dead", false))
	if calmed:
		_apply_calmed()
	elif dead:
		_apply_dead(false)
