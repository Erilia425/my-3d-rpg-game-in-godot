class_name FootstepAudio
extends Node3D
## Quiet surface footsteps for the three ordinary grounds of the Hollow.
##
## A player child, not an autoload. Water steps belong to `RiverWade` and dry
## leaf steps to `AutumnAudio`, so this component stays silent in those places
## rather than doubling the sound. Wood is used inside interiors, stone in the
## market square, and grass everywhere else.

const WOOD: AudioStream = preload("res://assets/audio/sfx/step_wood.wav")
const STONE: AudioStream = preload("res://assets/audio/sfx/step_stone.wav")
const GRASS: AudioStream = preload("res://assets/audio/sfx/step_grass.wav")

@export var step_interval: float = 0.42

var _audio: AudioStreamPlayer3D
var _player: Node3D
var _tick := 0.0


func _ready() -> void:
	_audio = AudioStreamPlayer3D.new()
	_audio.name = "FootstepAudioPlayer"
	_audio.bus = &"SFX"
	_audio.volume_db = -9.0
	_audio.max_distance = 22.0
	add_child(_audio)


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
		if _player == null:
			return

	if _player.has_method("get_environment_speed"):
		if float(_player.call("get_environment_speed")) < 0.99:
			return # wading already plays its own splash

	var flat := Vector2(_player.global_position.x, _player.global_position.z)
	if flat.distance_to(Vector2(TownRealm.CIDER_MILL.x, TownRealm.CIDER_MILL.y)) < TownRealm.AUTUMN_RADIUS:
		return # the leaf-crunch node owns this pocket

	var velocity_value: Variant = _player.get("velocity")
	if not velocity_value is Vector3:
		return
	var horizontal := velocity_value as Vector3
	if Vector2(horizontal.x, horizontal.z).length() < 0.8:
		_tick = step_interval
		return

	_tick += delta
	if _tick < step_interval:
		return
	_tick = 0.0

	var kind := _surface_kind(flat)
	var clip: AudioStream = GRASS
	var stream_name := "step_grass"
	match kind:
		&"wood":
			clip = WOOD
			stream_name = "step_wood"
		&"stone":
			clip = STONE
			stream_name = "step_stone"
	_audio.stream = AudioLibrary.resolve(stream_name, clip)
	_audio.pitch_scale = randf_range(0.94, 1.06)
	_audio.global_position = _player.global_position
	_audio.play()


func _surface_kind(flat: Vector2) -> StringName:
	# An `InteriorRoom` carries a `layout` export; a town/village root does not.
	var parent := _player.get_parent()
	var layout: Variant = parent.get("layout") if parent != null else null
	if layout is StringName and not String(layout).is_empty():
		return &"wood"
	# The market square is cobbled; the lanes and meadow are grass.
	if flat.length() < 18.0:
		return &"stone"
	return &"grass"
