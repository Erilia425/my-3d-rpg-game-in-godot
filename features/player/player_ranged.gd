extends Node
## Ranged combat: hold right-click to aim, scroll to change zoom, release to fire.
##
## While aiming, a small code-built weapon pose is shown in the hands: a bow with
## a nocked arrow, a crossbow with a bolt, or a spore staff. The active camera
## narrows toward one of three zoom steps, changed with the mouse wheel. Release
## fires along the crosshair. A second verb on the thing being looked at always
## wins, so a bow never steals an NPC refusal or a boss prompt.
##
## Sounds are synthesised into `assets/audio/sfx/` by `tools/make_bow_sfx.py`;
## the SFX bus is the existing one.

const PROJECTILE := preload("res://features/combat/projectile.gd")
const BOW_DRAW := preload("res://assets/audio/sfx/bow_draw.wav")
const BOW_RELEASE := preload("res://assets/audio/sfx/bow_release.wav")
const CROSSBOW_RELEASE := preload("res://assets/audio/sfx/crossbow_release.wav")
const SPORE_RELEASE := preload("res://assets/audio/sfx/spore_release.wav")
const GUNSHOT := preload("res://assets/audio/sfx/gunshot.wav")

@export var stamina_cost: float = 4.0
@export var aim_speed_scale: float = 0.55
## Zoom steps in degrees, from widest to tightest. The wheel moves between them.
@export var zoom_steps: Array[float] = [55.0, 40.0, 28.0]

var _cooldown := 0.0
var _aiming := false
var _aim_camera: Camera3D = null
var _base_fov := 75.0
var _zoom_index := 0
var _draw := 0.0
var _pose: Node3D = null
var _nock: Node3D = null
var _rig: Node3D = null
var _anim: AnimationPlayer = null
var _zoom_wait := 0.0
var _audio: AudioStreamPlayer
var _snd_draw: AudioStream = BOW_DRAW
var _snd_bow: AudioStream = BOW_RELEASE
var _snd_crossbow: AudioStream = CROSSBOW_RELEASE
var _snd_spore: AudioStream = SPORE_RELEASE
var _snd_gunshot: AudioStream = GUNSHOT

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _health: HealthComponent = get_parent().get_node("%HealthComponent")
@onready var _stats: StatsComponent = get_parent().get_node("%StatsComponent")
@onready var _inventory: InventoryComponent = get_parent().get_node("%InventoryComponent")
@onready var _equipment: EquipmentComponent = get_parent().get_node("%EquipmentComponent")
@onready var _interaction: Node = get_parent().get_node("%InteractionComponent")


func _ready() -> void:
	_audio = AudioStreamPlayer.new()
	_audio.name = "RangedAudio"
	_audio.bus = &"SFX"
	add_child(_audio)

	# Recorded clips in assets/audio/recorded/ win over the synthesised ones.
	_snd_draw = AudioLibrary.resolve("bow_draw", BOW_DRAW)
	_snd_bow = AudioLibrary.resolve("bow_release", BOW_RELEASE)
	_snd_crossbow = AudioLibrary.resolve("crossbow_release", CROSSBOW_RELEASE)
	_snd_spore = AudioLibrary.resolve("spore_release", SPORE_RELEASE)
	_snd_gunshot = AudioLibrary.resolve("gunshot", GUNSHOT)


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)

	if not _aiming:
		return
	if _health.is_dead() or _player.is_ui_blocked():
		_end_aim()
		return

	_draw = minf(_draw + delta * 5.0, 1.0)
	var zoom_steps_active := _active_zoom_steps()
	if is_instance_valid(_aim_camera):
		var target := zoom_steps_active[clampi(_zoom_index, 0, zoom_steps_active.size() - 1)]
		_aim_camera.fov = lerpf(_aim_camera.fov, target, clampf(10.0 * delta, 0.0, 1.0))

	# Controller zoom: shoulder buttons step the same presets as the wheel.
	_zoom_wait = maxf(_zoom_wait - delta, 0.0)
	if _zoom_wait <= 0.0 and not Input.get_connected_joypads().is_empty():
		if Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER):
			_zoom_index = maxi(_zoom_index - 1, 0)
			_zoom_wait = 0.25
		elif Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER):
			_zoom_index = mini(_zoom_index + 1, zoom_steps_active.size() - 1)
			_zoom_wait = 0.25


