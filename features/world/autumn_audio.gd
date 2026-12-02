class_name AutumnAudio
extends Node3D
## Dry leaf crunch while the player walks through the mill's autumn pocket.
##
## A plain node placed at the mill by `TownRealm`, not an autoload. It alternates
## two synthesised steps so a long walk does not sound like a short loop, and it
## only plays while the player is actually moving inside the pocket.

const STEP_A: AudioStream = preload("res://assets/audio/sfx/leaf_step_a.wav")
const STEP_B: AudioStream = preload("res://assets/audio/sfx/leaf_step_b.wav")

@export var radius: float = 82.0
@export var step_interval: float = 0.34

var _audio: AudioStreamPlayer3D
var _player: Node3D
var _tick := 0.0
var _next_b := false


func _ready() -> void:
	_audio = AudioStreamPlayer3D.new()
	_audio.name = "LeafStepAudio"
	_audio.bus = &"SFX"
	_audio.max_distance = 32.0
	_audio.volume_db = -6.0
	add_child(_audio)


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
		if _player == null:
			return

	if _player.global_position.distance_to(global_position) > radius:
		_tick = step_interval
		return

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

	var use_b := _next_b
	_next_b = not use_b
	var stream_name := "leaf_step_b" if use_b else "leaf_step_a"
	var fallback: AudioStream = STEP_B if use_b else STEP_A
	_audio.stream = AudioLibrary.resolve(stream_name, fallback)
	_audio.global_position = _player.global_position
	_audio.play()
