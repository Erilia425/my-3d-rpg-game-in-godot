class_name FinalEndingGate
extends StaticBody3D
## A return-to-final-choice gate in the Spider Mother's lair. The choice itself
## was already made in `SpiderMotherBoss`; this opens a read-only ending view.

const FINAL_ENDING_SCENE := "res://scenes/final_ending.tscn"
const FINAL_ENDING_FLAG := &"final_ending.reached"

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
	if not CaveHunt.is_finished():
		return ""
	return "Read the Final Choice"


func interact(_interactor: Node) -> void:
	if not CaveHunt.is_finished():
		return
	QuestLog.set_flag(FINAL_ENDING_FLAG)
	# Leave the playing state before the scene change. Otherwise the scene-change
	# autosave records the read-only ending screen as if it were a place, and
	# Continue later reopens the ending instead of the game.
	Game.set_state(Game.State.MAIN_MENU)
	SceneRouter.goto_scene(FINAL_ENDING_SCENE)
