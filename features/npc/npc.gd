class_name Npc
extends CharacterBody3D
## One villager, assembled from primitives so a new face is a scene instance
## with a few exported colours instead of a new model.
##
## Villagers join the `interactable` group and sit on the world + npc +
## interactable collision layers, so the interaction ray finds them and the
## player bumps into them. Talking only announces a line through the event bus;
## a full dialogue panel is a later feature. See AGENTS.md sections 4 and 6.

enum HatStyle {
	NONE,
	WIDE_BRIM,
	BEEKEEPER_VEIL,
}

const GRAVITY := 18.0
## Stop within this distance of a wander point.
const ARRIVE_DISTANCE := 0.45
## Give up on a wander point after this long, so a blocked villager never walks
## into a wall forever.
const WANDER_TIMEOUT := 14.0
## World + npc + interactable, the layer set in npc.tscn.
const ACTIVE_COLLISION_LAYER := 25
const SCHEDULE_CHECK_INTERVAL := 0.5

@export_group("Identity")
@export var npc_name: String = "Villager"
@export var role: String = ""
@export_multiline var greeting_lines: PackedStringArray = PackedStringArray(
	["Good day to you."]
)

@export_group("Look")
## Optional animated 2D portrait cut from the Mycelgrove Hollow art. When set,
## the villager is drawn as an AnimatedSprite3D billboard instead of the
## primitive body. Takes priority over `sprite_texture`.
@export var sprite_frames: SpriteFrames
## Animation names inside `sprite_frames` used while standing and walking.
## Only switched to when the resource actually holds that animation.
@export var idle_animation: StringName = &"idle"
@export var walk_animation: StringName = &"walk"
## Optional single 2D portrait cut from the Mycelgrove Hollow art. When set, the
## villager is drawn as one sprite billboard instead of the primitive body, so
## the 2D game's character art appears in the 3D street unchanged. Ignored when
## `sprite_frames` is set.
@export var sprite_texture: Texture2D
## Tint applied to a plain sprite portrait. Lets two villagers share one cut
## from the source sheet and still read as different people.
@export var sprite_tint: Color = Color.WHITE
## One natural eye and one glass lens, for characters such as Glass-Eyed June.
@export var glass_eye: bool = false
## A slow, unsettling sway for characters who never quite stand still.
@export var dance_idle: bool = false
@export var coat_color: Color = Color(0.42, 0.35, 0.26, 1)
@export var trim_color: Color = Color(0.72, 0.6, 0.38, 1)
@export var skin_color: Color = Color(0.83, 0.67, 0.51, 1)
@export var hair_color: Color = Color(0.28, 0.19, 0.12, 1)
@export var has_apron: bool = false
@export var has_blindfold: bool = false
@export var long_skirt: bool = false
@export var hat_style: HatStyle = HatStyle.NONE
@export var facing_degrees: float = 0.0
## Overall visual size multiplier. 1.0 is an adult; use something like 0.72 for
## a child. It scales only the drawn model and its floating labels, never the
## collision shape or movement speed.
@export_range(0.3, 1.5, 0.01) var model_scale: float = 1.0

@export_group("Behaviour")
## Optional additive kill state. Killing only hides and disables this villager;
## it invents no combat drop, quest consequence, faction reaction, or respawn.
@export var killable: bool = true
## Essential people (quest givers, teachers, keepers) cannot be killed, so a
## swing can never brick a save by removing the only person who finishes a quest.
@export var essential: bool = false
@export var killed: bool = false
@export var wander: bool = false
## World-space points walked between, in order and then looping.
@export var wander_points: PackedVector3Array = PackedVector3Array()
## When greater than zero and `wander_points` is empty, a ring of points is
## generated at load time instead of being authored into the scene. The town's
## villagers use this to walk about the market square without ten hand-written
## routes that would drift out of date the moment a stall moves.
@export var wander_radius: float = 0.0
## Centre of the generated ring. `Vector3.ZERO` means "around wherever this
## villager was placed", which is what the outlying villages want.
@export var wander_center: Vector3 = Vector3.ZERO
@export var wander_point_count: int = 6
@export var walk_speed: float = 1.5
@export var pause_at_points: float = 2.5

