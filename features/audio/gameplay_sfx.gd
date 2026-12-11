class_name GameplaySfx
extends RefCounted
## Small, original one-shot sounds for voices, enemies and bosses.
##
## Voices are a discreet blip rather than speech: the lore is written text and
## a repeating syllable would become tiresome. Enemy and boss sounds play in
## the world through the existing `CombatAudio` helper, so they fade with
## distance like the hits and impacts already in the game.

const NPC_BLIP := preload("res://assets/audio/sfx/npc_blip.wav")
const ENEMY_ALERT := preload("res://assets/audio/sfx/enemy_alert.wav")
const BOSS_ROAR := preload("res://assets/audio/sfx/boss_roar.wav")


static func npc_blip() -> void:
	_play_ui(AudioLibrary.resolve("npc_blip", NPC_BLIP), -16.0)


static func enemy_alert(at: Vector3) -> void:
	CombatAudio.play_at(AudioLibrary.resolve("enemy_alert", ENEMY_ALERT), at, -8.0)


static func boss_roar(at: Vector3) -> void:
	CombatAudio.play_at(AudioLibrary.resolve("boss_roar", BOSS_ROAR), at, -4.0)


static func _play_ui(stream: AudioStream, db: float) -> void:
	if stream == null:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = db
	player.bus = &"UI"
	tree.current_scene.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
