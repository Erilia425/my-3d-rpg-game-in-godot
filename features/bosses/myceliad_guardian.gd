class_name MyceliadGuardian
extends CharacterBody3D
## The second boss: a warden grown out of the Myceliad, not a monster sitting on
## treasure. It is hostile because the network under the Hollow is being cut and
## it can feel every cut.
##
## The fight deliberately reuses the Spider Mother's shape: a passive start, a
## glowing weak point that only opens during attacks, two health phases, a
## kneeling stage, and endings written through `BossRewards`. What is new is the
## **restore** ending: a player carrying Thread Sight (the first boss's sense)
## can right-click at the kneeling stage to mend the bond instead of ending it.
##
## Its health is never saved. `BossRewards.has_outcome()` is, so a reload walks
## into an empty chamber rather than a second reward.

signal core_struck(amount: float)

enum State {
	DORMANT,
	PHASE1,
	PHASE2,
	BEATEN,
	SLAIN,
	SPARED,
	RESTORED,
}

const BEATEN_FLOOR := 0.06
const MERCY_SECONDS := 25.0
const CORE_POSITION := Vector3(0, 1.55, -0.95)

@export var max_health: float = 360.0
@export var move_speed: float = 1.4
@export var swipe_range: float = 3.8
@export var swipe_damage: float = 12.0
@export var swipe_cooldown: float = 2.9
@export var pulse_cooldown: float = 9.0
@export var pulse_damage: float = 9.0
@export var pulse_radius: float = 6.5
@export var awaken_range: float = 14.0
@export var weak_multiplier: float = 2.0
@export var tendril_damage: float = 10.0
@export var tendril_radius: float = 1.45
@export var tendril_slow: float = 0.65
@export var tendril_slow_seconds: float = 2.5

var _health: HealthComponent
var _core: StaticBody3D
var _core_health: HealthComponent
var _player: PlayerController
var _state: State = State.DORMANT
var _action: StringName = &"idle"
var _action_time := 0.0
var _cooldown := 0.0
var _pulse_wait := 0.0
var _exposed := 0.0
var _mercy := 0.0
var _think := 0.0
var _quiet_wait := 0.0
var _tendril_next := false
var _tendril_target := Vector3.ZERO
var _rng := RandomNumberGenerator.new()

var _model: Node3D
var _core_light: OmniLight3D
var _plates: Array[MeshInstance3D] = []
var _waking := false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	add_to_group(&"interactable")
	_rng.seed = 20261114
	_build_model()
	_build_health()
	_build_core()
	if BossRewards.has_outcome(BossRewards.MYCELIAD_GUARDIAN):
		_become_absent()


# --- read-only view --------------------------------------------------------


func get_state_name() -> StringName:
	match _state:
		State.DORMANT:
			return &"DORMANT"
		State.PHASE1:
			return &"PHASE1"
		State.PHASE2:
			return &"PHASE2"
		State.BEATEN:
			return &"BEATEN"
		State.SLAIN:
			return &"SLAIN"
		State.SPARED:
			return &"SPARED"
		State.RESTORED:
			return &"RESTORED"
	return &"UNKNOWN"


func get_phase() -> int:
	match _state:
		State.PHASE2:
			return 2
		State.BEATEN, State.SLAIN, State.SPARED, State.RESTORED:
			return 3
		State.PHASE1:
			return 1
	return 0


func is_hostile() -> bool:
	return _state == State.PHASE1 or _state == State.PHASE2


func is_beaten() -> bool:
	return _state == State.BEATEN


func is_finished() -> bool:
	return _state == State.SLAIN or _state == State.SPARED or _state == State.RESTORED


func get_health() -> float:
	return 0.0 if _health == null else _health.get_health()


## Tests and tools use these; the game never does.
func force_awaken() -> void:
	if _state != State.DORMANT:
		return
	_begin_fight()


func force_expose() -> void:
	_open_core(5.0)


# --- the fight -------------------------------------------------------------


func _physics_process(delta: float) -> void:
	match _state:
		State.DORMANT:
			_think -= delta
			if _think <= 0.0:
				_think = 0.3
				_maybe_awaken()
		State.PHASE1, State.PHASE2:
			if Game.state != Game.State.PLAYING:
				_stop()
				return
			_fight(delta)
		State.BEATEN:
			if Game.state != Game.State.PLAYING:
				_stop()
				return
			_tick_beaten(delta)


func _maybe_awaken() -> void:
	var player := _current_player()
	if player == null:
		return
	if global_position.distance_to(player.global_position) > awaken_range:
		return
	_engage()


