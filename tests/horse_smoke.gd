extends Node
## The horse mounts, speeds the player up through the player's own flag, and
## dismounts without losing the horse.

var _checks := 0
var _failed: Array[String] = []


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if ok:
		print("  PASS: %s" % label)
	else:
		_failed.append(label)
		push_error("FAIL: %s" % label)


func _ready() -> void:
	Game.set_state(Game.State.PLAYING)
	var root := Node3D.new()
	add_child(root)
	var player: PlayerController = (preload("res://features/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	var horse := RideableHorse.new()
	horse.position = Vector3(1, 0, 0)
	root.add_child(horse)
	await get_tree().process_frame

	_check(not player.is_mounted(), "the player starts on foot")
	_check(String(horse.get_interaction_text()).contains("Ride"), "the horse offers a ride")

	horse.interact(player)
	_check(player.is_mounted(), "interacting mounts the player")
	_check(horse.is_mounted(), "the horse knows it is ridden")
	_check(not (horse.get_node("HorseModel") as Node3D).visible, "the horse art is hidden while ridden")
	_check(horse.collision_layer == 0, "a ridden horse cannot be remounted by the ray")
	_check(PlayerController.MOUNT_SPEED_MULTIPLIER > 1.0, "riding is faster than walking")

	horse.dismount()
	_check(not player.is_mounted(), "dismounting frees the player")
	_check(not horse.is_mounted(), "the horse is free again")
	_check((horse.get_node("HorseModel") as Node3D).visible, "the horse art returns")
	_check(horse.collision_layer == 16, "the horse can be mounted again")
	root.queue_free()
	_finish()


func _finish() -> void:
	if _failed.is_empty():
		print("HORSE_SMOKE_OK (%d checks)" % _checks)
		get_tree().quit(0)
	else:
		push_error("HORSE_SMOKE_FAILED: %s" % ", ".join(_failed))
		get_tree().quit(1)