@export_group("Schedule")
## When true the villager only exists between these hours on the 24h clock.
## One placement can be the home (night) and another the daytime spot.
@export var scheduled: bool = false
@export var active_from_hour: int = 8
@export var active_to_hour: int = 18

var _target_index := 0
var _rest := 0.0
var _travel_time := 0.0
var _active := true
var _schedule_check := 0.0
var _label: Label3D
var _role_label: Label3D
var _model: Node3D
## Limbs collected once so walking is a cheap per-frame transform edit rather
## than a tree scan. Billboard villagers get a gentle bob instead of legs.
var _walk_parts: Array[Dictionary] = []
var _walk_phase := 0.0
var _anim_sprite: AnimatedSprite3D
var _playing_walk := false

const GLB_ART := preload("res://features/world/glb_art.gd")

## Blender GLBs for the villagers whose 2D portraits are being preserved as
## 3D art. Keyed by authored node name so every placement in town and in the
## interiors is covered without changing scene files or save IDs.
const GLB_BY_NAME: Dictionary = {
	&"Thatch": preload("res://assets/models/characters/thatch_art.glb"),
	&"AuntieBell": preload("res://assets/models/characters/auntie_bell_art.glb"),
	&"LittleEli": preload("res://assets/models/characters/little_eli_art.glb"),
	&"LittleEliMarket": preload("res://assets/models/characters/little_eli_art.glb"),
	&"LittleEliEvening": preload("res://assets/models/characters/little_eli_art.glb"),
	&"AfternoonCustomer": preload("res://assets/models/characters/little_eli_art.glb"),
}


func _ready() -> void:
	add_to_group(&"interactable")
	add_to_group(&"npc")
	if killable:
		killed = killed or WorldState.get_fact(_killed_fact())
	rotation.y = deg_to_rad(facing_degrees)
	_prepare_wander()
	_build_model()
	# NPCs keep their original 2D art sprite assets; optional GLB helpers remain
	# in the project but are not substituted for a villager's source portrait.
	_collect_walk_parts()
	_build_labels()
	_update_schedule(true)
	_apply_killed()


## Fills in a generated ring when the scene asked for one. The route is seeded
## from the villager's name, so the same villager walks the same way every load
## and a save never catches them mid-teleport.
func _prepare_wander() -> void:
	if not wander or wander_radius <= 0.0 or not wander_points.is_empty():
		return

	var centre := wander_center
	if centre == Vector3.ZERO:
		centre = global_position

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(npc_name)

	# Start from the direction the villager already faces out from the centre,
	# so their first errand walks them in from where they were placed instead of
	# across the middle of the square.
	var offset := Vector2(global_position.x - centre.x, global_position.z - centre.z)
	var start_angle := offset.angle() if offset.length() > 0.1 else rng.randf() * TAU

	for i in wander_point_count:
		var angle := start_angle + TAU * float(i) / float(wander_point_count)
		angle += rng.randf_range(-0.22, 0.22)
		var radius := wander_radius * rng.randf_range(0.6, 1.0)
		wander_points.append(
			Vector3(
				centre.x + cos(angle) * radius,
				global_position.y,
				centre.z + sin(angle) * radius
			)
		)



func _physics_process(delta: float) -> void:
	if killed:
		velocity = Vector3.ZERO
		return
	if dance_idle and _model != null:
		var t := float(Time.get_ticks_msec()) * 0.0016
		_model.rotation.z = sin(t) * 0.07
		_model.position.y = sin(t * 1.7) * 0.035
	else:
		_animate_walk(delta)
	if scheduled:
		_schedule_check -= delta
		if _schedule_check <= 0.0:
			_schedule_check = SCHEDULE_CHECK_INTERVAL
			_update_schedule()
		if not _active:
			return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	if Game.state == Game.State.PLAYING and wander and wander_points.size() > 0:
		_wander(delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)

	move_and_slide()
	_update_sprite_animation()


