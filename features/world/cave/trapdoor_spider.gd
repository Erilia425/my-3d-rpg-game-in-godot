class_name TrapdoorSpider
extends CharacterBody3D
## A physical ambush spider buried under loose dirt.
##
## It is NOT a Ghost Spider: ordinary silk, a hidden burrow and a tension line.
## Touching the line makes it lunge; a lunge that misses leaves it exposed for a
## moment, which is the lesson the Burrow Hall teaches. If nobody interrupts it
## it burrows again. The last one drops Key One when killed.
##
## The body stays out of the enemy group and off the enemy layer while hidden,
## so the player's melee sweep cannot hit something they cannot see.

@export var save_id: StringName = &""
## Item and save id left behind on death. Empty disables the drop.
@export var drops_item: StringName = &""
@export var drops_save_id: StringName = &""
@export var lunge_speed: float = 9.0
@export var lunge_seconds: float = 0.45
@export var attack_damage: float = 8.0
@export var retreat_seconds: float = 4.0
@export var exposed_seconds: float = 2.5
@export var tension_length: float = 4.0
## A guard spider stands openly in front of the boss instead of hiding in a
## burrow. It still lunges, still leaves itself open, and dies the same way.
@export var guard_mode: bool = false

enum State { HIDDEN, LUNGING, GUARD, EXPOSED, DEAD }

var state: State = State.HIDDEN
var _health: HealthComponent
var _line: Area3D
var _visual: Node3D
var _timer := 0.0
var _target := Vector3.ZERO
var _was_hit := false
var _hit_once := false

const PICKUP_SCENE := preload("res://features/interaction/world_pickup.tscn")
const DIRT := Color(0.3, 0.24, 0.18, 1)
const SHELL := Color(0.16, 0.12, 0.1, 1)


func _ready() -> void:
	_health = get_node_or_null("HealthComponent") as HealthComponent
	_visual = get_node_or_null("Visual") as Node3D
	if _health != null:
		_health.died.connect(_on_died)
		_health.damaged.connect(_on_damaged)

	if not save_id.is_empty():
		add_to_group(&"saveable")
	_build_burrow()
	_build_line()
	if guard_mode:
		_set_guard()
	else:
		_set_hidden()


func _build_burrow() -> void:
	var hole := TownParts.material(Color(0.04, 0.03, 0.03, 1), 1.0)
	var soil := TownParts.material(DIRT, 0.98)
	TownParts.cylinder(self, "BurrowMouth", Vector3(0, 0.015, 0), 0.75, 0.85, 0.06, hole)
	for i in 9:
		var a := TAU * float(i) / 9.0
		TownParts.sphere(self, "LooseDirt%d" % i,
			Vector3(cos(a) * 0.82, 0.06, sin(a) * 0.82), 0.14, 0.12, soil)

	if _visual == null:
		return
	var shell := TownParts.material(SHELL, 0.92)
	TownParts.sphere(_visual, "Abdomen", Vector3(0, 0.3, -0.28), 0.34, 0.46, shell)
	TownParts.sphere(_visual, "Head", Vector3(0, 0.3, 0.22), 0.25, 0.3, shell)
	for side in [-1.0, 1.0]:
		for i in 3:
			var at := Vector3(side * 0.3, 0.28, 0.2 - float(i) * 0.26)
			var leg := TownParts.cylinder(_visual, "Leg%d%d" % [int(side), i], at,
				0.03, 0.02, 0.62, shell, Vector3(0, 0, deg_to_rad(side * 62.0)), 6)
			leg.rotation.x = deg_to_rad(-18.0 + float(i) * 12.0)

	# Painted sprite replaces the primitive look from the street-facing view;
	# the meshes above stay as the physical silhouette for collisions.
	var tex := preload("res://assets/from_2d/sprites/trapdoor_spider.png")
	var art := Sprite3D.new()
	art.name = "SpiderArt"
	art.texture = tex
	art.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	art.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	art.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	art.shaded = false
	art.double_sided = true
	art.pixel_size = 1.3 / float(maxi(tex.get_height(), 1))
	art.position = Vector3(0, 0.7, 0)
	_visual.add_child(art)


func _build_line() -> void:
	_line = Area3D.new()
	_line.name = "TensionLine"
	_line.collision_layer = 0
	_line.collision_mask = 2
	_line.position = Vector3(0, 0.35, 1.4)
	_line.body_entered.connect(_on_line_crossed)
	add_child(_line)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(tension_length, 0.7, 0.18)
	shape.shape = box
	_line.add_child(shape)

	var silk := TownParts.material(Color(0.72, 0.7, 0.66, 0.9), 0.9)
	TownParts.cylinder(self, "LineStrand", Vector3(0, 0.12, 1.4),
		0.012, 0.012, tension_length, silk, Vector3(0, 0, deg_to_rad(90.0)), 5)


func _set_guard() -> void:
	state = State.GUARD
	if _visual != null:
		_visual.visible = true
	collision_layer = 4
	collision_mask = 3
	add_to_group(&"enemy")
	if _line != null:
		_line.monitoring = false