func _unhandled_input(event: InputEvent) -> void:
	if Game.state != Game.State.PLAYING or _health.is_dead():
		return
	if _player.is_ui_blocked():
		return

	if _aiming and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_index = maxi(_zoom_index - 1, 0)
			get_viewport().set_input_as_handled()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_index = mini(_zoom_index + 1, _active_zoom_steps().size() - 1)
			get_viewport().set_input_as_handled()
			return

	if _interaction != null and _interaction.has_secondary_action():
		return

	if event.is_action_pressed(&"block"):
		if _equipment.get_active_ranged() == null:
			return
		_begin_aim()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_released(&"block") and _aiming:
		_end_aim()
		if try_fire():
			get_viewport().set_input_as_handled()


func _begin_aim() -> void:
	_aiming = true
	_draw = 0.0
	_zoom_index = 0
	_aim_camera = get_viewport().get_camera_3d()
	if _aim_camera != null:
		_base_fov = _aim_camera.fov
	_play(_snd_draw, -11.0)
	var equipped := _equipment.get_active_ranged()
	if _is_gun(equipped):
		_build_pose(&"gun")
	else:
		_build_pose(equipped.projectile_kind)
	_player.set_aiming(true, aim_speed_scale)


func _end_aim() -> void:
	if not _aiming:
		return
	_aiming = false
	if is_instance_valid(_aim_camera):
		_aim_camera.fov = _base_fov
	_aim_camera = null
	if is_instance_valid(_pose):
		_pose.queue_free()
	_pose = null
	_nock = null
	_rig = null
	_player.set_aiming(false, 1.0)


func is_aiming() -> bool:
	return _aiming


func get_zoom_index() -> int:
	return _zoom_index


func _is_gun(weapon: ItemData) -> bool:
	return weapon != null and weapon.id == &"item.gun"


func _active_zoom_steps() -> Array[float]:
	var weapon := _equipment.get_active_ranged()
	if _is_gun(weapon):
		if GunUpgrades.has_upgrade(GunUpgrades.SCOPE):
			return [40.0, 24.0, 12.0]
		return [40.0]
	return zoom_steps


## Fires one shot when everything is ready. Returns false only when there is no
## ranged weapon equipped, so the press can fall through.
func try_fire() -> bool:
	var weapon := _equipment.get_active_ranged()
	if weapon == null:
		return false
	var weapon_is_gun := _is_gun(weapon)
	if _cooldown > 0.0:
		return false

	if not weapon.ammo_item.is_empty():
		if not _inventory.has_item(weapon.ammo_item, weapon.ammo_amount):
			Events.notification_requested.emit("No %s" % _ammo_name(weapon.ammo_item))
			return true

	if not _stats.spend_stamina(stamina_cost):
		Events.notification_requested.emit("Too tired to draw")
		return true

	if not weapon.ammo_item.is_empty():
		_inventory.remove_item(weapon.ammo_item, weapon.ammo_amount)
	_cooldown = maxf(weapon.ranged_cooldown, 0.1)

	match weapon.projectile_kind:
		&"bolt":
			if weapon_is_gun:
				_play(_snd_gunshot, -3.0)
				_player.play_shoot_animation()
			else:
				_play(_snd_crossbow, -6.0)
		&"spore":
			_play(_snd_spore, -8.0)
		_:
			_play(_snd_bow, -6.0)

	var camera := get_viewport().get_camera_3d()
	var forward := -_player.global_basis.z
	var origin := _player.global_position + Vector3(0.0, 1.5, 0.0)
	if camera != null:
		forward = -camera.global_basis.z
		origin = camera.global_position

	var assist := clampf(
		float(Settings.get_setting(&"input/aim_assist", 0.35)), 0.0, 1.0
	)
	if weapon_is_gun and GunUpgrades.has_upgrade(GunUpgrades.STABILIZATION):
		assist = maxf(assist, GunUpgrades.STABILIZATION_ASSIST)
	if assist > 0.0:
		forward = _assisted_forward(origin, forward, assist)

	var ranged_range := weapon.ranged_range
	if weapon_is_gun and GunUpgrades.has_upgrade(GunUpgrades.RANGE):
		ranged_range *= GunUpgrades.RANGE_MULTIPLIER

	var shot := PROJECTILE.new()
	shot.name = "Projectile"
	get_tree().current_scene.add_child(shot)
	shot.global_position = origin + forward * 0.8
	shot.launch(
		forward,
		weapon.ranged_damage + _player.get_bonus_damage()
		+ _equipment.get_ranged_damage_bonus(),
		weapon.projectile_speed,
		maxf(ranged_range / maxf(weapon.projectile_speed, 1.0), 0.35),
		weapon.projectile_kind,
		weapon.memory_shot
	)
	# Four-piece set procs ride on the shot rather than changing every weapon.
	if _equipment.has_set_proc(&"proc.marrow_memory"):
		shot.reveal_radius = 18.0
	if _equipment.has_set_proc(&"proc.myceliad_burst") and weapon.projectile_kind == &"spore":
		shot.splash_radius = 2.8
		shot.splash_damage = 5.0
	return true