# --- schedule --------------------------------------------------------------


## Shows or hides this placement from the current world hour. Hidden villagers
## keep their physics tick only so they can come back; they are not drawn and
## their collision layer is cleared, so they cannot be seen or interacted with.
func _update_schedule(force: bool = false) -> void:
	if not scheduled:
		return

	var should_be_active := _hour_in_window(WorldClock.get_hour())
	if killed:
		_apply_killed()
		return
	if not force and should_be_active == _active:
		return

	_active = should_be_active
	_apply_killed()
	if not _active:
		velocity = Vector3.ZERO
		_rest = 0.0


func _apply_killed() -> void:
	if killed:
		visible = false
		collision_layer = 0
		velocity = Vector3.ZERO
		return
	visible = _active if scheduled else true
	if not scheduled or _active:
		collision_layer = ACTIVE_COLLISION_LAYER
	else:
		collision_layer = 0


func _hour_in_window(hour: float) -> bool:
	var start := float(active_from_hour)
	var end := float(active_to_hour)
	if start == end:
		return true
	if start < end:
		return hour >= start and hour < end
	# The window crosses midnight, e.g. 18:00 -> 08:00.
	return hour >= start or hour < end


func is_scheduled_active() -> bool:
	return _active


# --- killing / restoration -------------------------------------------------


## Marks this villager killed and hides/disables this placement. Persistence
## uses an existing WorldState fact keyed by the shipped NPC name, not a scene
## or NodePath. Scheduled day/night placements share the killed flag; revive
## restores both. No canonical post-death consequence is added.
func kill() -> void:
	if killed or not killable or essential:
		return
	_set_killed(true)


func revive() -> void:
	if not killed and not WorldState.get_fact(_killed_fact()):
		return
	_set_killed(false)


func _set_killed(value: bool) -> void:
	WorldState.set_fact(_killed_fact(), value)
	killed = value
	if value:
		_apply_killed()
	else:
		_update_schedule(true)
		_apply_killed()

	for placement in get_tree().get_nodes_in_group(&"npc"):
		if placement == self or not (placement is Npc):
			continue
		var other_npc := placement as Npc
		if not other_npc.killable or other_npc._killed_fact() != _killed_fact():
			continue
		other_npc.killed = value
		if value:
			other_npc._apply_killed()
		else:
			other_npc._update_schedule(true)
			other_npc._apply_killed()


func is_killed() -> bool:
	return killed


func _killed_fact() -> StringName:
	return StringName("npc.%s.killed" % npc_name.to_snake_case())


# --- talking ---------------------------------------------------------------


func get_interaction_text() -> String:
	if killed:
		return ""
	return "Talk to %s" % npc_name


func interact(interactor: Node) -> void:
	if killed:
		return
	if interactor is Node3D:
		_face(interactor as Node3D)

	var lines := greeting_lines.duplicate()
	# A person speaks only about lore Rowan has actually found, and only about
	# the small set of entries they could plausibly know.
	var lore := CharacterKnowledge.take_lines(get_person_id())
	lines.append_array(lore)
	if lines.is_empty():
		return

	Events.dialogue_requested.emit(npc_name, role, lines)


func get_person_id() -> StringName:
	return StringName("npc.%s" % npc_name.to_snake_case())


func _face(target: Node3D) -> void:
	var flat := Vector3(target.global_position.x, global_position.y, target.global_position.z)
	if flat.distance_to(global_position) < 0.05:
		return
	var direction := (flat - global_position).normalized()
	rotation.y = atan2(-direction.x, -direction.z)


# --- wandering -------------------------------------------------------------


func _wander(delta: float) -> void:
	if _rest > 0.0:
		_rest -= delta
		velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 16.0 * delta)
		return

	var target := wander_points[_target_index]
	var to_target := target - global_position
	to_target.y = 0.0

	if to_target.length() <= ARRIVE_DISTANCE or _travel_time >= WANDER_TIMEOUT:
		_travel_time = 0.0
		_rest = pause_at_points
		_target_index = (_target_index + 1) % wander_points.size()
		return

	_travel_time += delta
	var direction := to_target.normalized()
	velocity.x = direction.x * walk_speed
	velocity.z = direction.z * walk_speed

	var desired_yaw := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(7.0 * delta, 0.0, 1.0))


