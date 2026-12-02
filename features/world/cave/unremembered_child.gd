class_name UnrememberedChild
extends CharacterBody3D
## The boss of The Web Below: one of the Spider Mother's offspring, not Lirael.
##
## Three phases, taught by the rooms before it:
##   1. PROTECTED  — ordinary silk shields a golden memory knot. A blade turns
##                  on the web; the Cinder Wand burns the outer layer.
##   2. EXPOSED    — the knot can be struck with an ordinary weapon.
##   3. UNRAVELLING — at a third health its attacks widen and leave openings.
##
## The memory is never burned: fire only removes what protects it. The
## offspring's fate is deliberately left open — this records a defeat, not an
## ending. See Shared_Lore/THE_WEB_BELOW.md.

enum Phase { PROTECTED, EXPOSED, UNRAVELLING }
enum Move { LUNGE, SNARE, DROP, SWEEP, CRY }

@export var aggro_range: float = 14.0
@export var move_speed: float = 2.2
@export var lunge_speed: float = 10.0
@export var attack_interval: float = 3.2
@export var burn_range: float = 4.5

var phase: Phase = Phase.PROTECTED
var engaged := false
var defeated := false
## Mirrors BurnableSilk's flag so the shared tool action can read it safely.
var burned := false

var _health: HealthComponent
var _visual: Node3D
var _player: Node3D
var _cooldown := 1.0
var _dash := 0.0
var _dash_dir := Vector3.ZERO
var _immune_notice := 0.0
var _action: Move = Move.LUNGE

const MEMORY_THREAD := &"item.memory_thread"
## The boss's crafting reward, matching the spindles of the Spider Mother.
const CHILD_SPINDLE := &"item.childs_spindle"
const DEFEAT_FLAG := &"web_below.child_defeated"
const PICKUP_SCENE := preload("res://features/interaction/world_pickup.tscn")
const SILK := Color(0.82, 0.8, 0.84, 1)
const DARK := Color(0.24, 0.2, 0.24, 1)
const GOLD := Color(1.0, 0.78, 0.32, 1)


func _ready() -> void:
	_health = get_node_or_null("HealthComponent") as HealthComponent
	_visual = get_node_or_null("Visual") as Node3D
	if _health != null:
		_health.died.connect(_on_died)
		_health.damaged.connect(_on_damaged)
	_build_body()
	# Not a saveable: a reload restarts the fight. Only the defeat flag in
	# QuestLog survives, through the shared save block.


func _build_body() -> void:
	if _visual == null:
		return
	var silk := TownParts.material(SILK, 0.9)
	var dark := TownParts.material(DARK, 0.95)
	var glow := TownParts.material(GOLD, 0.4)
	glow.emission_enabled = true
	glow.emission = GOLD
	glow.emission_energy_multiplier = 0.9

	TownParts.sphere(_visual, "Abdomen", Vector3(0, 0.7, -0.9), 1.0, 1.25, silk)
	TownParts.sphere(_visual, "Knot", Vector3(0, 0.95, -0.85), 0.42, 0.55, glow)
	TownParts.sphere(_visual, "Head", Vector3(0, 0.75, 0.85), 0.62, 0.7, dark)
	for side in [-1.0, 1.0]:
		for i in 4:
			var a := -0.8 + float(i) * 0.55
			var at := Vector3(side * (0.7 + float(i) * 0.12), 0.75, a)
			var leg := TownParts.cylinder(_visual, "Leg%d%d" % [int(side), i], at,
				0.07, 0.04, 2.2, silk, Vector3(0, 0, deg_to_rad(side * 68.0)), 6)
			leg.rotation.x = deg_to_rad(-30.0 + float(i) * 14.0)
	# Fragments of small objects caught in the silk.
	var memento := TownParts.material(Color(0.58, 0.42, 0.26, 1), 0.9)
	TownParts.box(_visual, "Button", Vector3(-0.55, 1.2, -0.6), Vector3(0.16, 0.16, 0.05), memento)
	TownParts.box(_visual, "Ribbon", Vector3(0.6, 1.05, -0.5), Vector3(0.36, 0.08, 0.03), memento)


