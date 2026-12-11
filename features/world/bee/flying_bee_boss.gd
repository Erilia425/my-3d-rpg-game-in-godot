class_name FlyingBeeBoss
extends CharacterBody3D
## A flying bee boss for the two Hollow groves. Unlike the cave bosses, these
## never walk: they hover, circle, dive and rise again.
##
## `boss_kind` selects the ecology:
##   waxen_matriarch — defensive hive queen: wax barriers, bee cloud, charge.
##   thorn_stinger   — aggressive grove guardian: aerial charge, dive, pollen,
##                     faster and more dangerous below 40% health.
##
## Both drop ordinary hive honey plus one rare craft material. Honey stays a
## consumable; Crownwax Heart and Hollowglass Stinger are for making things.

enum Kind { WAXEN, THORN }

@export var boss_kind: Kind = Kind.WAXEN
@export var save_id: StringName = &""
@export var hover_height: float = 3.2
@export var move_speed: float = 3.0
@export var charge_speed: float = 12.0
@export var attack_interval: float = 3.4

var engaged := false
var defeated := false
var enraged := false
## Thatch's smoker calms the swarm for a short window. While it holds the bee
## does not attack and every hit lands as if the armour were open.
var calmed := false
var calm_time := 0.0
@export var calm_seconds: float = 5.0

var _health: HealthComponent
var _player: Node3D
var _visual: Node3D
var _cooldown := 2.0
var _dash := 0.0
var _dash_dir := Vector3.ZERO
var _home := Vector3.ZERO
var _orbit := 0.0
var _barriers: Array[Node] = []

const HONEY := &"item.honey"
const WAX_HEART := &"item.crownwax_heart"
const THORN_STINGER := &"item.hollowglass_stinger"
const PICKUP_SCENE := preload("res://features/interaction/world_pickup.tscn")

const WAX := Color(0.92, 0.7, 0.3, 1)
const THORN := Color(0.66, 0.78, 0.32, 1)
const DARK := Color(0.18, 0.14, 0.09, 1)


func _ready() -> void:
	_health = get_node_or_null("HealthComponent") as HealthComponent
	_visual = get_node_or_null("Visual") as Node3D
	if _health != null:
		_health.died.connect(_on_died)
		_health.damaged.connect(_on_damaged)
	_home = global_position
	if not save_id.is_empty():
		add_to_group(&"saveable")
	add_to_group(&"enemy")
	_build_body()


func _build_body() -> void:
	if _visual == null:
		return
	var tint := WAX if boss_kind == Kind.WAXEN else THORN
	var body := TownParts.material(tint, 0.8)
	var dark := TownParts.material(DARK, 0.94)
	var wing := TownParts.material(Color(0.88, 0.94, 1.0, 0.42), 0.4)
	wing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wing.cull_mode = BaseMaterial3D.CULL_DISABLED

	TownParts.sphere(_visual, "Abdomen", Vector3(0, 0.2, -0.7), 0.72, 1.0, body)
	TownParts.sphere(_visual, "Thorax", Vector3(0, 0.3, 0.1), 0.6, 0.7, dark)
	TownParts.sphere(_visual, "Head", Vector3(0, 0.35, 0.68), 0.4, 0.45, body)
	for side in [-1.0, 1.0]:
		var w := TownParts.box(_visual, "Wing%d" % int(side),
			Vector3(side * 0.85, 0.65, -0.1), Vector3(1.5, 0.04, 0.7), wing)
		w.rotation.z = deg_to_rad(side * 18.0)
		for i in 3:
			TownParts.cylinder(_visual, "Leg%d%d" % [int(side), i],
				Vector3(side * 0.35, -0.1, 0.3 - float(i) * 0.35),
				0.04, 0.02, 0.7, dark, Vector3(0, 0, deg_to_rad(side * 55.0)), 6)
	if boss_kind == Kind.WAXEN:
		TownParts.sphere(_visual, "WaxCrown", Vector3(0, 0.75, 0.6), 0.35, 0.4, body)
	else:
		var stinger := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.14
		cone.height = 0.75
		stinger.mesh = cone
		stinger.material_override = wing
		stinger.position = Vector3(0, 0.2, -1.35)
		stinger.rotation.x = deg_to_rad(90.0)
		_visual.add_child(stinger)


