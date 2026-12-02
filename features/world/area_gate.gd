class_name AreaGate
extends Area3D
## A doorway that carries the player to another scene when they walk through.
##
## Arming rule: a gate ignores bodies until the player has been outside it at
## least once. That way arriving inside a gate (or spawning at the scene start
## inside one) never bounces the player straight back.
##
## The gate only asks `Game` to travel; `Game` owns the state carry-over and the
## fade. See AGENTS.md sections 6 and 7.

@export_file("*.tscn") var target_scene: String = ""
## Where the player appears in the target scene. Ignored when `use_target_position`
## is false, in which case the target scene's own spawn is kept.
@export var target_position: Vector3 = Vector3.ZERO
@export var use_target_position: bool = true

## Interiors remember the doorstep instead of using `target_position`: the gate
## records where the player came from and the interior's own exit brings them
## back. Target scenes reached this way keep their authored spawn.
@export var interior: bool = false
## A gate only re-arms once the player is this far away. Just stepping outside
## the collision box is not enough: an interior return puts the player a metre
## or two away, and the old rule sent them straight back through the door.
@export var arm_radius: float = 4.0

var _armed := false
var _travelling := false
var _player: Node3D
var _tick := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	# Arm when the player starts well clear of the gate. Merely not overlapping
	# is not enough after returning from an interior.
	await get_tree().physics_frame
	_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player != null and _clear_of_player():
		_armed = true
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if _armed or _travelling:
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		return
	_tick += delta
	if _tick < 0.2:
		return
	_tick = 0.0
	if _clear_of_player():
		_armed = true


func _clear_of_player() -> bool:
	if not is_instance_valid(_player):
		return false
	var flat := _player.global_position - global_position
	flat.y = 0.0
	return flat.length() > arm_radius


func is_armed() -> bool:
	return _armed


func _on_body_exited(_body: Node3D) -> void:
	# Arming is distance-based now (`_physics_process`), so walking one step out
	# of a door after a return cannot immediately fire it again.
	pass


func _on_body_entered(body: Node3D) -> void:
	if not _armed or _travelling:
		return
	if not body.is_in_group("player"):
		return

	if target_scene.is_empty() or not ResourceLoader.exists(target_scene):
		push_warning("AreaGate %s: target scene is missing: '%s'" % [name, target_scene])
		return

	_armed = false
	_travelling = true

	if interior:
		var away := _away_direction(body)
		var back := _return_point(body, away)
		Game.enter_interior(target_scene, back, atan2(-away.x, -away.z))
		return

	if use_target_position:
		Game.travel_to(target_scene, target_position)
	else:
		Game.travel_to(target_scene)


## Horizontal direction from the gate centre towards the approaching player.
func _away_direction(body: Node3D) -> Vector3:
	var away := body.global_position - global_position
	away.y = 0.0
	if away.length() < 0.05:
		# Degenerate case: use the player's backward direction, which points out
		# of a door they are walking into.
		away = body.global_transform.basis.z
	return away.normalized()


## A point one step back along the player's approach, so the return trip does
## not drop them straight back into this trigger volume.
func _return_point(body: Node3D, away: Vector3) -> Vector3:
	away *= 1.8
	return Vector3(global_position.x + away.x, body.global_position.y, global_position.z + away.z)