# --- look ------------------------------------------------------------------


## Reads the limb names once. Godot renames the second of each pair (Leg2,
## Arm2...), so parity of the collected order gives the left/right offset.
func _collect_walk_parts() -> void:
	_walk_parts.clear()
	if _model == null:
		return
	var seen := {"leg": 0, "arm": 0, "boot": 0, "hand": 0}
	for child in _model.get_children():
		if not child is Node3D:
			continue
		var n := String(child.name)
		var kind := ""
		if n.begins_with("Leg"):
			kind = "leg"
		elif n.begins_with("Arm"):
			kind = "arm"
		elif n.begins_with("Boot"):
			kind = "boot"
		elif n.begins_with("Hand"):
			kind = "hand"
		if kind.is_empty():
			continue
		var count := int(seen[kind])
		_walk_parts.append({
			"node": child,
			"kind": kind,
			"offset": float(count) * PI,
		})
		seen[kind] = count + 1


## Swings legs and arms in opposition and bobs the body while moving. When the
## villager stops, everything eases back to rest — no more gliding.
func _animate_walk(delta: float) -> void:
	if _model == null:
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	var walking := speed > 0.15 and Game.state == Game.State.PLAYING
	if walking:
		_walk_phase += delta * clampf(speed / maxf(walk_speed, 0.1), 0.0, 2.0) * 7.0
	for part in _walk_parts:
		var node: Node3D = part["node"]
		var target := 0.0
		if walking:
			var swing := sin(_walk_phase + float(part["offset"]))
			target = swing * (0.5 if String(part["kind"]) == "leg" else 0.34)
		node.rotation.x = move_toward(node.rotation.x, target, delta * 12.0)
	var bob := 0.0
	if walking:
		bob = absf(sin(_walk_phase)) * 0.04
	_model.position.y = move_toward(_model.position.y, bob, delta * 6.0)


