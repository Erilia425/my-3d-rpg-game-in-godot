class_name WebTripwire
extends Area3D
## A tension line stretched across a tunnel. Touching it announces the ambush
## once; it never damages the player or blocks the route. Stage 1 uses it to
## teach the player to read spider behaviour before the real Trapdoor Spider
## arrives in stage 2.

@export var trigger_message: String = "A strand twangs. Something moves in the dark."
@export var flag_id: StringName = &""

var _triggered := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if _triggered or not body.is_in_group(&"player"):
		return
	_triggered = true
	Events.notification_requested.emit(trigger_message)
	if not flag_id.is_empty():
		QuestLog.set_flag(flag_id)


func is_triggered() -> bool:
	return _triggered
