class_name CemeteryDread
extends Area3D
## The ground around the graves is more afraid than the rest of the Hollow.
##
## While Rowan stands inside this volume the fog surge turns itself up: summons
## arrive sooner, the drain is faster, and what steps out of the mist is the
## Loose Shadow instead of a distant Tongue. Nothing is saved — the danger
## belongs to the place. Leaving the volume restores the normal surge.
##
## Placed by `TownRealm._cemetery_dread()`; it searches upward for the town's
## `FogSurge` sibling rather than hard-coding a node path.

var _fog: Node = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # player body only
	monitoring = true
	_fog = _find_fog()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _find_fog() -> Node:
	var node: Node = get_parent()
	while node != null:
		var fog := node.get_node_or_null("FogSurge")
		if fog != null:
			return fog
		node = node.get_parent()
	return null


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group(&"player") or _fog == null:
		return
	if _fog.has_method(&"set_local_danger"):
		_fog.call(&"set_local_danger", true)


func _on_body_exited(body: Node3D) -> void:
	if not body.is_in_group(&"player") or _fog == null:
		return
	if _fog.has_method(&"set_local_danger"):
		_fog.call(&"set_local_danger", false)


## True while this volume wants the mist to be dangerous. Read by tests and by
## the F3 overlay if it is ever added there.
func is_armed() -> bool:
	return _fog != null