func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	_model.scale = Vector3.ONE * model_scale
	add_child(_model)

	if sprite_frames != null:
		_build_animated_sprite()
		return

	if sprite_texture != null:
		_build_sprite()
		return

	var coat := _material(coat_color, 0.95)
	var coat_dark := _material(coat_color.darkened(0.28), 0.95)
	var trim := _material(trim_color, 0.92)
	var skin := _material(skin_color, 0.85)
	var hair := _material(hair_color, 0.95)
	var dark := _material(Color(0.12, 0.1, 0.08, 1), 0.9)
	var boots := _material(Color(0.22, 0.16, 0.11, 1), 0.95)

	if long_skirt:
		_cylinder(_model, "Skirt", Vector3(0, 0.42, 0), 0.3, 0.42, 0.84, coat)
	else:
		for side in [-1.0, 1.0]:
			_box(_model, "Leg", Vector3(side * 0.11, 0.38, 0), Vector3(0.17, 0.7, 0.2), coat_dark)
			_box(_model, "Boot", Vector3(side * 0.11, 0.07, -0.03), Vector3(0.19, 0.14, 0.28), boots)

	_box(_model, "Torso", Vector3(0, 1.02, 0), Vector3(0.5, 0.62, 0.29), coat)
	_box(_model, "Collar", Vector3(0, 1.34, 0), Vector3(0.34, 0.08, 0.26), trim)

	for side in [-1.0, 1.0]:
		_box(_model, "Arm", Vector3(side * 0.32, 1.04, 0), Vector3(0.14, 0.58, 0.17), coat_dark)
		_sphere(_model, "Hand", Vector3(side * 0.32, 0.73, 0), 0.075, skin)

	if has_apron:
		_box(_model, "Apron", Vector3(0, 1.0, -0.16), Vector3(0.42, 0.56, 0.03), trim)
		_box(_model, "ApronStrap", Vector3(0, 1.28, -0.16), Vector3(0.1, 0.18, 0.03), trim)

	_sphere(_model, "Head", Vector3(0, 1.6, 0), 0.17, skin)
	_sphere(_model, "Hair", Vector3(0, 1.68, 0.02), 0.18, hair).scale = Vector3(1.0, 0.72, 1.0)

	if has_blindfold:
		_box(_model, "Blindfold", Vector3(0, 1.63, -0.145), Vector3(0.36, 0.1, 0.05), dark)
		_box(_model, "BlindfoldStrapL", Vector3(-0.165, 1.63, 0.0), Vector3(0.05, 0.1, 0.3), dark)
		_box(_model, "BlindfoldStrapR", Vector3(0.165, 1.63, 0.0), Vector3(0.05, 0.1, 0.3), dark)
	else:
		for side in [-1.0, 1.0]:
			_box(_model, "Eye", Vector3(side * 0.065, 1.63, -0.16), Vector3(0.045, 0.045, 0.03), dark)

	match hat_style:
		HatStyle.WIDE_BRIM:
			_cylinder(_model, "HatBrim", Vector3(0, 1.79, 0), 0.31, 0.31, 0.05, trim)
			_cylinder(_model, "HatCrown", Vector3(0, 1.9, 0), 0.16, 0.18, 0.2, trim)
		HatStyle.BEEKEEPER_VEIL:
			_cylinder(
				_model, "Veil", Vector3(0, 1.71, 0),
				0.2, 0.32, 0.46, _material(Color(0.86, 0.85, 0.74, 1), 1.0)
			)
			_cylinder(_model, "VeilBand", Vector3(0, 1.58, 0), 0.21, 0.22, 0.04, trim)
			_cylinder(_model, "HatBrim", Vector3(0, 1.96, 0), 0.33, 0.33, 0.05, trim)
			_cylinder(_model, "HatCrown", Vector3(0, 2.07, 0), 0.15, 0.17, 0.18, trim)


## One camera-facing billboard, scaled so the villager is about 1.9 m tall.
## Nearest-neighbour filtering keeps the pixel art crisp. The primitive body is
## skipped entirely when a texture is supplied.
func _build_sprite() -> void:
	var sprite := Sprite3D.new()
	sprite.name = "Sprite"
	sprite.texture = sprite_texture
	sprite.modulate = sprite_tint
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.double_sided = true
	sprite.pixel_size = 1.9 / float(sprite_texture.get_height())
	sprite.position = Vector3(0, 0.95, 0)
	_model.add_child(sprite)

	if glass_eye:
		var lens := MeshInstance3D.new()
		lens.name = "GlassEye"
		var glass := SphereMesh.new()
		glass.radius = 0.055
		glass.height = 0.11
		glass.radial_segments = 12
		lens.mesh = glass
		lens.scale = Vector3(1.0, 0.25, 1.0)
		var shine := StandardMaterial3D.new()
		shine.albedo_color = Color(0.72, 0.88, 1.0, 0.85)
		shine.metallic = 0.6
		shine.emission_enabled = true
		shine.emission = Color(0.35, 0.6, 0.8)
		shine.emission_energy_multiplier = 0.4
		lens.material_override = shine
		lens.position = Vector3(0.13, 1.28, 0.08)
		_model.add_child(lens)


## Same billboard look as `_build_sprite`, driven by a `SpriteFrames` resource so
## animated characters have a real frame pipeline. Frame height sets the scale so
## every villager stays about 1.9 m tall whatever the source art size.
## The GLB sits on the same model pivot as the 2D portrait; the old billboard
## is hidden, never deleted, so dialogue, schedules and collision are intact.
func _apply_glb_art() -> void:
	var packed: PackedScene = GLB_BY_NAME.get(StringName(name)) as PackedScene
	if packed == null or _model == null:
		return
	var art := packed.instantiate()
	art.name = "GlbArt"
	_model.add_child(art)
	var portrait := sprite_texture
	if portrait == null and sprite_frames != null and sprite_frames.has_animation(&"idle"):
		portrait = sprite_frames.get_frame_texture(&"idle", 0)
	GLB_ART.apply_texture(art, portrait)
	for child in _model.get_children():
		if child != art and (child is Sprite3D or child is AnimatedSprite3D):
			child.visible = false