func _play(stream: AudioStream, db: float) -> void:
	_audio.stream = stream
	_audio.volume_db = db
	_audio.play()


# --- the pose --------------------------------------------------------------


func _pose_base_z() -> float:
	return -0.58 if _player.is_first_person() else -0.4


func _build_pose(kind: StringName) -> void:
	var parent: Node3D = _aim_camera if _player.is_first_person() else _player
	if parent == null:
		return

	# A rigged/skinned asset wins when it exists; the node rig is the fallback.
	# Gun has its own original code-built revolver pose rather than a bow.
	var external := "res://assets/models/first_person_bow.glb"
	if kind != &"gun" and ResourceLoader.exists(external):
		var packed := load(external) as PackedScene
		if packed != null:
			_pose = packed.instantiate() as Node3D
			if _pose != null:
				parent.add_child(_pose)
				_pose.position = (
					Vector3(0.3, -0.28, _pose_base_z())
					if _player.is_first_person()
					else Vector3(0.38, 1.35, _pose_base_z())
				)
				var animation := _pose.find_child(
					"AnimationPlayer", true, false
				) as AnimationPlayer
				if animation != null and animation.has_animation(&"draw"):
					animation.play(&"draw")
				return

	_pose = Node3D.new()
	_pose.name = "DrawPose"
	parent.add_child(_pose)
	if _player.is_first_person():
		_pose.position = Vector3(0.3, -0.28, _pose_base_z())
		_pose.rotation = Vector3(deg_to_rad(-8.0), deg_to_rad(6.0), deg_to_rad(-4.0))
	else:
		_pose.position = Vector3(0.38, 1.35, _pose_base_z())
		_pose.rotation = Vector3(0.0, deg_to_rad(-8.0), deg_to_rad(-10.0))

	match kind:
		&"gun":
			_build_gun()
		&"bolt":
			_build_crossbow()
		&"spore":
			_build_staff()
		_:
			_build_bow()

	if _player.is_first_person():
		_build_arms()

	_build_animation()


func _build_gun() -> void:
	# Original WWII service-revolver silhouette; no external model or art is
	# required. Webley Mk IV-inspired proportions, not a scan or reused bow.
	var metal := _material(Color(0.26, 0.29, 0.31, 1), 0.42)
	var bright_metal := _material(Color(0.58, 0.63, 0.65, 1), 0.34)
	var wood := _material(Color(0.36, 0.20, 0.12, 1), 0.82)

	_pose_box("RevolverBarrel", Vector3(0.0, 0.045, -0.38), Vector3(0.045, 0.045, 0.46), metal)
	_pose_box("RevolverFrame", Vector3(0.0, -0.015, -0.16), Vector3(0.07, 0.105, 0.30), metal)
	_pose_box("RevolverCylinder", Vector3(0.0, 0.01, -0.19), Vector3(0.075, 0.075, 0.13), bright_metal)
	_pose_box("RevolverBreech", Vector3(0.0, 0.02, -0.09), Vector3(0.08, 0.08, 0.055), metal)
	var grip := _pose_box("RevolverGrip", Vector3(0.0, -0.20, -0.075), Vector3(0.062, 0.30, 0.12), wood)
	grip.rotation.x = deg_to_rad(16.0)
	_pose_box("RevolverTrigger", Vector3(0.0, -0.08, -0.07), Vector3(0.018, 0.055, 0.02), bright_metal)
	_pose_box("RevolverTriggerGuard", Vector3(0.0, -0.105, -0.055), Vector3(0.055, 0.015, 0.12), metal)
	_pose_box("RevolverHammer", Vector3(0.0, 0.11, -0.02), Vector3(0.035, 0.065, 0.045), bright_metal)
	_pose_box("RevolverSightFront", Vector3(0.0, 0.075, -0.59), Vector3(0.012, 0.025, 0.012), bright_metal)
	_pose_box("RevolverSightRear", Vector3(0.0, 0.075, -0.02), Vector3(0.035, 0.02, 0.012), bright_metal)

	if GunUpgrades.has_upgrade(GunUpgrades.SCOPE):
		_pose_box("ScopeRail", Vector3(0.0, 0.095, -0.18), Vector3(0.035, 0.018, 0.24), metal)
		_pose_box("ScopeBody", Vector3(0.0, 0.125, -0.18), Vector3(0.035, 0.035, 0.22), metal)
		_pose_box("ScopeEyepiece", Vector3(0.0, 0.125, -0.065), Vector3(0.028, 0.028, 0.025), bright_metal)
		_pose_box("ScopeObjective", Vector3(0.0, 0.125, -0.30), Vector3(0.034, 0.034, 0.025), bright_metal)


