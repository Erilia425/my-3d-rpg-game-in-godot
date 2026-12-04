class_name FernDoor
extends StaticBody3D
## The front door of the inherited house. On each of three nights Fern knocks;
## the player opens it with E, sees them on the step, and chooses an answer.
## Choices go through StoryConsequences, so reputation changes and the pie
## note in the kitchen reflect what the player said.

static var NIGHTS: Array[Dictionary] = [
	{
		"lines": PackedStringArray([
			"Dark already. I come anyway.",
			"Knock knock. That is how people say hello here. I learn.",
			"This house know you before. Now you stand inside. Strange yes?",
			"You want normal. I can tell. Wind say it all time.",
			"House got other idea. It keep you. It keep your debts.",
		]),
		"good": "Come in. You can wait here a while.",
		"bad": "You are not welcome here. Go away.",
	},
	{
		"lines": PackedStringArray([
			"I come back. You did not send the mist after me. Good.",
			"Bell says pie for this house. I can make it. She says no, her kitchen.",
			"I can wait outside. I am good at waiting.",
		]),
		"good": "Stay. We can decide together what happens here.",
		"bad": "I still want my life back. You are part of the problem.",
	},
	{
		"lines": PackedStringArray([
			"Third night. I keep coming because the house keeps calling.",
			"I am not the debt. I am what was left after one. That is different.",
			"If you want me gone, say it plain. I am better at plain.",
		]),
		"good": "Then stay plain, and stay here. I will listen.",
		"bad": "I do not want you here. That is plain enough.",
	},
]

@export var night_counter_id: StringName = &"intro.fern_nights"

var _night := 0
var _knocking := false
var _opened := false
var _spoken := false
var _panel: MeshInstance3D
var _fern: Sprite3D


func _ready() -> void:
	collision_layer = 17
	collision_mask = 0
	add_to_group(&"interactable")
	_night = mini(WorldState.get_counter(night_counter_id), NIGHTS.size())
	_build()
	if WorldState.get_fact(&"intro.fern_nights_done", false):
		queue_free()
		return
	if Game.pending_intro and _night == 0:
		_knocking = true
		Events.notification_requested.emit("Evening. Someone knocks at the door.")
	Events.rest_completed.connect(_on_rest)


func _build() -> void:
	var timber := TownParts.material(Color(0.28, 0.19, 0.12, 1), 0.93)
	_panel = TownParts.box(self, "DoorPanel", Vector3(0, 1.05, 0.03), Vector3(1.3, 2.1, 0.14), timber)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 2.2, 0.6)
	shape.shape = box
	shape.position.y = 1.1
	add_child(shape)

	_fern = Sprite3D.new()
	_fern.name = "FernOnDoorstep"
	_fern.texture = load("res://assets/from_2d/sprites/fern.png") as Texture2D
	_fern.position = Vector3(0, 0.92, -0.45)
	_fern.pixel_size = 0.021
	_fern.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_fern.alpha_cut = 1
	_fern.shaded = false
	_fern.double_sided = true
	_fern.scale = Vector3.ONE * 0.62
	_fern.visible = false
	add_child(_fern)


func get_interaction_text() -> String:
	if _spoken or WorldState.get_fact(&"intro.fern_nights_done", false):
		return "Leave the house"
	if _opened:
		return "Talk to Fern"
	if _knocking:
		return "Open the door"
	# No knock is active (for example after loading a save). This is still the
	# house's only way out, so the door must always offer the exit.
	return "Leave the house"


func interact(_interactor: Node) -> void:
	# This is the house's only door. Once the conversation is over, E leaves.
	if _spoken or WorldState.get_fact(&"intro.fern_nights_done", false):
		Game.exit_interior()
		return
	if not _knocking and not _opened:
		Game.exit_interior()
		return
	if not _opened:
		_opened = true
		if _panel != null:
			_panel.visible = false
		_fern.visible = true
	_speak()


func _speak() -> void:
	if _night >= NIGHTS.size():
		return
	var script: Dictionary = NIGHTS[_night]
	var lines: PackedStringArray = script["lines"]
	var choices: Array[Dictionary] = [
		{"text": String(script["good"]), "id": &"fern.welcome"},
		{"text": String(script["bad"]), "id": &"fern.reject"},
	]
	var windows := get_tree().get_nodes_in_group(&"dialogue_window")
	if windows.is_empty():
		# No HUD dialogue window: never trap the player behind a silent door.
		Game.exit_interior()
		return
	var window = windows[0]
	if not window.has_method("open_dialogue_with_choices"):
		Game.exit_interior()
		return
	window.call("open_dialogue_with_choices", "Fern", "At the door", lines, choices)
	if window.choice_selected.is_connected(_on_choice):
		window.choice_selected.disconnect(_on_choice)
	window.choice_selected.connect(_on_choice, CONNECT_ONE_SHOT)


func _on_choice(id: StringName) -> void:
	_spoken = true
	var good := id == &"fern.welcome"
	StoryConsequences.apply_choice(&"npc.fern", id, good)
	var next := _night + 1
	WorldState.set_counter(night_counter_id, next)
	if next >= NIGHTS.size():
		WorldState.set_fact(&"intro.fern_nights_done", true)
		Events.notification_requested.emit(
			"Fern stops coming at night. Now they wait on the street."
		)
		_knocking = false
	else:
		_knocking = false
		_opened = false
		# The door stays open with Fern on the step until the player leaves.


func _on_rest() -> void:
	if WorldState.get_fact(&"intro.fern_nights_done", false):
		return
	_night = mini(WorldState.get_counter(night_counter_id), NIGHTS.size())
	if _night >= NIGHTS.size():
		return
	_knocking = true
	_spoken = false
	_opened = false
	if _panel != null:
		_panel.visible = true
	_fern.visible = false
	Events.notification_requested.emit("Another knock comes in the dark.")
