class_name RiverWade
extends Area3D
## A stretch of river deep enough to wade through.
##
## The realm's rivers are translucent sheets over walkable ground, so nothing
## physically stops the player. This area makes the water *felt*: inside it the
## player moves at `speed_scale` and the first step in says so once. Bridges and
## fords stay the dry, fast way across.
##
## The area owns no player state. It asks the player to slow down and lets go on
## exit; overlapping stretches are counted so two rivers cannot leave the player
## permanently slowed.

## Fraction of normal speed while wading.
@export var speed_scale: float = 0.5
## Shown the first time the player steps in.
@export var entry_message: String = "The current pulls at your knees."
## A second line once the player has been in a while: the water is deeper than
## it looked from the bank.
@export var deep_message: String = (
	"The current works at your boots and drags the strength out of your legs."
)
@export var stamina_drain_per_second: float = 7.0
## Gentle downstream drift while wading. It nudges, never traps: a bridge is
## still the dry route and the player can always walk back upstream.
@export var current_push: float = 0.25
## How often a moving body leaves a ripple behind.
@export var ripple_interval: float = 0.7

const SFX_ENTER := preload("res://assets/audio/sfx/water_enter.wav")
const SFX_STEP := preload("res://assets/audio/sfx/water_step.wav")
const SFX_EXIT := preload("res://assets/audio/sfx/water_exit.wav")
const SFX_UNDER := preload("res://assets/audio/sfx/water_under.wav")
const RIPPLE_COUNT := 6
const RIPPLE_LIFE := 1.0

var _bodies: Dictionary = {}
var _announced := false
var _deep_announced := false
var _time_in_water := 0.0
var _wake_audio: AudioStreamPlayer3D
var _under_audio: AudioStreamPlayer3D
var _ripples: Array[MeshInstance3D] = []
var _ripple_age: Array[float] = []
var _ripple_timer := 0.0
var _step_timer := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # player only
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	set_physics_process(true)
	_setup_audio()
	_setup_ripples()


func _physics_process(delta: float) -> void:
	if _bodies.is_empty():
		_time_in_water = 0.0
		_deep_announced = false
		if _under_audio != null and _under_audio.playing:
			_under_audio.playing = false
		return
	_time_in_water += delta
	if _time_in_water > 2.5 and not _deep_announced:
		_deep_announced = true
		Events.notification_requested.emit(deep_message)

	var wading_body: Node3D = null
	for body in _bodies:
		if not is_instance_valid(body):
			continue
		if wading_body == null and body is Node3D:
			wading_body = body as Node3D
		if body.has_method("get_stats_component"):
			var stats = body.call("get_stats_component")
			if stats != null and stats.has_method("spend_stamina"):
				stats.call("spend_stamina", stamina_drain_per_second * delta)

	if wading_body == null:
		return
	var at := wading_body.global_position
	if _wake_audio != null:
		_wake_audio.global_position = at
	if _under_audio != null:
		_under_audio.global_position = at
		if not _under_audio.playing:
			_under_audio.play()

	var horizontal_speed := 0.0
	var velocity_value: Variant = wading_body.get("velocity")
	if velocity_value is Vector3:
		var velocity_vector := velocity_value as Vector3
		horizontal_speed = Vector2(velocity_vector.x, velocity_vector.z).length()

	_step_timer -= delta
	if _step_timer <= 0.0 and horizontal_speed > 0.7:
		_step_timer = 0.42
		_play_splash(AudioLibrary.resolve("water_step", SFX_STEP), at, -11.0)

	_ripple_timer -= delta
	if _ripple_timer <= 0.0:
		_ripple_timer = ripple_interval
		if horizontal_speed > 0.4:
			_spawn_ripple(at)
	_update_ripples(delta)


func _on_body_entered(body: Node) -> void:
	if body == null or not body.has_method("set_environment_speed"):
		return
	_bodies[body] = int(_bodies.get(body, 0)) + 1
	body.call("set_environment_speed", speed_scale)
	if body.has_method("set_environment_current"):
		body.call("set_environment_current", _current_direction() * current_push)
	var at := (body as Node3D).global_position if body is Node3D else Vector3.ZERO
	_play_splash(AudioLibrary.resolve("water_enter", SFX_ENTER), at, -6.0)
	if not _announced:
		_announced = true
		Events.notification_requested.emit(entry_message)


