class_name ChasmRecovery
extends Area3D
## A soft floor under a parkour section. Falling does not kill the player and
## does not lose progress: after a short beat they are put back on the near
## ledge, and the chasm can be retried. The lower ledge stays real geometry so
## the drop is visible; this area only sends them back up.

@export var return_position: Vector3 = Vector3.ZERO
@export var delay_seconds: float = 0.7

var _busy := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _busy or not body.is_in_group(&"player"):
		return
	_busy = true
	Events.notification_requested.emit("You land on the lower ledge and climb back.")
	await get_tree().create_timer(delay_seconds).timeout
	if not is_instance_valid(body):
		_busy = false
		return
	if body.has_method("teleport_to"):
		body.call("teleport_to", return_position)
	_busy = false


func is_busy() -> bool:
	return _busy
