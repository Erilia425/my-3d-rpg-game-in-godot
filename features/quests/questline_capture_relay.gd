class_name QuestlineCaptureRelay
extends Node
## Mirrors QuestlineDeathRelay for a shipped kill-or-capture objective.

@export var quest_id: StringName = &""
@export var objective_id: StringName = &""

func _ready() -> void:
	var enemy := get_parent()
	if enemy == null or not enemy.has_signal("capture_completed"):
		return
	enemy.capture_completed.connect(func() -> void:
		if not QuestLog.is_active(quest_id):
			return
		QuestlineExpansion.mark_objective(quest_id, objective_id)
	)
