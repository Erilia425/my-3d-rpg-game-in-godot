class_name QuestlineStep
extends StaticBody3D
## One inspectable, reusable objective. Source content is supplied per scene;
## `QuestLog` remains the only persistent progress store.

@export var quest_id: StringName = &""
@export var objective_id: StringName = &""
@export var title: String = "Investigate"
@export_multiline var lines: PackedStringArray = PackedStringArray(["You find something."])

func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.32
	shape.shape = sphere
	add_child(shape)


func get_interaction_text() -> String:
	if not QuestLog.is_active(quest_id):
		return ""
	if QuestlineExpansion.objective_done(quest_id, objective_id):
		return ""
	return title


func interact(_interactor: Node) -> void:
	if not QuestLog.is_active(quest_id):
		return
	if not QuestlineExpansion.mark_objective(quest_id, objective_id):
		Events.notification_requested.emit("Earlier steps come first.")
		return
	Events.dialogue_requested.emit(title, "", lines)