func _engage() -> void:
	if _state != State.DORMANT or _waking:
		return
	_waking = true

	Events.dialogue_requested.emit(
		"The Myceliad Guardian", "Warden of the Deep Roots",
		PackedStringArray(
			[
				"You are standing on a wound.",
				"The network has been cut in three places since the silk-mother went quiet. I feel every one.",
				"Put the blade down and it can still be mended. Keep it up and I will stop the cutting the only way a warden can.",
			]
		)
	)
	# The warning must finish before the Warden moves, or a player reading it is
	# hit while their feet are locked by the dialogue window.
	await _dialogue_closed()
	_waking = false

	if not is_inside_tree() or _state != State.DORMANT:
		return
	_begin_fight()


func _begin_fight() -> void:
	if _health == null:
		return
	_state = State.PHASE1
	_health.set_health(max_health)
	_cooldown = 1.4
	_pulse_wait = pulse_cooldown
	collision_layer = 4

	Events.boss_engaged.emit("The Myceliad Guardian", max_health)
	Events.boss_health_changed.emit(max_health, max_health)
	Events.boss_phase_changed.emit("The Warden")


## Waits for the conversation to close, with a timer fallback so a missing HUD
## cannot leave the Warden asleep forever.
func _dialogue_closed() -> void:
	if not Events.has_signal(&"dialogue_closed"):
		await get_tree().create_timer(2.5, false).timeout
		return

	var tree := get_tree()
	var done := [false]
	var on_closed := func() -> void:
		done[0] = true

	Events.dialogue_closed.connect(on_closed, CONNECT_ONE_SHOT)
	var waited := 0.0
	while not done[0] and waited < 30.0 and is_inside_tree():
		await tree.create_timer(0.2, false).timeout
		waited += 0.2
	if Events.dialogue_closed.is_connected(on_closed):
		Events.dialogue_closed.disconnect(on_closed)


func _fight(delta: float) -> void:
	var player := _current_player()
	if player == null:
		_stop()
		return

	var offset := player.global_position - global_position
	var distance := offset.length()
	_face(offset, delta)
	_tick_clocks(delta)

	if _action != &"idle":
		_action_time -= delta
		if _action_time <= 0.0:
			_resolve_action(distance, player)
	elif _cooldown <= 0.0 and distance <= swipe_range:
		_start_swipe()
	elif _pulse_wait <= 0.0:
		if get_phase() == 2 and _tendril_next:
			_start_tendril(player)
		else:
			_start_pulse()

	_drive(delta, offset, distance)


func _tick_clocks(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_pulse_wait = maxf(_pulse_wait - delta, 0.0)
	_quiet_wait = maxf(_quiet_wait - delta, 0.0)

	if _exposed > 0.0:
		_exposed -= delta
		if _exposed <= 0.0:
			_set_core_open(false)


func _start_swipe() -> void:
	_action = &"swipe"
	_action_time = 0.55
	_cooldown = swipe_cooldown
	_open_core(1.2)
	_say_shared("Its cap splits. Something green is beating underneath.")


func _start_pulse() -> void:
	_action = &"pulse"
	_action_time = 1.6
	_pulse_wait = pulse_cooldown * (0.75 if get_phase() == 2 else 1.0)
	_tendril_next = get_phase() == 2
	_open_core(2.8)
	_say_shared("The Guardian breathes out. The air goes thick and sweet.")


## In its second phase, the Guardian alternates its spore pulse with roots
## aimed at the player's last position. The warning ring makes the safe step
## readable and the open core preserves the existing punish window.
func _start_tendril(player: PlayerController) -> void:
	_action = &"tendril"
	_action_time = 1.15
	_pulse_wait = pulse_cooldown * 1.15
	_tendril_next = false
	_tendril_target = player.global_position
	_open_core(2.5)
	_show_tendril_warning(_tendril_target)
	_say_shared("Roots coil beneath your last step. The cap opens as the ground stirs.")


func _show_tendril_warning(at: Vector3) -> void:
	var warning := MeshInstance3D.new()
	warning.name = "RootTendrilWarning"
	var disc := CylinderMesh.new()
	disc.top_radius = tendril_radius
	disc.bottom_radius = tendril_radius
	disc.height = 0.035
	warning.mesh = disc
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.62, 0.95, 0.34, 0.52)
	material.emission_enabled = true
	material.emission = Color(0.42, 0.95, 0.18, 1.0)
	material.emission_energy_multiplier = 0.65
	warning.material_override = material
	var host := get_tree().current_scene
	if host == null:
		return
	host.add_child(warning)
	warning.global_position = at + Vector3.UP * 0.04
	warning.scale = Vector3(0.2, 1.0, 0.2)
	var tween := create_tween()
	tween.tween_property(warning, "scale", Vector3.ONE, 1.05)
	tween.tween_callback(warning.queue_free)