func _set_hidden() -> void:
	state = State.HIDDEN
	if _visual != null:
		_visual.visible = false
	collision_layer = 0
	collision_mask = 0
	if is_in_group(&"enemy"):
		remove_from_group(&"enemy")


func _on_line_crossed(body: Node3D) -> void:
	if HidingState.is_hidden():
		return
	if state != State.HIDDEN or not body.is_in_group(&"player"):
		return
	_target = body.global_position
	state = State.LUNGING
	_timer = 0.0
	if _visual != null:
		_visual.visible = true
	collision_layer = 4
	collision_mask = 3
	add_to_group(&"enemy")
	Events.notification_requested.emit("The dirt gives way — a trapdoor spider lunges!")


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if state == State.HIDDEN:
		return

	if state == State.GUARD:
		if HidingState.is_hidden():
			return
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		if player == null:
			return
		var flat := Vector3(
			player.global_position.x - global_position.x, 0.0,
			player.global_position.z - global_position.z
		)
		# Stand facing whoever comes down the passage.
		rotation.y = atan2(flat.x, flat.z)
		if flat.length() <= 6.0:
			_target = player.global_position
			state = State.LUNGING
			_timer = 0.0
			Events.notification_requested.emit("A guard spider lunges from in front of the nest.")
		return

	_timer += delta
	if state == State.LUNGING:
		var toward := Vector3(_target.x - global_position.x, 0.0, _target.z - global_position.z)
		if toward.length() > 0.4 and _timer < lunge_seconds:
			velocity = toward.normalized() * lunge_speed
		else:
			velocity = Vector3.ZERO
			_strike_nearby()
			state = State.EXPOSED
			_timer = 0.0
		move_and_slide()
		return

	# Exposed: the spider is open to a counter-attack. It burrows again if the
	# player does nothing, which is the "trigger it when ready" choice in the
	# design document.
	velocity = Vector3.ZERO
	if not _was_hit and _timer >= retreat_seconds:
		if guard_mode:
			_set_guard()
		else:
			_set_hidden()
			_line.monitoring = true
			Events.notification_requested.emit("The spider slips back into its burrow.")
		return
	if _was_hit and _timer >= exposed_seconds * 2.0:
		if guard_mode:
			_set_guard()
		else:
			_set_hidden()
			_line.monitoring = true
		_was_hit = false


func _strike_nearby() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or global_position.distance_to(player.global_position) > 1.6:
		return
	if player.has_method("get_health_component"):
		var health := player.call("get_health_component") as HealthComponent
		if health != null:
			var before := health.get_health()
			health.take_damage(attack_damage)
			if health.get_health() < before:
				Events.notification_requested.emit("A trapdoor spider bites you!")


## The Cinder Wand's Ember Core upgrade uses this instead of a melee sweep.
func take_fire_damage(amount: float) -> void:
	if state == State.DEAD or _health == null:
		return
	_health.take_damage(amount)


func _on_damaged(_amount: float) -> void:
	_was_hit = true
	_timer = 0.0
	# A hit while hidden is impossible; a hit while exposed cancels the retreat.
	if state == State.HIDDEN:
		return
	state = State.EXPOSED


func _on_died() -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	if is_in_group(&"enemy"):
		remove_from_group(&"enemy")
	if _line != null:
		_line.monitoring = false
	if not drops_item.is_empty() and not _hit_once:
		_hit_once = true
		_spawn_drop()
	SpiderSilk.drop(get_parent(), global_position, save_id)

	var fade := create_tween()
	if _visual != null:
		fade.tween_property(_visual, "scale", Vector3(0.1, 0.1, 0.1), 0.6)
		_children_visible(false)


func _children_visible(value: bool) -> void:
	for child in get_children():
		var mesh := child as MeshInstance3D
		if mesh != null:
			mesh.visible = value


func _spawn_drop() -> void:
	var pickup := PICKUP_SCENE.instantiate() as StaticBody3D
	if pickup == null:
		return
	pickup.name = String(drops_save_id).replace(".", "_")
	if drops_save_id.is_empty():
		pickup.name = "TrapdoorDrop"
	pickup.position = global_position + Vector3(0, 0.4, 0)
	pickup.set("item_id", drops_item)
	pickup.set("save_id", drops_save_id)
	var data := ItemDatabase.get_item(drops_item)
	if data != null and data.icon != null:
		pickup.set("sprite_texture", data.icon)
	# Prefer the node that owns the spider (the dungeon), so the drop survives
	# even when the cave is embedded in a tool or test scene.
	var owner_node := get_parent()
	if owner_node == null:
		owner_node = get_tree().current_scene
	if owner_node == null:
		owner_node = get_tree().root
	owner_node.add_child(pickup)
	Events.notification_requested.emit("A small key lies in the disturbed dirt.")


# --- persistence -----------------------------------------------------------


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"dead": state == State.DEAD}


func load_data(data: Dictionary) -> void:
	if not bool(data.get("dead", false)):
		return
	state = State.DEAD
	if _visual != null:
		_visual.visible = false
	if _line != null:
		_line.monitoring = false
	collision_layer = 0
	collision_mask = 0