func _physics_process(delta: float) -> void:
	if defeated:
		return
	if not engaged:
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
		if _player != null and global_position.distance_to(_player.global_position) <= aggro_range:
			_engage()
		return

	_cooldown -= delta
	_immune_notice = maxf(_immune_notice - delta, 0.0)

	if _dash > 0.0:
		_dash -= delta
		velocity = _dash_dir * lunge_speed
		if _player != null and global_position.distance_to(_player.global_position) < 1.7:
			_strike_player(8.0)
	else:
		velocity = Vector3.ZERO
		if _player != null:
			var to := Vector3(
				_player.global_position.x - global_position.x, 0.0,
				_player.global_position.z - global_position.z
			)
			if to.length() > 2.2 and to.length() < 18.0:
				velocity = to.normalized() * move_speed
			if _cooldown <= 0.0:
				_choose_attack()
	move_and_slide()


func _engage() -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
	engaged = true
	_cooldown = 1.2
	if phase == Phase.PROTECTED:
		add_to_group(&"burnable_silk")
	Events.boss_engaged.emit("The Unremembered Child", float(
		_health.get_max_health() if _health != null else 100.0
	))
	Events.boss_health_changed.emit(
		_health.get_health() if _health != null else 100.0,
		_health.get_max_health() if _health != null else 100.0
	)


func _choose_attack() -> void:
	var moves: Array = [Move.LUNGE, Move.SNARE, Move.DROP, Move.SWEEP, Move.CRY]
	_action = moves[randi() % moves.size()]
	_cooldown = attack_interval
	match _action:
		Move.LUNGE:
			if _player != null:
				_dash_dir = Vector3(
					_player.global_position.x - global_position.x, 0.0,
					_player.global_position.z - global_position.z
				).normalized()
			_dash = 0.35
			Events.notification_requested.emit("The Child rushes forward on eight legs.")
		Move.SNARE:
			Events.notification_requested.emit("A strand is drawn across the floor.")
			_snare_player()
		Move.DROP:
			Events.notification_requested.emit("Its shadow lifts. Watch where it falls.")
			_drop_attack()
		Move.SWEEP:
			Events.notification_requested.emit("The front legs sweep the ground.")
			if _player != null and global_position.distance_to(_player.global_position) < 3.2:
				_strike_player(6.0)
		Move.CRY:
			Events.notification_requested.emit("A lullaby comes from inside the silk. The walls seem to breathe.")


func _snare_player() -> void:
	if _player == null or not _player.has_method("set_environment_speed"):
		return
	if global_position.distance_to(_player.global_position) > 9.0:
		return
	_player.call("set_environment_speed", 0.55)
	await get_tree().create_timer(1.6).timeout
	if is_instance_valid(_player) and _player.has_method("set_environment_speed"):
		_player.call("set_environment_speed", 1.0)


func _drop_attack() -> void:
	if _visual == null:
		return
	var base := _visual.position.y
	var lift := create_tween()
	lift.tween_property(_visual, "position:y", base + 2.4, 0.35)
	lift.tween_property(_visual, "position:y", base, 0.3)
	await lift.finished
	if is_instance_valid(_player) and global_position.distance_to(_player.global_position) < 2.6:
		_strike_player(9.0)


func _strike_player(amount: float) -> void:
	if _player == null or not _player.has_method("get_health_component"):
		return
	var health := _player.call("get_health_component") as HealthComponent
	if health != null:
		var before := health.get_health()
		health.take_damage(amount)
		if health.get_health() < before:
			Events.notification_requested.emit("The Unremembered Child strikes you!")