func _resolve_action(distance: float, player: PlayerController) -> void:
	if _action == &"swipe":
		_land_swipe(distance, player)
	elif _action == &"pulse":
		_land_pulse(player)
	elif _action == &"tendril":
		_land_tendril(player)
	_action = &"idle"
	_action_time = 0.0


func _land_swipe(distance: float, player: PlayerController) -> void:
	if distance > swipe_range + 1.0:
		return
	_hurt_player(player, swipe_damage)


func _land_pulse(player: PlayerController) -> void:
	if global_position.distance_to(player.global_position) > pulse_radius:
		return
	_hurt_player(player, pulse_damage)
	player.set_environment_speed(0.55)
	await get_tree().create_timer(4.0, false).timeout
	if is_instance_valid(player):
		player.set_environment_speed(1.0)


func _land_tendril(player: PlayerController) -> void:
	var player_flat := Vector2(player.global_position.x, player.global_position.z)
	var target_flat := Vector2(_tendril_target.x, _tendril_target.z)
	if player_flat.distance_to(target_flat) > tendril_radius:
		return
	_hurt_player(player, tendril_damage)
	player.set_environment_speed(tendril_slow)
	await get_tree().create_timer(tendril_slow_seconds, false).timeout
	if is_instance_valid(player):
		player.set_environment_speed(1.0)


func _hurt_player(player: PlayerController, damage: float) -> void:
	var health := player.get_health_component()
	if health == null or health.is_dead():
		return
	var armor := 0.0
	var equipment := player.get_equipment_component()
	if equipment != null:
		armor = equipment.get_armor_value()
	health.take_damage(maxf(damage - armor, 1.0))


func _drive(delta: float, offset: Vector3, distance: float) -> void:
	var velocity := self.velocity
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0

	var speed := 0.0
	if _action == &"idle" and distance > 2.9:
		speed = move_speed
		if get_phase() == 2:
			speed *= 1.3

	var flat := Vector3(offset.x, 0.0, offset.z)
	if flat.length_squared() > 0.0001:
		var direction := flat.normalized()
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	self.velocity = velocity
	move_and_slide()


func _face(offset: Vector3, delta: float) -> void:
	var flat := Vector3(offset.x, 0.0, offset.z)
	if flat.length_squared() < 0.0025:
		return
	var wanted := atan2(-flat.x, -flat.z)
	rotation.y = lerp_angle(rotation.y, wanted, clampf(5.0 * delta, 0.0, 1.0))


func _stop() -> void:
	velocity = Vector3.ZERO


# --- the core --------------------------------------------------------------


func _build_health() -> void:
	_health = HealthComponent.new()
	_health.name = "HealthComponent"
	_health.max_health = max_health
	add_child(_health)
	_health.set_health(max_health)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(func() -> void: _finish(&"slain"))


func _build_core() -> void:
	var amber := _material(Color(0.62, 0.92, 0.42, 1), 0.35)
	amber.emission_enabled = true
	amber.emission = Color(0.55, 0.95, 0.35, 1)
	amber.emission_energy_multiplier = 1.3

	var sac := _sphere("Core", CORE_POSITION, 0.34, 0.72, amber)
	sac.scale = Vector3(1.0, 1.1, 0.9)

	_core_light = OmniLight3D.new()
	_core_light.name = "CoreGlow"
	_core_light.position = CORE_POSITION + Vector3(0, 0.1, -0.2)
	_core_light.light_color = Color(0.6, 1.0, 0.42, 1)
	_core_light.light_energy = 0.0
	_core_light.omni_range = 4.5
	_core_light.shadow_enabled = false
	_model.add_child(_core_light)

	var hide := _material(Color(0.36, 0.26, 0.2, 1), 0.98)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var plate := _box(
			"CorePlate%d" % i,
			CORE_POSITION + Vector3(side * 0.15, 0.12, -0.16),
			Vector3(0.4, 0.36, 0.16), hide
		)
		plate.rotation = Vector3(
			deg_to_rad(-14.0), deg_to_rad(side * 26.0), deg_to_rad(side * 12.0)
		)
		_plates.append(plate)

	_core = StaticBody3D.new()
	_core.name = "CoreBody"
	_core.collision_layer = 4
	_core.collision_mask = 0
	_core.add_to_group(&"enemy")
	_core.position = CORE_POSITION
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.4
	shape.shape = sphere
	_core.add_child(shape)

	_core_health = HealthComponent.new()
	_core_health.name = "HealthComponent"
	_core_health.max_health = 9999.0
	_core.add_child(_core_health)
	_core_health.set_health(9999.0)
	_core_health.damaged.connect(_on_core_damaged)
	_model.add_child(_core)
	core_struck.connect(apply_core_hit)


func _on_core_damaged(amount: float) -> void:
	if _core_health != null:
		_core_health.set_health(_core_health.max_health)
	core_struck.emit(amount)


func _set_core_open(open: bool) -> void:
	for plate in _plates:
		if is_instance_valid(plate):
			plate.visible = not open
	if _core_light != null:
		_core_light.light_energy = 1.8 if open else 0.0


func _open_core(seconds: float) -> void:
	_exposed = maxf(_exposed, seconds)
	_set_core_open(true)


## One blow on the core. The body is not in the `enemy` group and has no
## damageable shape, so a swing can only ever find this.
func apply_core_hit(amount: float) -> float:
	if _health == null or amount <= 0.0:
		return 0.0

	if _state == State.BEATEN:
		_finish(&"slain")
		return amount

	if not is_hostile():
		return 0.0

	if _exposed <= 0.0:
		_say_shared("Its cap closes over the green place. Wait for it to breathe.")
		return 0.0

	_exposed = 0.0
	_set_core_open(false)

	var floor_health := max_health * BEATEN_FLOOR
	var allowed := maxf(_health.get_health() - floor_health, 0.0)
	if allowed <= 0.0:
		_finish(&"slain")
		return amount

	var dealt := _health.take_damage(minf(amount * weak_multiplier, allowed))
	_check_phase()
	if is_hostile():
		_action = &"stagger"
		_action_time = 1.2
		_stop()
		_say_shared("It folds its cap around the hurt, and the roots under you flinch.")
	return dealt


func _check_phase() -> void:
	if _health == null:
		return
	var fraction := _health.get_fraction()
	if fraction <= 0.12:
		_enter_beaten()
		return
	if fraction <= 0.62 and get_phase() == 1:
		_state = State.PHASE2
		pulse_cooldown *= 0.8
		Events.boss_phase_changed.emit("The Deep Warden")
		_say_shared("The Guardian stops holding back.")


# --- kneeling --------------------------------------------------------------


func _enter_beaten() -> void:
	if _state == State.BEATEN:
		return
	_state = State.BEATEN
	_action = &"idle"
	_action_time = 0.0
	_exposed = 0.0
	_mercy = MERCY_SECONDS
	collision_layer = 16 # interactable now
	_set_core_open(true)
	_stop()
	Events.boss_phase_changed.emit("The Warden, kneeling")

	var hint := " (E to spare it · right-click to restore the bond)" if can_restore() else " (E to spare it)"
	_say(
		"The Guardian lowers its cap until it touches the moss. Roots hold it up. "
		+ "It is still breathing." + hint
	)


func _tick_beaten(delta: float) -> void:
	var player := _current_player()
	if player != null:
		_face(player.global_position - global_position, delta)
	_stop()
	_mercy -= delta
	if _mercy <= 0.0:
		spare()


func can_restore() -> bool:
	# The first boss's Thread Sight is what lets the player see the severed
	# connection well enough to mend it. This is the cross-boss gate.
	return _state == State.BEATEN and BossRewards.has_ability(&"thread_sight")


func spare() -> void:
	if _state != State.BEATEN:
		return
	_finish(&"spared")


func restore() -> void:
	if not can_restore():
		return
	_finish(&"restored")


func get_interaction_text() -> String:
	if _state != State.BEATEN:
		return ""
	if can_restore():
		return "Spare the Guardian  —  right-click to restore the bond"
	return "Spare the Guardian"


func interact(_interactor: Node) -> void:
	if _state == State.BEATEN:
		spare()


func _unhandled_input(event: InputEvent) -> void:
	if _state != State.BEATEN or not can_restore():
		return
	if not event.is_action_pressed(&"block"):
		return
	var player := _current_player()
	if player == null:
		return
	if global_position.distance_to(player.global_position) > 5.5:
		return
	restore()
	get_viewport().set_input_as_handled()


# --- endings ---------------------------------------------------------------