func _build_bow() -> void:
	var wood := _material(Color(0.45, 0.3, 0.18, 1), 0.9)
	var string := _material(Color(0.9, 0.87, 0.78, 1), 0.9)
	var metal := _material(Color(0.65, 0.67, 0.7, 1), 0.5)

	for side in [-1.0, 1.0]:
		var limb := _box("Limb", Vector3(0.035, 0.4, 0.035), wood)
		limb.position = Vector3(side * 0.1, 0.18, 0.0)
		limb.rotation.z = side * deg_to_rad(18.0)
		_pose.add_child(limb)

	var cord := _box("String", Vector3(0.008, 0.52, 0.008), string)
	cord.position = Vector3(0.0, 0.17, -0.02)
	_pose.add_child(cord)

	_nock = Node3D.new()
	_nock.name = "Nock"
	_nock.position = Vector3(0.0, 0.17, -0.06)
	_pose.add_child(_nock)
	var shaft := _box("Arrow", Vector3(0.018, 0.018, 0.5), wood)
	shaft.position = Vector3(0.0, 0.0, -0.25)
	_nock.add_child(shaft)
	var head := _box("Arrowhead", Vector3(0.03, 0.03, 0.08), metal)
	head.position = Vector3(0.0, 0.0, -0.52)
	_nock.add_child(head)


func _build_crossbow() -> void:
	var wood := _material(Color(0.4, 0.27, 0.16, 1), 0.9)
	var metal := _material(Color(0.6, 0.62, 0.65, 1), 0.5)

	var stock := _box("Stock", Vector3(0.08, 0.08, 0.62), wood)
	stock.position = Vector3(0.0, 0.0, -0.18)
	_pose.add_child(stock)

	for side in [-1.0, 1.0]:
		var limb := _box("Limbs", Vector3(0.32, 0.03, 0.03), metal)
		limb.position = Vector3(side * 0.18, 0.08, -0.3)
		limb.rotation.y = side * deg_to_rad(10.0)
		_pose.add_child(limb)

	_nock = Node3D.new()
	_nock.name = "Nock"
	_nock.position = Vector3(0.0, 0.05, -0.3)
	_pose.add_child(_nock)
	var bolt := _box("Bolt", Vector3(0.025, 0.025, 0.42), metal)
	bolt.position = Vector3(0.0, 0.0, -0.2)
	_nock.add_child(bolt)


func _build_staff() -> void:
	var wood := _material(Color(0.38, 0.28, 0.18, 1), 0.92)
	var glow := _material(Color(0.72, 0.98, 0.55, 1), 0.35)
	glow.emission_enabled = true
	glow.emission = Color(0.6, 1.0, 0.45, 1)
	glow.emission_energy_multiplier = 1.4

	var shaft := _box("Staff", Vector3(0.045, 1.1, 0.045), wood)
	shaft.position = Vector3(0.0, -0.12, -0.15)
	shaft.rotation.x = deg_to_rad(58.0)
	_pose.add_child(shaft)

	var head := MeshInstance3D.new()
	head.name = "StaffHead"
	var sphere := SphereMesh.new()
	sphere.radius = 0.11
	sphere.height = 0.22
	head.mesh = sphere
	head.material_override = glow
	head.position = Vector3(0.0, 0.3, -0.5)
	_pose.add_child(head)


