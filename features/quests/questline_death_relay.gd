class_name QuestlineDeathRelay
extends Node
## Adds quest progress to a shipped enemy without rewriting that enemy.

@export var quest_id: StringName = &""
@export var objective_id: StringName = &""

func _ready() -> void:
	var health: HealthComponent = null
	var parent_node := get_parent()
	if parent_node != null and parent_node.has_method(&"get_health_component"):
		health = parent_node.call(&"get_health_component") as HealthComponent
	if health == null and parent_node != null:
		health = parent_node.get_node_or_null("HealthComponent") as HealthComponent
	if health != null:
		health.died.connect(_on_died)


func _on_died() -> void:
	if QuestLog.is_active(quest_id):
		QuestlineExpansion.mark_objective(quest_id, objective_id)
