extends Node3D
## Finds an interactable object in front of the active camera.
##
## The ray starts at this node (placed at the player's head) and travels along
## the active camera's forward direction. This keeps interaction range
## consistent in both first and third person.

@export var interaction_distance: float = 3.0
@export var collision_mask: int = 17 # Layer 1 (world) + layer 5 (interactable)
@export var check_interval: float = 0.1

var _current_target: Node = null
var _current_prompt := ""
var _time_until_check := 0.0


## Suspends the ray while the player is seated, so the chair they sit on does
## not keep offering "Sit" and props behind it are not picked up.
func set_paused(paused: bool) -> void:
	set_physics_process(not paused)
	if paused:
		_clear_target()


func _physics_process(delta: float) -> void:
	if Game.state != Game.State.PLAYING:
		_clear_target()
		return

	_time_until_check -= delta
	if _time_until_check > 0.0:
		return

	_time_until_check = check_interval
	_refresh_target()


func interact() -> bool:
	if Game.state != Game.State.PLAYING:
		return false
	if not is_instance_valid(_current_target):
		return false
	if not _current_target.has_method("interact"):
		return false

	_current_target.interact(owner)
	_refresh_target()
	return true


## The second verb: what the `block` action does to the thing being looked at.
##
## Deliberately optional. A target that does not implement
## `secondary_interact()` simply has no second verb and the press falls through
## to whoever else wanted it (a boss fight, for example), so adding this method
## here cannot take an input away from an existing system.
func secondary_interact() -> bool:
	if Game.state != Game.State.PLAYING:
		return false
	if not is_instance_valid(_current_target):
		return false
	if not _current_target.has_method("secondary_interact"):
		return false

	var handled := bool(_current_target.call("secondary_interact", owner))
	_refresh_target()
	return handled


## True when the looked-at thing advertises a second verb. `PlayerRanged` asks
## this before firing, so a bow never steals right-click from an NPC refusal or
## a kneeling boss.
func has_secondary_action() -> bool:
	if not is_instance_valid(_current_target):
		return false
	if not _current_target.has_method("get_secondary_interaction_text"):
		return false
	if not _current_target.has_method("secondary_interact"):
		return false
	return not String(_current_target.call("get_secondary_interaction_text")).is_empty()


func _refresh_target() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_clear_target()
		return

	var origin := global_position
	var direction := -camera.global_basis.z
	var end := origin + direction * interaction_distance

	var query := PhysicsRayQueryParameters3D.create(origin, end, collision_mask)
	var body := owner as CollisionObject3D
	if body != null:
		query.exclude = [body.get_rid()]

	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		_clear_target()
		return

	var collider := result.get("collider") as Node
	if collider == null or not collider.is_in_group("interactable"):
		_clear_target()
		return
	if not collider.has_method("get_interaction_text") or not collider.has_method("interact"):
		_clear_target()
		return

	var prompt := String(collider.get_interaction_text())
	if prompt.is_empty():
		_clear_target()
		return

	var second := _secondary_hint(collider)
	if not second.is_empty():
		prompt = "%s  ·  %s" % [prompt, second]

	_set_target(collider, prompt)


## Reads the optional second verb off the target and names the key that fires it.
## The key name comes from the Input Map, so a rebound button is described
## correctly instead of the prompt saying "right click" forever.
func _secondary_hint(target: Node) -> String:
	if not target.has_method("get_secondary_interaction_text"):
		return ""
	var text := String(target.call("get_secondary_interaction_text"))
	if text.is_empty():
		return ""
	return "[%s] %s" % [_secondary_key_label(), text]


func _secondary_key_label() -> String:
	for event: Variant in InputMap.action_get_events(&"block"):
		if event is InputEventMouseButton:
			var button := (event as InputEventMouseButton).button_index
			match button:
				MOUSE_BUTTON_LEFT:
					return "Left Click"
				MOUSE_BUTTON_RIGHT:
					return "Right Click"
				MOUSE_BUTTON_MIDDLE:
					return "Middle Click"
			return "Mouse %d" % button
		if event is InputEventKey:
			var key := event as InputEventKey
			var code := key.physical_keycode
			if code == 0:
				code = key.keycode
			return OS.get_keycode_string(code)
	return "?"


func _set_target(target: Node, prompt: String) -> void:
	if target == _current_target and prompt == _current_prompt:
		return

	_current_target = target
	_current_prompt = prompt
	Events.interaction_prompt_changed.emit(prompt)


func _clear_target() -> void:
	_set_target(null, "")


func _exit_tree() -> void:
	if _current_target != null:
		Events.interaction_prompt_changed.emit("")