func _physics_process(delta: float) -> void:
	if defeated:
		return
	_player = get_tree().get_first_node_in_group(&"player") as Node3D
	if _player == null:
		return
	if HidingState.is_hidden():
		return
	if not engaged and global_position.distance_to(_player.global_position) <= 16.0:
		_engage()

	_orbit += delta
	_cooldown -= delta
	var target_y := _home.y + hover_height + sin(_orbit * 1.7) * 0.5

	if calmed:
		calm_time -= delta
		velocity = Vector3.ZERO
		global_position.y = move_toward(global_position.y, target_y, delta)
		move_and_slide()
		if calm_time <= 0.0:
			calmed = false
			Events.notification_requested.emit("The swarm wakes again.")
		return

	if _dash > 0.0:
		_dash -= delta
		velocity = _dash_dir * charge_speed
		# A real dive: come down to the player's height instead of sailing
		# harmlessly three metres overhead.
		global_position.y = move_toward(
			global_position.y, _player.global_position.y + 0.4, 6.0 * delta
		)
		var flat_to_player := Vector3(
			_player.global_position.x - global_position.x, 0.0,
			_player.global_position.z - global_position.z
		)
		if flat_to_player.length() < 2.0:
			_strike(9.0)
			_dash = 0.0
	else:
		var flat := Vector3(
			_player.global_position.x - global_position.x, 0.0,
			_player.global_position.z - global_position.z
		)
		if flat.length() > 3.0:
			velocity = flat.normalized() * move_speed
		else:
			velocity = Vector3.ZERO
		global_position.y = move_toward(global_position.y, target_y, 2.0 * delta)
		if _cooldown <= 0.0:
			_attack()

	move_and_slide()


func _engage() -> void:
	engaged = true
	_cooldown = 1.0
	var title := "The Waxen Matriarch" if boss_kind == Kind.WAXEN else "The Thorn-Stinger"
	Events.boss_engaged.emit(title, float(_health.get_max_health() if _health != null else 100.0))
	Events.boss_health_changed.emit(
		_health.get_health() if _health != null else 100.0,
		_health.get_max_health() if _health != null else 100.0
	)


func _attack() -> void:
	GameplaySfx.boss_roar(global_position)
	_cooldown = attack_interval * (0.6 if enraged else 1.0)
	if _player == null:
		return
	var flat := Vector3(
		_player.global_position.x - global_position.x, 0.0,
		_player.global_position.z - global_position.z
	).normalized()
	_dash_dir = flat
	_dash = 0.45
	if boss_kind == Kind.WAXEN:
		_wax_barrier()
		Events.notification_requested.emit("The Matriarch slams forward, laying wax.")
	else:
		_pollen_cloud()
		Events.notification_requested.emit("The Thorn-Stinger dives through a cloud of pollen.")


func _wax_barrier() -> void:
	var block := StaticBody3D.new()
	block.name = "WaxBarrier"
	block.position = global_position + _dash_dir * 2.0
	block.collision_layer = 1
	block.collision_mask = 0
	add_child(block)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.4, 1.8, 0.4)
	mesh.mesh = box
	mesh.material_override = TownParts.material(WAX, 0.6)
	block.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(2.4, 1.8, 0.4)
	shape.shape = box_shape
	block.add_child(shape)
	_barriers.append(block)


func _pollen_cloud() -> void:
	var cloud := Area3D.new()
	cloud.name = "PollenCloud"
	cloud.position = _player.global_position + Vector3(0, 0.4, 0)
	cloud.collision_layer = 0
	cloud.collision_mask = 2
	add_child(cloud)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.4
	shape.shape = sphere
	cloud.add_child(shape)
	cloud.body_entered.connect(func(body: Node3D) -> void:
		if body.is_in_group(&"player") and body.has_method("set_environment_speed"):
			body.call("set_environment_speed", 0.6)
	)
	var fade := create_tween()
	fade.tween_interval(3.0)
	fade.tween_callback(queue_free_cloud.bind(cloud))


