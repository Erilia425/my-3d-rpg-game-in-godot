extends Node
## Existing mouse rotation + NPC following checks; no new canonical NPC is added.

var _checks := 0
var _failures := 0

func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)
	else:
		print("PASS: " + label_text)


func _ready() -> void:
	await get_tree().process_frame

	var player_packed := load("res://features/player/player.tscn") as PackedScene
	if player_packed == null:
		_check(false, "player scene")
		_finish()
		return
	var player := player_packed.instantiate() as PlayerController
	add_child(player)
	await get_tree().process_frame
	Game.state = Game.State.PLAYING
	player._ui_blocked = false

	var head := player.find_child("Head", true, false) as Node3D
	_check(head != null, "mouse-look head")
	var rotation_before := player.rotation.y
	var pitch_before := player._pitch
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(36.0, 18.0)
	player._unhandled_input(motion)
	_check(absf(player.rotation.y - rotation_before) > 0.001, "mouse horizontal motion turns player")
	_check(absf(player._pitch - pitch_before) > 0.001, "mouse vertical motion changes pitch")
	_check(absf(head.rotation.x - player._pitch) < 0.001 if head != null else false, "head pitch follows mouse")
	_check(absf(player._pitch) <= player.max_pitch_degrees * PI / 180.0 + 0.001, "mouse pitch remains clamped")

	# Existing independent NPC-follow proof, not a new mouse-target invention.
	var mister := StuffedRabbit.new()
	mister.name = "MisterRabbitMouseFollowCheck"
	mister.position = Vector3(0.0, 0.0, 0.0)
	add_child(mister)
	await get_tree().process_frame
	player.position = Vector3(0.0, 0.0, -1.0)
	mister.rotation.y = PI * 0.5
	mister._face(player, 1.0)
	_check(absf(mister.rotation.y) < 0.001, "NPC can turn toward nearby player")

	player.free()
	mister.free()
	_finish()


func _finish() -> void:
	print("MOUSE_FOLLOW_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("MOUSE_FOLLOW_SMOKE_OK" if _failures == 0 else "MOUSE_FOLLOW_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