func _on_body_exited(body: Node) -> void:
	if body == null or not _bodies.has(body):
		return
	var remaining := int(_bodies[body]) - 1
	if remaining > 0:
		_bodies[body] = remaining
		return
	_bodies.erase(body)
	if body.has_method("set_environment_speed"):
		body.call("set_environment_speed", 1.0)
	if body.has_method("set_environment_current"):
		body.call("set_environment_current", Vector3.ZERO)
	var at := (body as Node3D).global_position if body is Node3D else Vector3.ZERO
	_play_splash(AudioLibrary.resolve("water_exit", SFX_EXIT), at, -9.0)
	if not _bodies.is_empty():
		return
	if _under_audio != null and _under_audio.playing:
		_under_audio.playing = false


func _setup_audio() -> void:
	_wake_audio = AudioStreamPlayer3D.new()
	_wake_audio.name = "WakeAudio"
	_wake_audio.bus = &"SFX"
	_wake_audio.max_distance = 45.0
	add_child(_wake_audio)

	_under_audio = AudioStreamPlayer3D.new()
	_under_audio.name = "UnderAudio"
	_under_audio.bus = &"Ambience"
	_under_audio.stream = AmbientAudio.looped_wav(
		AudioLibrary.resolve("water_under", SFX_UNDER)
	)
	_under_audio.volume_db = -12.0
	_under_audio.max_distance = 32.0
	add_child(_under_audio)


## Six flat translucent rings, recycled, so wading costs six draw calls at most.
func _setup_ripples() -> void:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var distance := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var alpha := clampf(1.0 - absf(distance - 0.78) / 0.22, 0.0, 1.0) * 0.6
			image.set_pixel(x, y, Color(0.85, 0.95, 1.0, alpha))
	var texture := ImageTexture.create_from_image(image)
	for i in RIPPLE_COUNT:
		var mesh := MeshInstance3D.new()
		mesh.name = "Ripple%d" % i
		var quad := QuadMesh.new()
		quad.size = Vector2(2.0, 2.0)
		mesh.mesh = quad
		mesh.rotation.x = -PI * 0.5
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_texture = texture
		material.albedo_color = Color(1, 1, 1, 0.0)
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = material
		mesh.visible = false
		add_child(mesh)
		_ripples.append(mesh)
		_ripple_age.append(RIPPLE_LIFE)


func _spawn_ripple(at: Vector3) -> void:
	for i in _ripples.size():
		if _ripple_age[i] < RIPPLE_LIFE:
			continue
		var mesh := _ripples[i]
		mesh.global_position = Vector3(at.x, 0.07, at.z)
		_ripple_age[i] = 0.0
		mesh.visible = true
		return


func _update_ripples(delta: float) -> void:
	for i in _ripples.size():
		if _ripple_age[i] >= RIPPLE_LIFE:
			continue
		_ripple_age[i] += delta
		var t := clampf(_ripple_age[i] / RIPPLE_LIFE, 0.0, 1.0)
		if t >= 1.0:
			_ripples[i].visible = false
			_ripple_age[i] = RIPPLE_LIFE
			continue
		var size := 0.35 + t * 0.85
		_ripples[i].scale = Vector3(size, size, size)
		var material := _ripples[i].material_override as StandardMaterial3D
		if material != null:
			material.albedo_color.a = (1.0 - t) * 0.6


func _play_splash(stream: AudioStream, at: Vector3, volume_db: float) -> void:
	if _wake_audio == null:
		return
	_wake_audio.stream = stream
	_wake_audio.global_position = at
	_wake_audio.volume_db = volume_db
	_wake_audio.play()


## The river is built from rotated boxes; the first one gives the flow direction.
func _current_direction() -> Vector3:
	for child in get_children():
		if child is CollisionShape3D:
			var angle := (child as CollisionShape3D).rotation.y
			return Vector3(sin(angle), 0.0, cos(angle))
	return Vector3.FORWARD


## True while at least one body is wading. Used by tests.
func is_occupied() -> bool:
	return not _bodies.is_empty()