func queue_free_cloud(cloud: Node) -> void:
	if is_instance_valid(cloud):
		cloud.queue_free()


func _strike(amount: float) -> void:
	if _player == null or not _player.has_method("get_health_component"):
		return
	var health := _player.call("get_health_component") as HealthComponent
	if health != null:
		var before := health.get_health()
		health.take_damage(amount)
		if health.get_health() < before:
			var name := (
				"The Waxen Matriarch charging" if boss_kind == Kind.WAXEN
				else "The Thorn-Stinger diving"
			)
			Events.notification_requested.emit("%s hits you!" % name)


## Called by the player's smoker. Returns false if the bee is already calm or
## defeated, so charges are never wasted.
func calm_by_smoke() -> bool:
	if defeated or calmed or not engaged:
		return false
	calmed = true
	calm_time = calm_seconds
	_dash = 0.0
	Events.notification_requested.emit("The smoke settles over the swarm. Strike now!")
	return true


func _on_damaged(amount: float) -> void:
	if _health == null or defeated:
		return
	if calmed and _health.get_health() > 0.0:
		# set_health does not re-emit damaged, so this cannot recurse. Never
		# pull a fatal hit back from zero — that would cancel the death signal.
		_health.set_health(maxf(_health.get_health() - amount * 0.5, 1.0))
	Events.boss_health_changed.emit(_health.get_health(), _health.get_max_health())
	if boss_kind == Kind.THORN and not enraged and _health.get_fraction() <= 0.4:
		enraged = true
		attack_interval *= 0.6
		Events.boss_phase_changed.emit("Enraged")
		Events.notification_requested.emit("The Thorn-Stinger's wings blur. It is angry now.")


func _on_died() -> void:
	if defeated:
		return
	defeated = true
	collision_layer = 0
	collision_mask = 0
	if is_in_group(&"enemy"):
		remove_from_group(&"enemy")
	QuestLog.set_flag(StringName("bee.%s.defeated" % save_id))
	Events.boss_disengaged.emit()
	_spawn(HONEY, &"save.bee.%s.honey" % save_id, Vector3(-0.7, 0.4, 0))
	if boss_kind == Kind.WAXEN:
		_spawn(WAX_HEART, &"save.bee.%s.heart" % save_id, Vector3(0.7, 0.4, 0))
	else:
		_spawn(THORN_STINGER, &"save.bee.%s.stinger" % save_id, Vector3(0.7, 0.4, 0))
	if _visual != null:
		var fade := create_tween()
		fade.tween_property(_visual, "scale", Vector3(0.1, 0.1, 0.1), 1.0)


func _spawn(id: StringName, sid: StringName, offset: Vector3) -> void:
	var pickup := PICKUP_SCENE.instantiate() as StaticBody3D
	if pickup == null:
		return
	pickup.name = String(sid).replace(".", "_")
	# The boss dies in the air. Its drops must land on the ground or the
	# player's 3 m interaction ray can never reach them.
	var ground := Vector3(global_position.x + offset.x, 0.4, global_position.z + offset.z)
	pickup.position = ground
	pickup.set("item_id", id)
	pickup.set("save_id", sid)
	var data := ItemDatabase.get_item(id)
	if data != null and data.icon != null:
		pickup.set("sprite_texture", data.icon)
	# A small light makes a dropped rarity findable in long grass.
	var glow := OmniLight3D.new()
	glow.name = "DropGlow"
	glow.light_color = Color(1.0, 0.82, 0.48)
	glow.light_energy = 0.9
	glow.omni_range = 3.0
	glow.shadow_enabled = false
	pickup.add_child(glow)
	var owner_node := get_parent()
	if owner_node == null:
		owner_node = get_tree().current_scene
	if owner_node != null:
		owner_node.add_child(pickup)


# --- persistence: health restarts, defeat is remembered


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"defeated": defeated or QuestLog.has_flag(StringName("bee.%s.defeated" % save_id))}


func load_data(data: Dictionary) -> void:
	if not bool(data.get("defeated", false)):
		return
	defeated = true
	if _visual != null:
		_visual.visible = false
	collision_layer = 0
	collision_mask = 0
