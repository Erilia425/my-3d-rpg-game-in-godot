class_name Threadling
extends CharacterBody3D
## A small unfinished offspring: the pale spider that watches from the silk.
## Unlike the Ghost Spider scenery, a Threadling is hostile and moves when the
## player comes close. It drops a silk thread where the player can reach it.

@export var save_id: StringName = &""
@export var detect_range: float = 7.0
@export var attack_damage: float = 4.0

var _health: HealthComponent
var _player: Node3D
var _cooldown := 0.0
var _sway := 0.0
var _home := Vector3.ZERO

const THREAD := &"item.hearth_silk_thread"
const PICKUP_SCENE := preload("res://features/interaction/world_pickup.tscn")
const ART := preload("res://assets/from_2d/sprites/threadling.png")


func _ready() -> void:
	_health = get_node_or_null("HealthComponent") as HealthComponent
	if _health != null:
		_health.died.connect(_on_died)
	_home = global_position
	if not save_id.is_empty():
		add_to_group(&"saveable")
	add_to_group(&"enemy")
	_build_art()


func _build_art() -> void:
	var sprite := Sprite3D.new()
	sprite.name = "ThreadlingArt"
	sprite.texture = ART
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.double_sided = true
	# Tall enough to meet a chest-height swing. The old 0.9 m body sat under the
	# melee sphere and read as unhittable even when it was standing in front of you.
	sprite.pixel_size = 1.3 / float(maxi(ART.get_height(), 1))
	sprite.position.y = 0.65
	add_child(sprite)

	# A faint glow makes the pale spider visible in the dark silkworks.
	var glow := OmniLight3D.new()
	glow.name = "ThreadlingGlow"
	glow.light_color = Color(0.82, 0.9, 1.0)
	glow.light_energy = 0.6
	glow.omni_range = 3.0
	glow.shadow_enabled = false
	add_child(glow)


func _physics_process(delta: float) -> void:
	_sway += delta * 2.0
	_player = get_tree().get_first_node_in_group(&"player") as Node3D
	if _player == null:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	var flat := Vector3(
		_player.global_position.x - global_position.x, 0.0,
		_player.global_position.z - global_position.z
	)
	if flat.length() <= detect_range:
		velocity = flat.normalized() * 2.6
		global_position.y = move_toward(global_position.y, 0.2, delta)
		if flat.length() < 1.2 and _cooldown <= 0.0:
			_cooldown = 1.4
			if _player.has_method("get_health_component"):
				var health := _player.call("get_health_component") as HealthComponent
				if health != null:
					var before := health.get_health()
					health.take_damage(attack_damage)
					if health.get_health() < before:
						Events.notification_requested.emit("A Threadling bites you!")
	else:
		velocity = Vector3.ZERO
		global_position.y = _home.y + sin(_sway) * 0.08
	move_and_slide()


func _on_died() -> void:
	if is_in_group(&"enemy"):
		remove_from_group(&"enemy")
	collision_layer = 0
	collision_mask = 0
	QuestLog.set_flag(StringName("web_below.threadling.%s" % save_id))
	SpiderSilk.drop(get_parent(), global_position, save_id)
	var pickup := PICKUP_SCENE.instantiate() as StaticBody3D
	if pickup != null:
		pickup.name = "ThreadlingDrop_%s" % String(save_id).replace(".", "_")
		pickup.position = Vector3(global_position.x, 0.4, global_position.z)
		pickup.set("item_id", THREAD)
		pickup.set("save_id", StringName("save.cave.threadling.%s" % save_id))
		var data := ItemDatabase.get_item(THREAD)
		if data != null and data.icon != null:
			pickup.set("sprite_texture", data.icon)
		var owner_node := get_parent()
		if owner_node != null:
			owner_node.add_child(pickup)
	var fade := create_tween()
	fade.tween_property(self, "scale", Vector3(0.05, 0.05, 0.05), 0.5)


func get_save_id() -> StringName:
	return save_id


func save_data() -> Dictionary:
	return {"dead": not is_in_group(&"enemy")}


func load_data(data: Dictionary) -> void:
	if not bool(data.get("dead", false)):
		return
	if is_in_group(&"enemy"):
		remove_from_group(&"enemy")
	collision_layer = 0
	collision_mask = 0
	visible = false