func _build_animated_sprite() -> void:
	var start_animation := _first_animation()
	if start_animation == &"":
		push_warning("Npc '%s' has SpriteFrames with no animations." % npc_name)
		return

	var height := _frame_height(start_animation)

	var sprite := AnimatedSprite3D.new()
	sprite.name = "AnimatedSprite"
	sprite.sprite_frames = sprite_frames
	sprite.animation = start_animation
	sprite.frame = 0
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.double_sided = true
	sprite.pixel_size = 1.9 / float(maxi(height, 1))
	sprite.position = Vector3(0, 0.95, 0)
	sprite.play(start_animation)
	_model.add_child(sprite)
	_anim_sprite = sprite


## Chooses the idle or walk clip from horizontal speed, but only if the
## SpriteFrames resource actually contains that animation. Missing clips leave
## the current one playing, so a single-frame resource is harmless.
func _update_sprite_animation() -> void:
	if _anim_sprite == null or sprite_frames == null:
		return

	var moving := Vector2(velocity.x, velocity.z).length() > 0.15
	if moving == _playing_walk:
		return

	var wanted := walk_animation if moving else idle_animation
	if not sprite_frames.has_animation(wanted):
		return

	if wanted == _anim_sprite.animation:
		return

	_playing_walk = moving
	_anim_sprite.play(wanted)


func _first_animation() -> StringName:
	if sprite_frames == null:
		return &""
	if sprite_frames.has_animation(idle_animation):
		return idle_animation
	var names := sprite_frames.get_animation_names()
	if names.is_empty():
		return &""
	return StringName(names[0])


func _frame_height(animation: StringName) -> int:
	if sprite_frames == null:
		return 0
	if not sprite_frames.has_animation(animation):
		return 0
	var count := sprite_frames.get_frame_count(animation)
	if count <= 0:
		return 0
	var texture := sprite_frames.get_frame_texture(animation, 0)
	if texture == null:
		return 0
	return texture.get_height()


func _build_labels() -> void:
	# A hat or veil makes the head taller, so lift the name clear of it.
	var rise := 0.38 if hat_style != HatStyle.NONE else 0.0

	_label = Label3D.new()
	_label.name = "NameLabel"
	_label.text = npc_name
	_label.position = Vector3(0, (2.34 + rise) * model_scale, 0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 44
	_label.pixel_size = 0.0035
	_label.outline_size = 16
	_label.outline_modulate = Color(0.09, 0.06, 0.04, 0.92)
	_label.modulate = Color(0.98, 0.93, 0.8, 1)
	add_child(_label)

	if role.is_empty():
		return

	_role_label = Label3D.new()
	_role_label.name = "RoleLabel"
	_role_label.text = role
	_role_label.position = Vector3(0, (2.08 + rise) * model_scale, 0)
	_role_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_role_label.font_size = 22
	_role_label.pixel_size = 0.0032
	_role_label.outline_size = 12
	_role_label.outline_modulate = Color(0.09, 0.06, 0.04, 0.92)
	_role_label.modulate = Color(0.82, 0.76, 0.62, 1)
	add_child(_role_label)


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _box(parent: Node3D, node_name: String, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add_mesh(parent, node_name, mesh, at, material)


func _sphere(parent: Node3D, node_name: String, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return _add_mesh(parent, node_name, mesh, at, material)


func _cylinder(
	parent: Node3D, node_name: String, at: Vector3,
	top_radius: float, bottom_radius: float, height: float, material: Material
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	return _add_mesh(parent, node_name, mesh, at, material)


func _add_mesh(
	parent: Node3D, node_name: String, mesh: Mesh, at: Vector3, material: Material
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance
