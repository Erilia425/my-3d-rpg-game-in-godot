extends CharacterBody3D
class_name PlayerController
## First/third-person player controller.
##
## New games start in first person. V toggles to third person without moving
## the player or changing the look direction. See AGENTS.md section 7.

enum CameraMode {
	FIRST_PERSON,
	THIRD_PERSON,
}

## Seconds spent blending between two locomotion clips.
const ANIMATION_BLEND_TIME := 0.15
## Below this horizontal speed (m/s) the player counts as standing still.
const WALK_ANIMATION_THRESHOLD := 0.2

## Stable id for the save file. There is exactly one player in a single-player
## game, so a constant id is enough. See AGENTS.md section 8.
const SAVE_ID := &"player"
## A save taken at the instant of death is reloaded at 1 HP instead of leaving
## the player permanently dead.
const MIN_LOADED_HEALTH := 1.0
## Dropped items come back as this scene, with their instance meta intact.
const WORLD_PICKUP_SCENE := preload("res://features/interaction/world_pickup.tscn")
## First-person viewmodel of the equipped item, parented to the head camera.
const HELD_ITEM_SCRIPT := preload("res://features/player/held_item_view.gd")
## Surface footsteps; water and dry leaves have their own emitters.
const FOOTSTEP_SCRIPT := preload("res://features/player/footstep_audio.gd")
## The Cinder Wand is a tool, not a spell: it spends charcoal fuel and only
## touches ordinary physical silk. No mana, no magic branch.
const ITEM_CINDER_WAND := &"item.cinder_wand"
const ITEM_CINDER_FUEL := &"item.cinder_fuel"
const TOOL_RANGE := 4.0

@export_group("Movement")
@export var walk_speed: float = 5.0
@export var sprint_speed: float = 8.0
@export var crouch_speed: float = 2.6
@export var jump_velocity: float = 4.8
@export var gravity: float = 18.0
@export var acceleration: float = 20.0
@export var air_control: float = 0.35
## Stamina spent on each jump. Holding jump keeps hopping until it runs out.
@export var jump_stamina_cost: float = 12.0
## A second forward tap inside this window starts running.
@export var run_double_tap_window: float = 0.3
## Quick Step: a short, stamina-paid dash on the `dodge` action.
const DODGE_SPEED := 14.0
## A ridden horse is faster than any run but still slower than a dodge.
const MOUNT_SPEED_MULTIPLIER := 1.7
const DODGE_STAMINA_COST := 18.0
## How far the camera/head lowers while crouching, in metres.
@export var crouch_head_drop: float = 0.45
## How fast the head blends in and out of the crouch height.
@export var crouch_blend_speed: float = 10.0
## How far the camera/head lowers while sitting on a chair, in metres.
@export var sit_head_drop: float = 0.35

@export_group("Camera")
@export var mouse_sensitivity: float = 0.0022
## Controller right-stick look. The curve slows the centre and accelerates the
## edge, so fine aim is possible without the stick feeling dead.
@export var gamepad_look_speed: float = 2.6
@export var gamepad_look_curve: float = 1.6
@export var min_pitch_degrees: float = -85.0
@export var max_pitch_degrees: float = 85.0

@onready var _head: Node3D = %Head
@onready var _first_person_camera: Camera3D = %FirstPersonCamera
@onready var _third_person_camera: Camera3D = %ThirdPersonCamera
@onready var _visual: Node3D = %Visual
@onready var _animation_player: AnimationPlayer = %AnimationPlayer
@onready var _interaction_component: Node3D = %InteractionComponent
@onready var _health: HealthComponent = %HealthComponent
@onready var _stats: StatsComponent = %StatsComponent
@onready var _inventory: InventoryComponent = %InventoryComponent
@onready var _equipment: EquipmentComponent = %EquipmentComponent
@onready var _flashlight: SpotLight3D = %Flashlight

var camera_mode: CameraMode = CameraMode.FIRST_PERSON
var _pitch := 0.0
var _current_animation: StringName = &""
var _ui_blocked := false
var _attack_lock := 0.0
var _head_stand_height := 0.0
var _run_engaged := false
var _crouching := false
var _sitting := false
## Hiding is transient, like sitting: the spot owns where the body goes while
## hidden, and this controller owns how to get back out. `HidingState` is only a
## static read flag so creatures never need to scan the tree for the player.
var _hide_spot: Node = null
## Riding is transient like sitting: a new scene always starts on foot.
var _mounted := false
## Base look speed, before the settings multiplier is applied.
var _base_mouse_sensitivity := 0.0022
var _hide_return_position := Vector3.ZERO
var _hide_return_yaw := 0.0
var _last_forward_press_msec := -100000
## Multiplier applied to every ground speed while standing in an environment
## that slows the player (river wading, later mud or snow). `1.0` is normal.
var _environment_speed_scale := 1.0
## World-space drift from an environment volume (a river's current). Kept small
## and separate from input so the player can always walk against it.
var _environment_current := Vector3.ZERO
## Aiming slows movement while a ranged weapon is drawn.
var _aiming := false
var _aim_speed_scale := 1.0

# Base values captured once, before any skill or shop bonus is applied. Every
# call to `apply_progression()` recomputes the totals from these, so buying a
# rank twice can never stack the same bonus twice.
var _base_walk_speed := 5.0
var _base_sprint_speed := 8.0
var _base_max_health := 100.0
var _base_max_stamina := 100.0
var _base_inventory_capacity := 24
var _air_jumps_left := 1
## Air tracking for `MovementStats`: the last floor height, the highest point of
## the current hop, and how long the boots have been off the ground.
var _airborne := false
var _ground_y := 0.0
var _peak_y := 0.0
var _air_time := 0.0
## Partial practice counters, banked only once a whole unit is reached.
var _practice_distance := 0.0
var _practice_stealth_time := 0.0
var _sense_timer := 0.0


func _ready() -> void:
	add_to_group(&"saveable")
	# A new scene always starts outside any cabinet, even if the previous scene
	# was left mid-hide, so the static flag can never leak across a load.
	HidingState.reset()
	_head_stand_height = _head.position.y
	_equipment.setup(_inventory)

	_base_mouse_sensitivity = mouse_sensitivity
	apply_mouse_sensitivity(float(Settings.get_setting("input/mouse_sensitivity", 1.0)))
	_base_walk_speed = walk_speed
	_base_sprint_speed = sprint_speed
	_base_max_health = _health.max_health
	_base_max_stamina = _stats.max_stamina
	_base_inventory_capacity = _inventory.capacity
	apply_progression()
	apply_character_profile()

	# The held-item view lives on the camera, so it never appears in third
	# person and never has to be hidden by the camera rig.
	_first_person_camera.add_child(HELD_ITEM_SCRIPT.new())

	var footsteps := FOOTSTEP_SCRIPT.new()
	footsteps.name = "FootstepAudio"
	add_child(footsteps)

	_set_camera_mode(CameraMode.FIRST_PERSON, false)
	# Announce once after the whole scene is ready, so the HUD can match its
	# crosshair to the starting perspective.
	_announce_camera_mode.call_deferred()


func _announce_camera_mode() -> void:
	Events.camera_mode_changed.emit(is_first_person())


## Applies the name-and-looks choice from CharacterProfile without touching
## collision, camera height or any gameplay stat. The saved profile is loaded
## after the player scene is built, so `load_data()` calls this again.
func apply_character_profile() -> void:
	var tint := CharacterProfile.get_tint()
	if is_instance_valid(_visual):
		_visual.scale = Vector3.ONE * CharacterProfile.get_build_scale()
		# Third person shows the real articulated humanoid, not a flat portrait.
		# The billboard is kept for first-person-free scenes but never worn.
		var portrait := _visual.get_node_or_null("Portrait") as Sprite3D
		if portrait != null:
			portrait.modulate = tint
			portrait.visible = false
		var model := _visual.get_node_or_null("Model")
		if model != null:
			model.visible = true
			var marker := model.get_node_or_null("FacingMarker") as MeshInstance3D
			if marker != null:
				marker.visible = false
			for node in model.find_children("*", "MeshInstance3D", true, false):
				var mesh := node as MeshInstance3D
				if mesh == null or mesh.name == &"FacingMarker":
					continue
				if String(mesh.name).begins_with("Custom"):
					continue
				var source := mesh.get_surface_override_material(0) as StandardMaterial3D
				if source == null:
					continue
				# One duplicated material per part, reused on later loads. The
				# original sub-resource stays untouched for other instances.
				var base: Color = source.albedo_color
				var copy: StandardMaterial3D
				if mesh.has_meta("profile_base_color"):
					base = mesh.get_meta("profile_base_color") as Color
					copy = mesh.get_meta("profile_material") as StandardMaterial3D
				else:
					mesh.set_meta("profile_base_color", base)
					copy = source.duplicate() as StandardMaterial3D
					mesh.set_meta("profile_material", copy)
					mesh.set_surface_override_material(0, copy)
				if is_instance_valid(copy):
					copy.albedo_color = base * tint
			_apply_custom_appearance(model as Node3D)


func _apply_custom_appearance(model: Node3D) -> void:
	if model == null:
		return
	var head := model.get_node_or_null("HeadMesh") as MeshInstance3D
	var head_at: Vector3 = head.position if head != null else Vector3(0.0, 1.59, 0.0)

	var hair_root := model.get_node_or_null("CustomHair") as Node3D
	if hair_root == null:
		hair_root = Node3D.new()
		hair_root.name = "CustomHair"
		model.add_child(hair_root)
	hair_root.position = head_at
	_clear_generated(hair_root)
	var face_root := model.get_node_or_null("CustomFace") as Node3D
	if face_root == null:
		face_root = Node3D.new()
		face_root.name = "CustomFace"
		model.add_child(face_root)
	face_root.position = head_at
	_clear_generated(face_root)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = CharacterProfile.get_eye_color()
	eye_mat.roughness = 0.45
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.026
	eye_mesh.height = 0.052
	_custom_mesh(face_root, "CustomEyeL", eye_mesh, Vector3(-0.052, 0, -0.133), eye_mat)
	_custom_mesh(face_root, "CustomEyeR", eye_mesh, Vector3(0.052, 0, -0.133), eye_mat)

	var style := String(CharacterProfile.get_hair_style())
	if style == "bald":
		return
	var hair_mat := StandardMaterial3D.new()
	hair_mat.albedo_color = CharacterProfile.get_hair_color()
	hair_mat.roughness = 0.92
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.165
	cap_mesh.height = 0.33
	var cap_scale := Vector3(1.05, 0.52, 1.05)
	match style:
		"afro": cap_scale = Vector3(1.3, 0.82, 1.3)
		"crop": cap_scale = Vector3(1.03, 0.48, 1.03)
		"half_shave": cap_scale = Vector3(1.04, 0.48, 1.04)
		"mohawk": cap_scale = Vector3(0.72, 0.45, 0.92)
	_custom_mesh(hair_root, "CustomCap", cap_mesh, Vector3(0, 0.045, 0.015), hair_mat, cap_scale)

	if style in ["long", "wavy", "braids", "curly"]:
		var back_mesh := BoxMesh.new()
		back_mesh.size = Vector3(0.24, 0.42, 0.1)
		_custom_mesh(hair_root, "CustomBack", back_mesh, Vector3(0, -0.14, 0.12), hair_mat)
		for side in [-1.0, 1.0]:
			var side_mesh := BoxMesh.new()
			side_mesh.size = Vector3(0.07, 0.3, 0.1)
			_custom_mesh(hair_root, "CustomSide", side_mesh, Vector3(side * 0.145, -0.05, 0.01), hair_mat)

	if style in ["wavy", "curly"]:
		var count := 4 if style == "wavy" else 6
		for i in count:
			var angle := TAU * float(i) / float(count)
			var mote_mesh := SphereMesh.new()
			mote_mesh.radius = 0.052 if style == "curly" else 0.045
			mote_mesh.height = mote_mesh.radius * 2.0
			_custom_mesh(hair_root, "CustomWave", mote_mesh, Vector3(cos(angle) * 0.13, 0.04, sin(angle) * 0.13 + 0.02), hair_mat)
	elif style == "braids":
		for side in [-1.0, 1.0]:
			for i in 3:
				var braid_mesh := SphereMesh.new()
				braid_mesh.radius = 0.035
				braid_mesh.height = 0.07
				_custom_mesh(hair_root, "CustomBraid", braid_mesh, Vector3(side * 0.145, -0.06 - float(i) * 0.065, 0.015), hair_mat)
	elif style == "crop":
		for side in [-1.0, 1.0]:
			var side_mesh := BoxMesh.new()
			side_mesh.size = Vector3(0.055, 0.12, 0.12)
			_custom_mesh(hair_root, "CustomSide", side_mesh, Vector3(side * 0.145, 0, -0.01), hair_mat)
	elif style == "half_shave":
		var half_mesh := BoxMesh.new()
		half_mesh.size = Vector3(0.07, 0.17, 0.2)
		_custom_mesh(hair_root, "CustomHalfShave", half_mesh, Vector3(-0.1, 0.03, 0), hair_mat)
	elif style == "bun":
		var bun_mesh := SphereMesh.new()
		bun_mesh.radius = 0.07
		bun_mesh.height = 0.14
		_custom_mesh(hair_root, "CustomBun", bun_mesh, Vector3(0, 0.05, 0.145), hair_mat)
	elif style == "topknot":
		var knot_mesh := SphereMesh.new()
		knot_mesh.radius = 0.065
		knot_mesh.height = 0.13
		_custom_mesh(hair_root, "CustomKnot", knot_mesh, Vector3(0, 0.18, 0.025), hair_mat)
	elif style == "mohawk":
		var ridge_mesh := BoxMesh.new()
		ridge_mesh.size = Vector3(0.05, 0.13, 0.26)
		_custom_mesh(hair_root, "CustomMohawk", ridge_mesh, Vector3(0, 0.16, 0), hair_mat)
	elif style == "short":
		var fringe_mesh := BoxMesh.new()
		fringe_mesh.size = Vector3(0.18, 0.045, 0.05)
		_custom_mesh(hair_root, "CustomFringe", fringe_mesh, Vector3(0, 0.08, -0.1), hair_mat)


func _custom_mesh(parent: Node3D, node_name: String, mesh: Mesh, at: Vector3, material: StandardMaterial3D, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = at
	instance.scale = scale
	instance.material_override = material
	parent.add_child(instance)
	return instance


func _clear_generated(parent: Node3D) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


## Controller look. Mouse motion arrives as events; a stick arrives as an axis,
## so it needs a per-frame curve instead of the mouse handler.
func _process(delta: float) -> void:
	if Game.state != Game.State.PLAYING or _ui_blocked:
		return
	if Input.get_connected_joypads().is_empty():
		return

	var look := Vector2(
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	)
	var deadzone := clampf(
		float(Settings.get_setting(&"input/deadzone", 0.15)), 0.0, 0.6
	)
	var magnitude := look.length()
	if magnitude < maxf(deadzone, 0.01):
		return
	look = look.normalized() * clampf(
		(magnitude - deadzone) / maxf(1.0 - deadzone, 0.01), 0.0, 1.0
	)

	var curved := Vector2(
		signf(look.x) * pow(absf(look.x), gamepad_look_curve),
		signf(look.y) * pow(absf(look.y), gamepad_look_curve)
	)
	rotate_y(-curved.x * gamepad_look_speed * delta)
	_pitch = clampf(
		_pitch - curved.y * gamepad_look_speed * delta,
		deg_to_rad(min_pitch_degrees),
		deg_to_rad(max_pitch_degrees)
	)
	_head.rotation.x = _pitch


## Whether this click should only restore released mouse capture. Callers have
## already checked that gameplay, not a UI panel, owns input.
func _should_restore_mouse_capture(event: InputEvent) -> bool:
	if not event is InputEventMouseButton:
		return false
	var mouse_button := event as InputEventMouseButton
	return (
		mouse_button.pressed
		and mouse_button.button_index == MOUSE_BUTTON_LEFT
		and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	)


func _unhandled_input(event: InputEvent) -> void:
	if Game.state != Game.State.PLAYING or _ui_blocked:
		return

	# Capture is released by panels and by the browser on a tab change. The next
	# click or key press inside gameplay requests it again, so the OS cursor is
	# hidden and pinned to the crosshair instead of wandering off the window.
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		var wants_capture := (
			(event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
			or (event is InputEventKey and (event as InputEventKey).pressed)
			or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
		)
		if wants_capture:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			# The left press may have been meant only to restore capture; do not
			# also swing. Right-click must still reach aiming/blocking.
			if (
				event is InputEventMouseButton
				and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
			):
				get_viewport().set_input_as_handled()
				return

	# A click inside gameplay restores capture after a menu, title bar, or other
	# shell action released it. A click that only restores capture does not also
	# swing, fire, or interact.
	if event is InputEventMouseButton:
		if _should_restore_mouse_capture(event):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			if get_viewport() != null:
				get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		rotate_y(-motion.relative.x * mouse_sensitivity)

		_pitch = clampf(
			_pitch - motion.relative.y * mouse_sensitivity,
			deg_to_rad(min_pitch_degrees),
			deg_to_rad(max_pitch_degrees)
		)
		_head.rotation.x = _pitch
		return

	if event.is_action_pressed("toggle_camera"):
		toggle_camera()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("flashlight"):
		toggle_flashlight()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("dodge"):
		if try_dodge():
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("use_tool"):
		if use_tool():
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("interact"):
		if _sitting:
			stand_up()
			get_viewport().set_input_as_handled()
			return
		if _interaction_component.interact():
			get_viewport().set_input_as_handled()
		return

	# The second verb. Only consumed when the thing being looked at actually
	# offers one, so right-click still reaches a boss fight that wants it.
	if event.is_action_pressed("block"):
		if _interaction_component.secondary_interact():
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if Game.state != Game.State.PLAYING:
		return

	_attack_lock = maxf(_attack_lock - delta, 0.0)

	# While seated the player cannot walk or jump; only look and E to stand.
	# The head settles to chair height so the view reads as sitting down.
	if _sitting:
		velocity = Vector3.ZERO
		_blend_head(_head_stand_height - sit_head_drop, delta)
		return

	if _ui_blocked:
		return

	if not is_on_floor():
		# Slow Fall only softens the descent, never the jump itself.
		var fall_gravity := gravity
		if velocity.y < 0.0 and Progression.has_skill(Progression.SKILL_SLOW_FALL):
			fall_gravity *= 0.55
		velocity.y -= fall_gravity * delta

	var input_vector := Input.get_vector(
		"move_left", "move_right", "move_forward", "move_back"
	)
	var direction := (global_basis * Vector3(
		input_vector.x, 0.0, input_vector.y
	)).normalized()

	var crouching := Input.is_action_pressed("crouch") and is_on_floor()
	_update_run_state(crouching)
	_update_crouch(crouching, delta)

	var target_speed := walk_speed + _equipment.get_move_speed_bonus()
	if crouching:
		target_speed = crouch_speed + _equipment.get_move_speed_bonus()
	elif _run_engaged and input_vector.length_squared() > 0.0:
		target_speed = sprint_speed + _equipment.get_move_speed_bonus()
	if _mounted:
		target_speed *= MOUNT_SPEED_MULTIPLIER
	target_speed = maxf(target_speed, 1.0)

	var target_velocity := (
		direction * target_speed * _environment_speed_scale * _aim_speed_scale
		+ _environment_current
	)
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var acceleration_rate := acceleration if is_on_floor() else acceleration * air_control
	horizontal = horizontal.move_toward(target_velocity, acceleration_rate * delta)

	velocity.x = horizontal.x
	velocity.z = horizontal.z

	# Holding jump keeps hopping: the next jump starts the frame the player
	# lands. Each hop costs stamina, so the hopping stops when it runs out.
	if is_on_floor():
		_air_jumps_left = 1
	elif (
		Progression.has_skill(Progression.SKILL_DOUBLE_JUMP)
		and _air_jumps_left > 0
		and Input.is_action_just_pressed("jump")
	):
		# Second Wind: one extra jump per airtime. `just_pressed` means holding
		# jump cannot burn it by accident the frame after leaving the ground.
		if _stats.spend_stamina(jump_stamina_cost):
			velocity.y = jump_velocity
			_air_jumps_left -= 1
			MovementStats.record_jump()
			_bank_jump_practice()

	if Input.is_action_pressed("jump") and is_on_floor() and not crouching:
		if _stats.spend_stamina(jump_stamina_cost):
			velocity.y = jump_velocity
			MovementStats.record_jump()
			_bank_jump_practice()

	var before_move := global_position
	move_and_slide()
	_bank_travel_practice(before_move, crouching, delta)
	_track_air(delta)

	# Thread Sense and Memory Awareness are passive; the scan is throttled to
	# twice a second and also earns the practice for the two skills.
	_sense_timer -= delta
	if _sense_timer <= 0.0:
		_sense_timer = 0.5
		MemoryReveal.sense(global_position)

	_update_animation()


## Feeds `MovementStats` on takeoff and landing. Walking off a ledge counts as a
## drop, so the record is honest about falls as well as jumps.
func _track_air(delta: float) -> void:
	var on_floor := is_on_floor()
	if not _airborne:
		if on_floor:
			_ground_y = global_position.y
			return
		_airborne = true
		_peak_y = global_position.y
		_air_time = 0.0
		return

	_air_time += delta
	_peak_y = maxf(_peak_y, global_position.y)
	if on_floor:
		MovementStats.record_landing(_ground_y, _peak_y, global_position.y, _air_time)
		if _air_time >= 0.8 and _peak_y - global_position.y > 1.0:
			Progression.record_practice(Progression.PRACTICE_FALL)
		_airborne = false
		_ground_y = global_position.y


## Jumping is the practice for Double Jump; the stamina spent is the practice
## for Improved Stamina. Both are earned before the skill is bought.
func _bank_jump_practice() -> void:
	Progression.record_practice(Progression.PRACTICE_JUMP)
	Progression.record_practice(Progression.PRACTICE_STAMINA)


## Walking on foot and moving quietly are the evidence for Long Stride, Quiet
## Steps and Quiet Presence. Whole metres and whole seconds are banked so the
## practice dictionary changes a few times a second at most.
func _bank_travel_practice(from: Vector3, crouching: bool, delta: float) -> void:
	var moved := Vector2(
		global_position.x - from.x, global_position.z - from.z
	).length()
	_practice_distance += moved
	while _practice_distance >= 1.0:
		_practice_distance -= 1.0
		Progression.record_practice(Progression.PRACTICE_TRAVEL)

	if crouching and moved > 0.001:
		_practice_stealth_time += delta
		while _practice_stealth_time >= 1.0:
			_practice_stealth_time -= 1.0
			Progression.record_practice(Progression.PRACTICE_STEALTH)
			Progression.record_practice(Progression.PRACTICE_UNDETECTED)
	elif _run_engaged and moved > 0.001:
		_practice_stealth_time += delta
		while _practice_stealth_time >= 1.0:
			_practice_stealth_time -= 1.0
			Progression.record_practice(Progression.PRACTICE_STEALTH)


## How loud Rowan currently is. Creatures read this to shorten their detection
## range. There is no sound propagation system, so this one number is the whole
## stealth model: walking, running and landing change it, and armour does not.
func get_noise_level() -> float:
	if HidingState.is_hidden():
		return 0.15
	var noise := 1.0
	if Progression.has_skill(Progression.SKILL_QUIET_STEPS):
		noise -= 0.2 * float(
			Progression.get_skill_level(Progression.SKILL_QUIET_STEPS)
		)
	if _run_engaged and Progression.has_skill(Progression.SKILL_REDUCED_FOOTSTEPS):
		noise -= 0.3
	if not is_on_floor() and Progression.has_skill(Progression.SKILL_QUIET_LANDING):
		noise -= 0.3
	return clampf(noise, 0.15, 1.0)


## How easily a scent-tracker can follow Rowan. Water washes the trail, running
## leaves more of it, and Hidden Scent thins what is left. Creatures read this
## beside `get_noise_level()` when they decide whether to give chase.
func get_scent_level() -> float:
	if HidingState.is_hidden():
		return 0.15
	var scent := 1.0
	if _run_engaged:
		scent += 0.15
	if get_environment_speed() < 1.0:
		scent -= 0.35
	if Progression.has_skill(Progression.SKILL_HIDDEN_SCENT):
		scent -= 0.35
	return clampf(scent, 0.15, 1.0)


## Double-tapping forward still banks dodge practice for players who have not
## bought Quick Step; the real dash is on the `dodge` action.
## The `dodge` action works as practice even before Quick Step is owned. Once
## the skill is bought it becomes a real short dash paid for with stamina.
func try_dodge() -> bool:
	if not Progression.has_skill(Progression.SKILL_QUICK_STEP):
		Progression.record_practice(Progression.PRACTICE_DODGE)
		return false
	if _sitting or not is_on_floor():
		return false
	if not _stats.spend_stamina(DODGE_STAMINA_COST):
		Events.notification_requested.emit("Too tired to dodge")
		return false
	var direction := Input.get_vector(
		"move_left", "move_right", "move_forward", "move_back"
	)
	var local := Vector3(direction.x, 0.0, direction.y)
	var world := Vector3.ZERO
	if local.length_squared() < 0.01:
		world = -global_basis.z
	else:
		world = (global_basis * local.normalized()).normalized()
	velocity = (world * DODGE_SPEED) + Vector3(0.0, velocity.y, 0.0)
	Progression.record_practice(Progression.PRACTICE_DODGE)
	return true


func _bank_dodge_practice() -> void:
	# Double-tapping forward stays a practice source for players who have not
	# bought Quick Step yet. The real dash lives on the dodge action above.
	Progression.record_practice(Progression.PRACTICE_DODGE)


## Double-tapping forward starts running and it lasts while forward is held.
## The separate `sprint` action still works for tests and controllers.
func _update_run_state(crouching: bool) -> void:
	if crouching or not Input.is_action_pressed("move_forward"):
		_run_engaged = false
		return

	if Input.is_action_pressed("sprint"):
		_run_engaged = true

	if Input.is_action_just_pressed("move_forward"):
		var now := Time.get_ticks_msec()
		if now - _last_forward_press_msec <= int(run_double_tap_window * 1000.0):
			_run_engaged = true
			_bank_dodge_practice()
		_last_forward_press_msec = now


## Blends the head between standing and crouched height. Collision is left
## alone so crouching can never wedge the player inside geometry.
func _update_crouch(crouching: bool, delta: float) -> void:
	_crouching = crouching
	var target_height := _head_stand_height
	if crouching:
		target_height -= crouch_head_drop
	_blend_head(target_height, delta)


## Moves the head toward `target_height` at a fixed rate. Used by both the
## crouch and the seated pose so there is only one blending rule.
func _blend_head(target_height: float, delta: float) -> void:
	_head.position.y = move_toward(
		_head.position.y, target_height, crouch_blend_speed * delta
	)


func is_crouching() -> bool:
	return _crouching


func is_running() -> bool:
	return _run_engaged


## Chooses the locomotion clip from the current speed and airborne state.
## The clips themselves live in player.tscn; this only selects and blends them.
func _update_animation() -> void:
	if _animation_player == null or _attack_lock > 0.0:
		return

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var next: StringName = &"idle"

	if not is_on_floor():
		next = &"jump"
	elif horizontal_speed > walk_speed * 1.1:
		next = &"run"
	elif horizontal_speed > WALK_ANIMATION_THRESHOLD:
		next = &"walk"

	if next != _current_animation:
		_current_animation = next
		_animation_player.play(next, ANIMATION_BLEND_TIME)

	# Scale the cycle to the real speed so the feet do not slide.
	match next:
		&"walk":
			_animation_player.speed_scale = clampf(horizontal_speed / walk_speed, 0.6, 1.4)
		&"run":
			_animation_player.speed_scale = clampf(horizontal_speed / sprint_speed, 0.7, 1.3)
		_:
			_animation_player.speed_scale = 1.0


func toggle_camera() -> void:
	if camera_mode == CameraMode.FIRST_PERSON:
		_set_camera_mode(CameraMode.THIRD_PERSON)
	else:
		_set_camera_mode(CameraMode.FIRST_PERSON)


func get_camera_mode_name() -> StringName:
	return &"first" if camera_mode == CameraMode.FIRST_PERSON else &"third"


func is_first_person() -> bool:
	return camera_mode == CameraMode.FIRST_PERSON


func _set_camera_mode(mode: CameraMode, announce: bool = true) -> void:
	camera_mode = mode
	var first_person := camera_mode == CameraMode.FIRST_PERSON

	_first_person_camera.current = first_person
	_third_person_camera.current = not first_person
	_visual.visible = not first_person and not _mounted
	if not first_person and not _mounted and is_instance_valid(_visual):
		# The 3D body is what the player sees from behind; the portrait sprite
		# stays hidden so a flat PNG never replaces the model again.
		var portrait := _visual.get_node_or_null("Portrait") as Sprite3D
		if portrait != null:
			portrait.visible = false
		var model := _visual.get_node_or_null("Model")
		if model != null:
			model.visible = true

	if announce:
		Events.camera_mode_changed.emit(first_person)


# --- progression bonuses ----------------------------------------------------
#
# Skills and shop upgrades are owned by `Progression`; this controller only
# turns their ranks into numbers the scene uses. Called on ready, after a save
# loads, and whenever a panel buys a rank.


## Recomputes every stat bonus from the current progression ranks.
func apply_progression() -> void:
	var stride := (
		0.08 * Progression.get_skill_level(Progression.SKILL_LONG_STRIDE)
		+ 0.05 * Progression.get_upgrade_level(Progression.UPGRADE_BOOTS)
	)
	walk_speed = _base_walk_speed * (1.0 + stride)
	sprint_speed = _base_sprint_speed * (1.0 + stride)

	var new_max_health := _base_max_health + (
		15.0 * Progression.get_skill_level(Progression.SKILL_IRON_SKIN)
		+ 15.0 * Progression.get_skill_level(Progression.SKILL_MAX_HEALTH_I)
		+ 15.0 * Progression.get_skill_level(Progression.SKILL_MAX_HEALTH_II)
		+ 10.0 * Progression.get_upgrade_level(Progression.UPGRADE_CHARM)
	)
	_apply_max_health(new_max_health)

	var new_max_stamina := _base_max_stamina + (
		12.0 * Progression.get_skill_level(Progression.SKILL_DEEP_LUNGS)
	)
	# A married Rowan has someone at home; the shared load steadies him.
	if MarriageLog.is_married():
		new_max_stamina += 10.0
	_apply_max_stamina(new_max_stamina)

	_inventory.capacity = _base_inventory_capacity + (
		6 * Progression.get_upgrade_level(Progression.UPGRADE_BACKPACK)
		+ GunUpgrades.extra_ammo_spaces()
	)


## Grows the health pool while keeping the current health at the same fraction,
## so a mid-run upgrade does not look like a sudden wound or a free heal.
func _apply_max_health(new_max: float) -> void:
	if is_equal_approx(_health.max_health, new_max):
		return
	var fraction := _health.get_fraction()
	_health.max_health = new_max
	_health.set_health(fraction * new_max)


func _apply_max_stamina(new_max: float) -> void:
	if is_equal_approx(_stats.max_stamina, new_max):
		return
	var fraction := _stats.get_fraction()
	_stats.max_stamina = new_max
	_stats.set_stamina(fraction * new_max)


## Extra melee damage from Keen Edge and the Whetstone shop upgrade.
func get_bonus_damage() -> float:
	return (
		2.0 * Progression.get_skill_level(Progression.SKILL_KEEN_EDGE)
		+ 1.0 * Progression.get_upgrade_level(Progression.UPGRADE_WHETSTONE)
	)


# --- flashlight -------------------------------------------------------------


func toggle_flashlight() -> void:
	_flashlight.visible = not _flashlight.visible
	Events.notification_requested.emit(
		"Flashlight on" if _flashlight.visible else "Flashlight off"
	)


func is_flashlight_on() -> bool:
	return _flashlight.visible


# --- components and player-facing API --------------------------------------
#
# UI and interactables talk to the player through these, never by reaching into
# its child nodes. See AGENTS.md section 6.


func get_health_component() -> HealthComponent:
	return _health


func get_stats_component() -> StatsComponent:
	return _stats


func get_inventory_component() -> InventoryComponent:
	return _inventory


## Called by `PlayerRanged` while a bow is drawn. A scale of 1.0 restores normal
## movement; silk and water still multiply on top of it.
func set_aiming(on: bool, scale: float = 0.55) -> void:
	_aiming = on
	_aim_speed_scale = clampf(scale, 0.1, 1.0) if on else 1.0


func get_equipment_component() -> EquipmentComponent:
	return _equipment


## The spell caster is a sibling component, not owned by the controller. Stones
## ask the player for it through this method instead of a scene path.
func get_spell_caster() -> SpellCaster:
	return get_node_or_null("%SpellCaster") as SpellCaster


## Called by interactables that hand the player loot (chests, pickups).
## The optional instance meta lets a dropped sword keep its smith level and
## charm when it is picked up again. Existing two-argument callers are unchanged.
func add_item(
	data: ItemData, amount: int = 1, uid: int = 0,
	level: int = 0, enchant: StringName = &""
) -> int:
	return _inventory.add_item(data, amount, uid, level, enchant)


## Thatch's smoker is used from the inventory: the nearest flying bee within
## 9 m is calmed for a few seconds. No charge is spent unless it worked.
func _use_smoker() -> bool:
	var best: Node3D = null
	var best_distance := 9.0
	for node in get_tree().get_nodes_in_group(&"enemy"):
		var bee := node as FlyingBeeBoss
		if bee == null or not bee.has_method("calm_by_smoke"):
			continue
		var distance := global_position.distance_to(bee.global_position)
		if distance < best_distance:
			best = bee
			best_distance = distance
	if best == null or not bool(best.call("calm_by_smoke")):
		Events.notification_requested.emit("No nearby swarm to calm")
		return false
	_inventory.remove_item(&"item.bee_smoker", 1)
	return true


## Number-key quick use. Slots 1-3 equip the first matching item from the bag
## (weapon, tool, armour); slot 4 uses the first consumable. Nothing is spent
## when there is no matching item, and input is ignored while a panel owns the
## screen. See the ToolBelt for the matching on-screen labels.
func use_quick_slot(index: int) -> bool:
	if index < 0 or index > 3:
		return false
	if Game.state != Game.State.PLAYING or _ui_blocked:
		return false

	var wanted: ItemData = null
	if index == 3:
		for stack in _inventory.get_slots():
			var data := stack["data"] as ItemData
			if data != null and data.is_consumable():
				wanted = data
				break
		if wanted == null:
			Events.notification_requested.emit("Nothing to use in quick slot 4")
			return false
		return use_item(wanted.id)

	var slot := ItemData.EquipSlot.MAIN_HAND
	match index:
		1:
			slot = ItemData.EquipSlot.TOOL
		2:
			slot = ItemData.EquipSlot.BODY
	for stack in _inventory.get_slots():
		var data := stack["data"] as ItemData
		if data != null and data.equip_slot == slot:
			wanted = data
			break
	if wanted == null:
		Events.notification_requested.emit("Nothing to equip in quick slot %d" % (index + 1))
		return false
	if not try_equip(wanted.id):
		return false
	Events.notification_requested.emit("Equipped %s" % wanted.display_name)
	return true


## Equips an item from the inventory. Returns false when it cannot be equipped.
func try_equip(id: StringName) -> bool:
	return _equipment.equip(id)


## Takes a worn item back into the bag. Returns false when the bag is full or the
## item is not worn, so the UI never reports a silent success.
func try_unequip(id: StringName) -> bool:
	var slot := _equipment.find_slot(id)
	if slot < 0:
		return false
	return _equipment.unequip(slot)


func is_equipped(id: StringName) -> bool:
	return _equipment.find_slot(id) >= 0


## Consumes a consumable. Returns false when nothing was restored.
func use_item(id: StringName) -> bool:
	var data := ItemDatabase.get_item(id)
	if data == null or not data.is_consumable() or not _inventory.has_item(id):
		return false

	if id == &"item.bee_smoker":
		return _use_smoker()

	if not data.enchant_id.is_empty():
		var slot := Enchantments.slot_for(data.enchant_id)
		if _equipment.get_equipped(slot) == null:
			Events.notification_requested.emit(
				"Equip the piece you want to enchant first."
			)
			return false
		_equipment.set_equipped_enchant(slot, data.enchant_id)
		_inventory.remove_item(id, 1)
		Events.notification_requested.emit(
			"%s enchanted: %s" % [
				data.display_name, Enchantments.get_line(data.enchant_id)
			]
		)
		return true

	var restored := 0.0
	if data.restore_health > 0.0:
		var heal_amount := data.restore_health
		if Progression.has_skill(Progression.SKILL_STRONGER_HEALING):
			heal_amount *= 1.0 + 0.25 * float(
				Progression.get_skill_level(Progression.SKILL_STRONGER_HEALING)
			)
		restored += _health.heal(heal_amount)
		Progression.record_practice(Progression.PRACTICE_POTION)
	if data.restore_stamina > 0.0:
		restored += _stats.restore_stamina(data.restore_stamina)
	if data.restore_mana > 0.0:
		restored += _stats.restore_mana(data.restore_mana)
	if data.restore_silk > 0.0:
		restored += _stats.repair_silk(data.restore_silk)
	if data.grant_anchoring > 0 and _stats.grant_anchoring(data.grant_anchoring) > 0:
		restored += 1.0
	if restored <= 0.0:
		return false

	_inventory.remove_item(id, 1)
	Events.notification_requested.emit("Used %s" % data.display_name)
	return true


## Drops one item from an inventory row into the world in front of Rowan.
## The exact instance (smith level and charm) travels with it, so dropping a
## tempered sword and picking it back up does not lose the work.
func drop_item_at(index: int) -> bool:
	var taken := _inventory.take_one_at(index)
	if taken.is_empty():
		return false
	var id := StringName(taken.get("id", &""))
	var data := ItemDatabase.get_item(id)
	var meta: Dictionary = taken.get("meta", {})
	if data == null:
		push_warning("Drop: unknown item %s" % String(id))
		return false
	var pickup := WORLD_PICKUP_SCENE.instantiate() as StaticBody3D
	if pickup == null:
		_inventory.add_item(data, 1, int(meta.get("uid", 0)), int(meta.get("level", 0)),
			StringName(meta.get("enchant", &"")))
		return false

	pickup.set("item_id", id)
	pickup.set("amount", 1)
	if data.icon != null:
		pickup.set("sprite_texture", data.icon)
	pickup.set("item_uid", int(meta.get("uid", 0)))
	pickup.set("item_level", int(meta.get("level", 0)))
	pickup.set("item_enchant", StringName(meta.get("enchant", &"")))
	pickup.set("save_id", StringName("drop.%d" % WorldState.add_counter(&"item.drop", 1)))

	var forward := -global_basis.z
	pickup.global_position = global_position + forward * 1.5
	pickup.global_position.y = maxf(global_position.y - 0.2, 0.0)
	var scene := get_tree().current_scene
	if scene == null:
		scene = get_tree().root
	scene.add_child(pickup)
	Events.notification_requested.emit("Dropped %s" % data.display_name)
	return true


## The middle-mouse tool action. It refuses to spend fuel unless there is real
## ordinary silk in reach, so a missed click never wastes a charge.
func use_tool() -> bool:
	var equipped := _equipment.get_equipped(ItemData.EquipSlot.TOOL)
	var has_wand := (
		_inventory.has_item(ITEM_CINDER_WAND)
		or (equipped != null and equipped.id == ITEM_CINDER_WAND)
	)
	if not has_wand:
		Events.notification_requested.emit("You need a tool that makes fire")
		return false
	if not _inventory.has_item(ITEM_CINDER_FUEL):
		Events.notification_requested.emit("No charcoal fuel left")
		return false

	# Anything in the group promises a `try_burn` method and a `burned` flag:
	# a static silk curtain or the boss's outer web both satisfy it.
	var best: Node3D = null
	var best_distance := CinderUpgrades.burn_range(TOOL_RANGE)
	for node in get_tree().get_nodes_in_group(&"burnable_silk"):
		var silk := node as Node3D
		if silk == null or not silk.has_method("try_burn"):
			continue
		if silk.get("burned") == true:
			continue
		var distance := global_position.distance_to(silk.global_position)
		if distance < best_distance:
			best = silk
			best_distance = distance

	if best == null:
		Events.notification_requested.emit("Nothing here that fire would help with")
		return false
	if not bool(best.call("try_burn", self)):
		return false
	_inventory.remove_item(ITEM_CINDER_FUEL, 1)
	_scorch_nearby_spiders(best.global_position)
	return true


## An Ember Core makes the passing flame bite physical spiders. Ghost threads
## are not enemies and are never touched by this.
func _scorch_nearby_spiders(at: Vector3) -> void:
	var damage := CinderUpgrades.flame_damage()
	if damage <= 0.0:
		return
	for node in get_tree().get_nodes_in_group(&"enemy"):
		var spider := node as Node3D
		if spider == null or not spider.has_method("take_fire_damage"):
			continue
		if spider.global_position.distance_to(at) > 4.0:
			continue
		spider.call("take_fire_damage", damage)


## Called by environment volumes (see `RiverWade`). A scale of 1.0 is normal.
## Clamped so a bad value cannot freeze or rocket the player.
func set_environment_speed(scale: float) -> void:
	var value := clampf(scale, 0.2, 2.0)
	if value < 1.0:
		# Wading is the practice for Root Grip, whether or not it is owned yet.
		Progression.record_practice(Progression.PRACTICE_WADE)
		if Progression.has_skill(Progression.SKILL_ROOT_GRIP):
			value = minf(1.0, value + 0.25)
	_environment_speed_scale = value


func get_environment_speed() -> float:
	return _environment_speed_scale


## Called by `RiverWade` alongside the speed change. Limited so a bad value
## cannot sweep the player away; a zero vector clears the drift on exit.
func set_environment_current(push: Vector3) -> void:
	_environment_current = push.limit_length(0.8)


func get_environment_current() -> Vector3:
	return _environment_current


## UI calls this while a panel owns the mouse. Movement and look are suspended.
func set_ui_blocked(blocked: bool) -> void:
	_ui_blocked = blocked
	if not blocked:
		# Closing a panel must hand the hidden, centred mouse back to gameplay.
		if Game.state == Game.State.PLAYING and not UiPause.is_active():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	velocity = Vector3.ZERO
	_current_animation = &""
	if _animation_player != null:
		_animation_player.play(&"idle", 0.1)


func is_ui_blocked() -> bool:
	return _ui_blocked


## Moves the player to `position` without a scene change. Used by map fast
## travel, where the destination is in the scene the player is already in.
## Velocity is cleared so the body does not keep its old momentum, and the
## airborne jump is refreshed so the player lands normally at the far end.
func teleport_to(position: Vector3) -> void:
	global_position = position
	velocity = Vector3.ZERO
	_air_jumps_left = 1
	_current_animation = &""
	if _animation_player != null:
		_animation_player.play(&"idle", 0.1)


## E on a chair asks the player to sit here. The chair passes its own position
## and facing, so a chair never has to know how the camera or movement works.
func sit_at(seat_position: Vector3, seat_yaw: float) -> void:
	if _sitting:
		return

	_sitting = true
	_run_engaged = false
	_crouching = false
	velocity = Vector3.ZERO
	# Slide onto the seat horizontally but keep the current floor height, so a
	# chair can never push the player through the floor.
	global_position = Vector3(seat_position.x, global_position.y, seat_position.z)
	rotation.y = seat_yaw
	_interaction_component.call("set_paused", true)

	_current_animation = &""
	if _animation_player != null:
		_animation_player.play(&"idle", 0.1)


## Stands the player back up. Called by E while seated and on load.
func stand_up() -> void:
	if not _sitting:
		return

	_sitting = false
	_interaction_component.call("set_paused", false)


func is_sitting() -> bool:
	return _sitting


## Mounting hides the walking body so a rider is not a person standing inside a
## horse. The speed change is applied in `_physics_process`.
func set_mounted(value: bool) -> void:
	_mounted = value
	velocity = Vector3.ZERO
	if is_instance_valid(_visual):
		_visual.visible = not is_first_person() and not _mounted


func is_mounted() -> bool:
	return _mounted


## Pause-menu look speed. 1.0 is the scene sensitivity.
func apply_mouse_sensitivity(scale: float) -> void:
	mouse_sensitivity = _base_mouse_sensitivity * clampf(scale, 0.2, 3.0)


## E on a hiding cabinet asks the player to step inside. The cabinet passes its
## own inside position and facing; the player remembers where to come back to.
## Movement and look are suspended, but the world keeps running: enemies should
## still walk past while Rowan is hidden, which is the whole point.
func enter_hiding(spot: Node) -> void:
	if HidingState.is_hidden() or spot == null:
		return
	_hide_return_position = global_position
	_hide_return_yaw = rotation.y
	_hide_spot = spot
	_sitting = false
	_run_engaged = false
	_crouching = false
	HidingState.set_hidden(true)
	set_ui_blocked(true)
	_interaction_component.call("set_paused", true)
	velocity = Vector3.ZERO
	var inside: Variant = spot.get("hide_position")
	if inside is Vector3:
		teleport_to(inside)
	var yaw: Variant = spot.get("hide_yaw")
	if yaw is float:
		rotation.y = float(yaw)
	if is_instance_valid(_visual):
		_visual.visible = false


## Called by the cabinet's E/right-click handler and on load. Never leaves the
## player stuck inside: the saved position is restored with the original facing.
func leave_hiding() -> void:
	if not HidingState.is_hidden():
		return
	HidingState.set_hidden(false)
	_hide_spot = null
	teleport_to(_hide_return_position)
	rotation.y = _hide_return_yaw
	if is_instance_valid(_visual):
		_visual.visible = not is_first_person()
	_interaction_component.call("set_paused", false)
	set_ui_blocked(false)


func is_hidden() -> bool:
	return HidingState.is_hidden()


func get_hiding_spot() -> Node:
	return _hide_spot


## Plays the swing clip and holds the locomotion machine off until it finishes.
func play_attack_animation() -> void:
	if _attack_lock > 0.0 or _animation_player == null:
		return

	var clip := _animation_player.get_animation(&"attack")
	if clip == null:
		return

	var lock := clip.length
	if Progression.has_skill(Progression.SKILL_FASTER_ATTACKS):
		lock *= 1.0 - 0.12 * float(
			Progression.get_skill_level(Progression.SKILL_FASTER_ATTACKS)
		)
	_attack_lock = lock
	_current_animation = &"attack"
	_animation_player.play(&"attack", 0.08)


## Fires the short recoil clip when a gun is shot. It uses the same lock as a
## melee swing so locomotion does not cut across the pose mid-shot.
func play_shoot_animation() -> void:
	if _animation_player == null:
		return
	var clip := _animation_player.get_animation(&"shoot")
	if clip == null:
		return
	_attack_lock = maxf(_attack_lock, clip.length)
	_current_animation = &"shoot"
	_animation_player.play(&"shoot", 0.05)


func is_attack_locked() -> bool:
	return _attack_lock > 0.0


# --- persistence -----------------------------------------------------------
#
# The player root is the aggregate saveable: it owns position and look, and it
# asks each component for its own slice of state. Components never write save
# files themselves. See AGENTS.md section 8.


func get_save_id() -> StringName:
	return SAVE_ID


func save_data() -> Dictionary:
	return {
		"position": [global_position.x, global_position.y, global_position.z],
		"yaw": rotation.y,
		"pitch": _pitch,
		"third_person": camera_mode == CameraMode.THIRD_PERSON,
		"health": _health.get_health(),
		"stamina": _stats.get_stamina(),
		"mana": _stats.get_mana(),
		"silk": _stats.get_silk(),
		"anchoring": _stats.get_anchoring(),
		"inventory": _inventory.save_data(),
		"equipment": _equipment.save_data(),
	}


func load_data(data: Dictionary) -> void:
	stand_up()
	leave_hiding()
	_head.position.y = _head_stand_height

	var position: Array = data.get("position", [])
	if position.size() == 3:
		global_position = Vector3(
			float(position[0]), float(position[1]), float(position[2])
		)
		velocity = Vector3.ZERO

	rotation.y = float(data.get("yaw", rotation.y))
	_pitch = clampf(
		float(data.get("pitch", _pitch)),
		deg_to_rad(min_pitch_degrees),
		deg_to_rad(max_pitch_degrees)
	)
	_head.rotation.x = _pitch

	var third_person := bool(data.get("third_person", false))
	_set_camera_mode(
		CameraMode.THIRD_PERSON if third_person else CameraMode.FIRST_PERSON
	)

	# Progression is restored before saveables, so the new maximums exist before
	# the saved current values are clamped into them.
	apply_progression()
	apply_character_profile()

	_health.set_health(maxf(float(data.get("health", _health.get_max_health())), MIN_LOADED_HEALTH))
	_stats.set_stamina(float(data.get("stamina", _stats.get_max_stamina())))
	_stats.set_mana(float(data.get("mana", _stats.get_max_mana())))
	_stats.set_silk(float(data.get("silk", _stats.get_max_silk())))
	_stats.set_anchoring(int(data.get("anchoring", 0)))
	_inventory.load_data(data.get("inventory", {}))
	_equipment.load_data(data.get("equipment", {}))
	# The inventory slice also stores capacity, so recompute the upgrade bonus
	# after it loads to keep shop slots from being overwritten by the file.
	apply_progression()
