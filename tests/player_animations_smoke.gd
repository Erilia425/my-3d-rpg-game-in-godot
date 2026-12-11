extends Node
## Locomotion, swing and gun-shot animation clips are all present and usable.

var _checks := 0
var _failures := 0

const CLIPS: Array[StringName] = [&"idle", &"walk", &"run", &"jump", &"attack", &"shoot"]


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	var packed := load("res://features/player/player.tscn") as PackedScene
	_check(packed != null, "player scene loads")
	if packed == null:
		_finish()
		return
	var player := packed.instantiate() as PlayerController
	_check(player != null, "player is a PlayerController")
	if player == null:
		_finish()
		return
	add_child(player)
	await get_tree().process_frame

	var anim := player.get_node_or_null("%AnimationPlayer") as AnimationPlayer
	_check(anim != null, "player has an AnimationPlayer")
	if anim == null:
		_finish()
		return
	var library := anim.get_animation_library(&"")
	_check(library != null, "player has a default animation library")
	if library == null:
		_finish()
		return
	for clip_id in CLIPS:
		var clip := library.get_animation(clip_id)
		_check(clip != null, "%s clip exists" % String(clip_id))
		if clip != null:
			_check(clip.length > 0.0, "%s has a duration" % String(clip_id))
			_check(clip.get_track_count() > 0, "%s animates the body" % String(clip_id))

	player.play_shoot_animation()
	await get_tree().process_frame
	_check(anim.current_animation == &"shoot", "play_shoot_animation starts the gun clip")
	_check(player.is_attack_locked(), "the shot locks locomotion briefly")

	# Gun fire calls the shot clip.
	var source := FileAccess.open("res://features/player/player_ranged.gd", FileAccess.READ)
	var text := source.get_as_text() as String if source != null else ""
	_check(text.contains("play_shoot_animation()"), "firing a gun triggers the shot clip")
	_finish()


func _finish() -> void:
	print("PLAYER_ANIMATIONS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("PLAYER_ANIMATIONS_SMOKE_OK" if _failures == 0 else "PLAYER_ANIMATIONS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