## Articulated first-person arms: upper arm, forearm and hand on each side,
## reaching toward the grip and the string. No skeleton, but every segment is a
## real node whose transforms animate with the draw.
func _build_arms() -> void:
	_rig = Node3D.new()
	_rig.name = "DrawRig"
	_pose.add_child(_rig)

	var sleeve := _material(Color(0.24, 0.32, 0.42, 1), 0.9)
	var skin := _material(Color(0.83, 0.67, 0.51, 1), 0.85)

	# Left arm holds the grip.
	_limb("UpperArmL", Vector3(-0.34, -0.38, 0.12), Vector3(-0.16, -0.08, -0.02), 0.095, sleeve)
	_limb("ForearmL", Vector3(-0.16, -0.08, -0.02), Vector3(-0.01, 0.12, -0.01), 0.075, sleeve)
	var grip_hand := _box("HandL", Vector3(0.075, 0.075, 0.11), skin)
	grip_hand.position = Vector3(-0.01, 0.14, -0.01)
	_rig.add_child(grip_hand)

	# Right hand draws the string back toward the cheek.
	_limb("UpperArmR", Vector3(0.34, -0.4, 0.14), Vector3(0.2, -0.12, 0.06), 0.095, sleeve)
	_limb("ForearmR", Vector3(0.2, -0.12, 0.06), Vector3(0.08, 0.12, -0.02), 0.075, sleeve)
	var draw_hand := _box("HandR", Vector3(0.075, 0.075, 0.1), skin)
	draw_hand.position = Vector3(0.06, 0.14, -0.02)
	_rig.add_child(draw_hand)


func _limb(
	node_name: String, from: Vector3, to: Vector3,
	thickness: float, material: Material
) -> MeshInstance3D:
	var length := from.distance_to(to)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(thickness, thickness, maxf(length, 0.02))
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	var direction := to - from
	if direction.length_squared() > 0.0001:
		instance.transform = Transform3D(
			Basis.looking_at(direction.normalized(), Vector3.UP),
			(from + to) * 0.5
		)
	_rig.add_child(instance)
	return instance


func _box(node_name: String, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	return instance


func _pose_box(node_name: String, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var instance := _box(node_name, size, material)
	instance.position = at
	_pose.add_child(instance)
	return instance


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


## The draw is an AnimationPlayer clip, not a per-frame transform edit. The clip
## animates the nock and the arm rig; the weapon meshes are nodes under it.
func _build_animation() -> void:
	if _pose == null:
		return
	_anim = AnimationPlayer.new()
	_anim.name = "RigAnim"
	_pose.add_child(_anim)

	var library := AnimationLibrary.new()
	var draw := Animation.new()
	draw.length = 0.35

	if is_instance_valid(_nock):
		var nock_track := draw.add_track(Animation.TYPE_VALUE)
		draw.track_set_path(nock_track, NodePath("Nock:position:z"))
		draw.track_insert_key(nock_track, 0.0, -0.06)
		draw.track_insert_key(nock_track, 0.35, 0.16)

	if is_instance_valid(_rig):
		var rig_track := draw.add_track(Animation.TYPE_VALUE)
		draw.track_set_path(rig_track, NodePath("DrawRig:rotation:x"))
		draw.track_insert_key(rig_track, 0.0, 0.0)
		draw.track_insert_key(rig_track, 0.35, deg_to_rad(-6.0))

	library.add_animation("draw", draw)
	_anim.add_animation_library("", library)
	_anim.play("draw")


func _ammo_name(id: StringName) -> String:
	var data := ItemDatabase.get_item(id)
	return String(id) if data == null else data.display_name


## Soft aim assist: inside a narrow cone and 24 m, pull the shot toward the
## nearest living enemy by `assist` (0 = off, 1 = snap). It never selects
## something behind the player, and it is disabled when the setting is 0.
func _assisted_forward(origin: Vector3, forward: Vector3, assist: float) -> Vector3:
	var best: Node3D = null
	var best_dot := cos(deg_to_rad(6.0))
	for node in get_tree().get_nodes_in_group(&"enemy"):
		var body := node as Node3D
		if body == null or body.is_queued_for_deletion():
			continue
		var health := body.get_node_or_null("HealthComponent") as HealthComponent
		if health == null or health.is_dead():
			continue
		var to := body.global_position - origin
		if to.length() < 0.1 or to.length() > 24.0:
			continue
		var dot := forward.dot(to.normalized())
		if dot > best_dot:
			best_dot = dot
			best = body
	if best == null:
		return forward
	return forward.lerp(
		(best.global_position - origin).normalized(), assist
	).normalized()
