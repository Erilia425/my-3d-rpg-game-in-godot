class_name QuestlineChoice
extends StaticBody3D
## Reuses `DialogueWindow.open_dialogue_with_choices`; no second dialogue system.

@export var quest_id: StringName = &""
@export var objective_id: StringName = &""
@export var title: String = "Decide"
@export_multiline var lines: PackedStringArray = PackedStringArray(["What will you do?"])
@export var choices: Array[Dictionary] = []
@export var choice_prefix: StringName = &""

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


func interact(interactor: Node) -> void:
	if not QuestLog.is_active(quest_id):
		return
	if QuestlineExpansion.objective_done(quest_id, objective_id):
		return
	var dialogue := _dialogue(interactor)
	if dialogue == null:
		Events.notification_requested.emit("No dialogue window.")
		return
	dialogue.choice_selected.connect(_on_choice.bind(choice_prefix), CONNECT_ONE_SHOT)
	dialogue.open_dialogue_with_choices(title, "", lines, choices)


func _dialogue(interactor: Node) -> DialogueWindow:
	if interactor != null:
		var player_dialogue := interactor.get_node_or_null("DialogueWindow") as DialogueWindow
		if player_dialogue != null:
			return player_dialogue
	var current := get_tree().current_scene
	if current != null:
		var hud := current.get_node_or_null("HUD") as CanvasLayer
		if hud != null:
			var hud_dialogue := hud.get_node_or_null("DialogueWindow") as DialogueWindow
			if hud_dialogue != null:
				return hud_dialogue
	return null


func _on_choice(choice_id: StringName, _prefix: StringName) -> void:
	if not QuestlineExpansion.mark_objective(quest_id, objective_id):
		Events.notification_requested.emit("Earlier steps come first.")
		return
	WorldState.set_fact(StringName("choice.%s.%s" % [quest_id, choice_id]), true)
	Events.town_state_changed.emit()
