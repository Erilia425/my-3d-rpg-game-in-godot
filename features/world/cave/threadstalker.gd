class_name Threadstalker
extends CharacterBody3D
## A ceiling-hanging spider of the Web Below, the third species the design
## called for after the core loop was proven.
##
## It is a physical offspring, not a Ghost Spider. It watches from above, drops
## behind the player when they pass beneath, tugs them back briefly with a silk
## line, then climbs away. Rewards a small thread when defeated.

@export var save_id: StringName = &""
@export var drop_height: float = 3.4
@export var detect_range: float = 7.0
@export var attack_damage: float = 6.0
@export var tugs: int = 2
@export var tether_seconds: float = 1.2

enum State { WATCHING, DROPPING, RETREATING, DEAD }

var state: State = State.WATCHING
var _health: HealthComponent
var _visual: Node3D
var _player: Node3D
var _home_y := 0.0
var _timer := 0.0
var _tether_left := 0

const THREAD := &"item.hearth_silk_thread"
const PICKUP_SCENE := preload("res://features/interaction/world_pickup.tscn")
const BODY := Color(0.2, 0.17, 0.2, 1)


func _ready() -> void:
	_health = get_node_or_null("HealthComponent") as HealthComponent
	_visual = get_node_or_null("Visual") as Node3D
	if _health != null:
		_health.died.connect(_on_died)
	_home_y = global_position.y
	if not save_id.is_empty():
		add_to_group(&"saveable")
	add_to_group(&"enemy")
	_build_body()


func _build_body() -> void:
	if _visual == null:
		return
	var silk := TownParts.material(BODY, 0.94)
	var thread := TownParts.material(Color(0.78, 0.76, 0.82, 0.8), 0.9)
	TownParts.sphere(_visual, "Body", Vector3(0, 0, 0), 0.34, 0.42, silk)
	TownParts.sphere(_visual, "Head", Vector3(0, -0.32, 0.12), 0.2, 0.24, silk)
	for side in [-1.0, 1.0]:
		for i in 3:
			var at := Vector3(side * 0.28, 0.1 - float(i) * 0.18, 0)
			var leg := TownParts.cylinder(_visual, "Leg%d%d" % [int(side), i], at,
				0.025, 0.015, 0.8, silk, Vector3(0, 0, deg_to_rad(side * 70.0)), 6)
			leg.rotation.x = deg_to_rad(28.0 + float(i) * 12.0)
	TownParts.cylinder(_visual, "HangLine", Vector3(0, 1.6, 0),
		0.012, 0.012, 3.2, thread, Vector3.ZERO, 5)

	var tex := preload("res://assets/from_2d/sprites/threadstalker.png")
	var art := Sprite3D.new()
	art.name = "SpiderArt"
	art.texture = tex
	art.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	art.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	art.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	art.shaded = false
	art.double_sided = true
	art.pixel_size = 1.4 / float(maxi(tex.get_height(), 1))
	_visual.add_child(art)
	var glow := OmniLight3D.new()
	glow.name = "StalkerGlow"
	glow.light_color = Color(0.7, 0.82, 1.0)
	glow.light_energy = 0.7
	glow.omni_range = 3.5
	glow.shadow_enabled = false
	_visual.add_child(glow)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_player = get_tree().get_first_node_in_group(&"player") as Node3D
	if _player == null:
		return

	match state:
		State.WATCHING:
			var flat := Vector3(
				_player.global_position.x - global_position.x, 0.0,
				_player.global_position.z - global_position.z
			)
			if flat.length() <= detect_range:
				state = State.DROPPING
				_timer = 0.0
				_tether_left = 0
				Events.notification_requested.emit("Something above you moves with the silk.")
		State.DROPPING:
			_timer += delta
			global_position.y = maxf(
				_home_y - drop_height, global_position.y - 9.0 * delta
			)
			if global_position.y <= _home_y - drop_height + 0.05:
				_strike_once()
				state = State.RETREATING
				_timer = 0.0
		State.RETREATING:
			_timer += delta
			if _timer < tether_seconds and _tether_left < tugs:
				_tether_left += 1
				_tug_player()
			global_position.y = minf(_home_y, global_position.y + 5.0 * delta)
			if global_position.y >= _home_y - 0.05:
				state = State.WATCHING
				global_position.y = _home_y


## The Cinder Wand's Ember Core upgrade uses this instead of a melee sweep.
func take_fire_damage(amount: float) -> void:
	if state == State.DEAD or _health == null:
		return
	_health.take_damage(amount)


func _strike_once() -> void:
	if _player == null or global_position.distance_to(_player.global_position) > 2.4:
		return
	if _player.has_method("get_health_component"):
		var health := _player.call("get_health_component") as HealthComponent
		if health != null:
			var before := health.get_health()
			health.take_damage(attack_damage)
			if health.get_health() < before:
				Events.notification_requested.emit("A Threadstalker drops onto you!")


func _tug_player() -> void:
	if _player == null or not _player.has_method("set_environment_speed"):
		return
	_player.call("set_environment_speed", 0.6)
	Events.notification_requested.emit("A silk line pulls at your boots.")
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(_player) and _player.has_method("set_environment_speed"):
		_player.call("set_environment_speed", 1.0)


func _on_died() -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	collision_layer = 0
	collision_mask = 0
	if is_in_group(&"enemy"):
		remove_from_group(&"enemy")
	if not save_id.is_empty():
		QuestLog.set_flag(StringName("web_below.stalker.%s" % save_id))
	SpiderSilk.drop(get_parent(), global_position, save_id)
	_spawn_drop()
	if _visual != null:
		var fade := create_tween()
		fade.tween_property(_visual, "scale", Vector3(0.05, 0.05, 0.05), 0.7)


func _spawn_drop() -> void:
	var pickup := PICKUP_SCENE.instantiate() as StaticBody3D
	if pickup == null:
		return
	pickup.name = "StalkerDrop_%s" % String(save_id).replace(".", "_")
	# It dies near the ceiling; put the silk thread on the floor where E can reach.
	pickup.position = Vector3(global_position.x, 0.4, global_position.z)
	pickup.set("item_id", THREAD)
	var data := ItemDatabase.get_item(THREAD)
	if data != null and data.icon != null:
		pickup.set("sprite_texture", data.icon)
	var owner_node := get_parent()
	if owner_node == null:
		owner_node = get_tree().current_scene
	if owner_node != null:
		owner_node.add_child(pickup)


# --- persistence -----------------------------------------------------------


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	var flag := StringName("web_below.stalker.%s" % save_id)
	return {"dead": state == State.DEAD or QuestLog.has_flag(flag)}


func load_data(data: Dictionary) -> void:
	if not bool(data.get("dead", false)):
		return
	state = State.DEAD
	if _visual != null:
		_visual.visible = false
	collision_layer = 0
	collision_mask = 0
