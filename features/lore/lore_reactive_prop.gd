class_name LoreReactiveProp
extends Node
## Makes one existing prop follow a WorldState fact.
##
## A tiny helper, not a system: it is added as a child of the prop, reads the
## fact once on load, then listens for `town_state_changed`. Nothing is saved
## here — the fact itself is saved by `WorldState`.

var _target: Node3D
var _fact: StringName = &""


static func watch(target: Node3D, fact: StringName) -> void:
	if target == null or target.get_node_or_null("LoreReactiveProp") != null:
		return
	var watcher := LoreReactiveProp.new()
	watcher.name = "LoreReactiveProp"
	watcher._target = target
	watcher._fact = fact
	target.add_child(watcher)


func _ready() -> void:
	if not Events.town_state_changed.is_connected(_refresh):
		Events.town_state_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if is_instance_valid(_target):
		_target.visible = WorldState.get_fact(_fact, false)
