extends Node
## Original synthesized gunshot, voice, enemy and boss sounds, and their wiring.

var _checks := 0
var _failures := 0

const SOUNDS: Array[String] = ["gunshot", "npc_blip", "enemy_alert", "boss_roar"]


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	for name_text in SOUNDS:
		var path := "res://assets/audio/sfx/%s.wav" % name_text
		_check(ResourceLoader.exists(path), "%s.wav exists" % name_text)
		var stream := load(path) as AudioStream
		_check(stream != null, "%s is a valid audio stream" % name_text)
		if stream != null:
			_check(stream.get_length() > 0.05, "%s has audible length" % name_text)

	GameplaySfx.npc_blip()
	GameplaySfx.enemy_alert(Vector3.ZERO)
	GameplaySfx.boss_roar(Vector3.ZERO)
	await get_tree().process_frame

	var flat_players := 0
	var three_d_players := 0
	for child in get_tree().current_scene.get_children():
		if child is AudioStreamPlayer and (child as AudioStreamPlayer).bus == &"UI":
			flat_players += 1
		if child is AudioStreamPlayer3D and (child as AudioStreamPlayer3D).bus == &"SFX":
			three_d_players += 1
	_check(flat_players >= 1, "NPC blip plays on the UI bus")
	_check(three_d_players >= 2, "enemy and boss sounds play in the world on SFX")

	# The test quits before the streams finish, so free the one-shot players.
	for child in get_tree().current_scene.get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			(child as Node).free()

	# Wiring: each producer calls the matching helper.
	var sources: Dictionary = {
		"res://features/player/player_ranged.gd": "_snd_gunshot",
		"res://features/dialogue/dialogue_window.gd": "GameplaySfx.npc_blip",
		"res://features/combat/enemy.gd": "GameplaySfx.enemy_alert",
		"res://features/npc/spider_mother_boss.gd": "GameplaySfx.boss_roar",
		"res://features/world/bee/flying_bee_boss.gd": "GameplaySfx.boss_roar",
	}
	for path in sources.keys():
		var file := FileAccess.open(path, FileAccess.READ)
		var text := file.get_as_text() as String if file != null else ""
		_check(text.contains(String(sources[path])), "%s uses its sound" % String(path).get_file())
	_finish()


func _finish() -> void:
	print("GAMEPLAY_SFX_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("GAMEPLAY_SFX_SMOKE_OK" if _failures == 0 else "GAMEPLAY_SFX_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
