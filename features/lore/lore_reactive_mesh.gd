extends MeshInstance3D
## A mesh shown only when a WorldState fact is true.
## Used for small story changes in interiors; no new save data.

@export var fact: StringName = &""


func _ready() -> void:
	if not Events.town_state_changed.is_connected(_refresh):
		Events.town_state_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = WorldState.get_fact(fact, false)
