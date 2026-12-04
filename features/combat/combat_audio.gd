class_name CombatAudio
extends RefCounted
## One-shot combat sounds in the world, on the SFX bus.
##
## A static helper rather than a node: a hit can happen on any body, and the
## sound should outlive the projectile or corpse that caused it. The player is
## freed later by the stream's `finished` signal.

static func play_at(stream: AudioStream, at: Vector3, db: float = -4.0) -> void:
	if stream == null:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return

	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = db
	player.max_distance = 40.0
	player.bus = &"SFX"
	tree.current_scene.add_child(player)
	player.global_position = at
	player.finished.connect(player.queue_free)
	player.play()