## The wand's target hook. Only the *outer* ordinary silk is burnable.
func try_burn(_from: Node3D) -> bool:
	if defeated or not engaged or phase != Phase.PROTECTED:
		return false
	if _player != null and global_position.distance_to(_player.global_position) > burn_range:
		return false
	phase = Phase.EXPOSED
	burned = true
	FireBurst.spawn(
		get_tree().current_scene,
		_player.global_position + Vector3(0, 1.0, 0),
		global_position + Vector3(0, 1.2, 0)
	)
	if is_in_group(&"burnable_silk"):
		remove_from_group(&"burnable_silk")
	Events.notification_requested.emit("The outer web falls away. A golden knot is showing.")
	Events.boss_phase_changed.emit("The Memory Knot")
	return true


func _on_damaged(amount: float) -> void:
	if _health == null or defeated:
		return
	Events.boss_health_changed.emit(_health.get_health(), _health.get_max_health())
	if phase == Phase.PROTECTED:
		# The blade turns on ordinary webbing. Restore the hit; only fire opens it.
		_health.set_health(_health.get_health() + amount)
		if _immune_notice <= 0.0:
			_immune_notice = 2.5
			Events.notification_requested.emit("The outer silk turns the blade. Burn it first.")
		return
	# Exposed: the knot is a real weak point.
	if phase == Phase.EXPOSED and _health.get_fraction() <= 0.35:
		phase = Phase.UNRAVELLING
		attack_interval = maxf(attack_interval * 0.65, 1.4)
		Events.boss_phase_changed.emit("Unravelling")
		Events.notification_requested.emit("Its threads are coming loose. It strikes wider now.")


func _on_died() -> void:
	if defeated:
		return
	defeated = true
	velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	if is_in_group(&"enemy"):
		remove_from_group(&"enemy")
	if is_in_group(&"burnable_silk"):
		remove_from_group(&"burnable_silk")
	QuestLog.set_flag(DEFEAT_FLAG)
	Events.boss_disengaged.emit()
	_spawn_reward()
	if _visual != null:
		var fade := create_tween()
		fade.tween_property(_visual, "scale", Vector3(0.1, 0.1, 0.1), 1.2)
	Events.notification_requested.emit("A small voice hums. One little spider crawls away.")


func _spawn_reward() -> void:
	var owner_node := get_parent()
	if owner_node == null:
		owner_node = get_tree().current_scene
	if owner_node == null:
		return
	_drop_item(owner_node, MEMORY_THREAD, &"save.cave.memory_thread", "MemoryThreadDrop")
	_drop_item(owner_node, CHILD_SPINDLE, &"save.cave.child_spindle", "ChildSpindleDrop")


func _drop_item(owner_node: Node, id: StringName, sid: StringName, node_name: String) -> void:
	var pickup := PICKUP_SCENE.instantiate() as StaticBody3D
	if pickup == null:
		return
	pickup.name = node_name
	# The Arena has its own offset, so convert world space into its local space.
	# Without this the drops land 136 m away and look like they never appeared.
	var world_at := Vector3(
		global_position.x + (-0.6 if id == CHILD_SPINDLE else 0.6), 0.4,
		global_position.z
	)
	pickup.position = owner_node.to_local(world_at)
	pickup.set("item_id", id)
	pickup.set("save_id", sid)
	var data := ItemDatabase.get_item(id)
	if data != null and data.icon != null:
		pickup.set("sprite_texture", data.icon)
	var glow := OmniLight3D.new()
	glow.name = "DropGlow"
	glow.light_color = Color(1.0, 0.8, 0.46)
	glow.light_energy = 1.0
	glow.omni_range = 3.0
	glow.shadow_enabled = false
	pickup.add_child(glow)
	owner_node.add_child(pickup)


# --- persistence -----------------------------------------------------------
# Health is deliberately not saved: a reload restarts the fight. Only the
# defeat flag lives on through QuestLog, so a cleared dungeon stays cleared.

func get_phase_name() -> String:
	match phase:
		Phase.PROTECTED:
			return "Protected"
		Phase.EXPOSED:
			return "Exposed"
		Phase.UNRAVELLING:
			return "Unravelling"
	return "Defeated"
