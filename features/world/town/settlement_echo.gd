extends Node3D
## A single harmless afterimage at the Old Settlement.
## It waits until Rowan has read The Margins, the dialogue has closed, and it is
## night. The saved WorldState fact keeps the moment from repeating.

const READ_FACT: StringName = &"horror.old_settlement.read_margins"
const SEEN_FACT: StringName = &"horror.old_settlement.room_echo_seen"
const GUST: AudioStream = preload("res://assets/audio/ambience/wind_gust.wav")

var _tick := 0.0
var _checking := false


func _process(delta: float) -> void:
	_tick += delta
	if _tick < 0.35 or _checking:
		return
	_tick = 0.0
	if not WorldState.get_fact(READ_FACT, false):
		return
	if WorldState.get_fact(SEEN_FACT, false):
		return
	var hour := WorldClock.get_hour()
	if hour >= 6.0 and hour < 20.0:
		return
	var player := get_tree().get_first_node_in_group(&"player") as PlayerController
	if player == null or player.is_ui_blocked():
		return
	if player.global_position.distance_to(global_position) > 10.0:
		return
	_checking = true
	_show_echo(player)


func _show_echo(player: PlayerController) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_checking = false
		return

	var forward := -camera.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.01:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var echo := Node3D.new()
	echo.name = "OneNightAfterimage"
	add_child(echo)
	echo.global_position = camera.global_position + forward * 3.8
	echo.global_position.y = player.global_position.y + 0.9
	echo.look_at(player.global_position, Vector3.UP)

	var silhouette := StandardMaterial3D.new()
	silhouette.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silhouette.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silhouette.albedo_color = Color(0.06, 0.08, 0.075, 0.78)
	var face := StandardMaterial3D.new()
	face.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	face.emission_enabled = true
	face.emission = Color(0.74, 0.83, 0.77, 1.0)
	face.emission_energy_multiplier = 0.7

	_add_shape(echo, "RememberedBody", CapsuleMesh.new(), Vector3(0, 0.0, 0), silhouette)
	_add_shape(echo, "RememberedHead", SphereMesh.new(), Vector3(0, 0.92, 0), silhouette)
	_add_shape(echo, "PaleEyes", SphereMesh.new(), Vector3(0, 1.0, -0.19), face, Vector3(0.14, 0.035, 0.025))
	var sound := AudioStreamPlayer3D.new()
	sound.name = "SettlementHush"
	sound.stream = AudioLibrary.resolve("wind_gust", GUST)
	sound.bus = &"Ambience"
	sound.volume_db = -24.0
	sound.max_distance = 18.0
	echo.add_child(sound)
	sound.play()

	echo.scale = Vector3(0.1, 0.1, 0.1)
	var tween := create_tween()
	tween.tween_property(echo, "scale", Vector3.ONE, 0.07)
	await get_tree().create_timer(0.42).timeout
	echo.queue_free()
	WorldState.set_fact(SEEN_FACT, true)
	Events.town_state_changed.emit()
	_checking = false


func _add_shape(
	parent: Node3D,
	shape_name: String,
	mesh: Mesh,
	position: Vector3,
	material: Material,
	size: Vector3 = Vector3.ONE
) -> void:
	var part := MeshInstance3D.new()
	part.name = shape_name
	part.mesh = mesh
	part.position = position
	part.scale = size
	part.material_override = material
	parent.add_child(part)