func _finish(outcome: StringName) -> void:
	if is_finished() or _state == State.DORMANT:
		return

	var first_time := BossRewards.complete(
		BossRewards.MYCELIAD_GUARDIAN, outcome, _current_player()
	)

	match outcome:
		&"slain":
			_state = State.SLAIN
		&"restored":
			_state = State.RESTORED
		_:
			_state = State.SPARED

	_set_core_open(false)
	collision_layer = 0
	_stop()
	set_physics_process(false)
	Events.boss_disengaged.emit()

	if not first_time:
		_hide_after_ending(outcome)
		return

	match outcome:
		&"slain":
			_say("The cap falls open and the green light goes out. The roots keep holding it up anyway.")
		&"restored":
			_say("You put your hands on the split cap and hold it closed. The green light steadies, and the ground under you goes quiet.")
		_:
			_say("It folds itself down into the moss and leaves the tunnel open. Somewhere below, a cut thread finds the other side.")

	_hide_after_ending(outcome)


func _hide_after_ending(outcome: StringName) -> void:
	var tween := create_tween()
	if outcome == &"slain":
		tween.tween_property(_model, "scale", Vector3(1.1, 0.05, 1.1), 1.6)
	elif outcome == &"restored":
		tween.tween_property(_model, "position:y", -1.2, 2.6)
	else:
		tween.tween_property(_model, "position:y", -2.4, 2.2)
	tween.tween_callback(func() -> void:
		if is_instance_valid(self):
			visible = false
	)


func _become_absent() -> void:
	visible = false
	collision_layer = 0
	set_physics_process(false)
	if _core != null:
		_core.collision_layer = 0
	_state = State.SPARED


func _on_health_changed(current: float, maximum: float) -> void:
	Events.boss_health_changed.emit(current, maximum)


# --- look ------------------------------------------------------------------


func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)

	var stalk := _material(Color(0.78, 0.72, 0.6, 1), 0.95)
	var cap := _material(Color(0.42, 0.3, 0.22, 1), 0.98)
	var gill := _material(Color(0.86, 0.82, 0.7, 1), 0.9)
	var moss := _material(Color(0.28, 0.42, 0.26, 1), 0.95)

	var body := _cylinder("Stalk", 0.78, 1.0, 2.0, stalk)
	body.position = Vector3(0, 1.1, 0)

	var dome := _sphere("Cap", Vector3(0, 2.55, -0.1), 1.85, 1.2, cap)
	dome.scale = Vector3(1.25, 0.62, 1.15)

	for i in 7:
		var angle := TAU * float(i) / 7.0
		var g := _cone(
			"Gill%d" % i,
			Vector3(cos(angle) * 1.25, 2.06, -0.1 + sin(angle) * 1.25),
			0.26, 0.55, gill, 5
		)
		g.rotation.x = PI

	for i in 8:
		var angle := TAU * float(i) / 8.0
		var root := _strut(
			"Root%d" % i,
			Vector3(cos(angle) * 0.45, 0.45, sin(angle) * 0.45),
			Vector3(cos(angle) * 1.9, 0.06, sin(angle) * 1.9),
			0.11, moss
		)
		root.name = "Root%d" % i

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.95
	capsule.height = 3.0
	shape.shape = capsule
	shape.position = Vector3(0, 1.5, 0)
	add_child(shape)


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _sphere(
	node_name: String, at: Vector3, radius: float, height: float, material: Material
) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	_model.add_child(instance)
	return instance


func _box(
	node_name: String, at: Vector3, size: Vector3, material: Material
) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	_model.add_child(instance)
	return instance


func _cylinder(
	node_name: String, top: float, bottom: float, height: float, material: Material
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	_model.add_child(instance)
	return instance


func _cone(
	node_name: String, at: Vector3, top: float, height: float, material: Material, sides: int
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.02
	mesh.bottom_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	_model.add_child(instance)
	return instance


func _strut(
	node_name: String, from: Vector3, to: Vector3, thickness: float, material: Material
) -> MeshInstance3D:
	var length := from.distance_to(to)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(thickness, thickness, maxf(length, 0.02))
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = (from + to) * 0.5
	var direction := to - from
	if direction.length_squared() > 0.0001:
		instance.transform = Transform3D(
			Basis.looking_at(direction.normalized(), Vector3.UP), instance.position
		)
	_model.add_child(instance)
	return instance


# --- helpers ---------------------------------------------------------------


func _current_player() -> PlayerController:
	if _player != null and is_instance_valid(_player):
		return _player
	_player = get_tree().get_first_node_in_group(&"player") as PlayerController
	return _player


func _say(text: String) -> void:
	Events.notification_requested.emit(text)


func _say_shared(text: String) -> void:
	if _quiet_wait > 0.0:
		return
	_quiet_wait = 3.0
	_say(text)
