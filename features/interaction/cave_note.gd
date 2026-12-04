class_name CaveNote
extends StaticBody3D
## A readable note in the Web Below. Same contract as the house note: join the
## interactable group, show a prompt, and speak lines through the dialogue
## window. The writing is exported so one script serves every note in the cave.

@export var note_title: String = "Old note"
@export var note_role: String = "Found in the cave"
@export_multiline var lines: PackedStringArray = PackedStringArray(["The ink has nearly gone."])
## Optional WorldState fact set the first time this note is read. Used by the
## liminal crossings: reading the rule is the keyboard/mouse equivalent of a
## spoken command, so no voice system is required.
@export var sets_fact: StringName = &""
## Optional spoken word taught by this note. Uses `SpokenWords`, so the voice
## layer stays optional and the keyboard/mouse equivalent is reading the note.
@export var teaches_word: StringName = &""
## Paper lying flat on a surface instead of the default upright note mesh.
@export var flat_paper: bool = false
## Lore entry this note reveals. The player keeps the discovery in the archive.
@export var lore_entry: StringName = &""


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	add_to_group(&"interactable")

	var paper := TownParts.material(Color(0.76, 0.7, 0.55, 1), 0.98)
	if flat_paper:
		TownParts.box(self, "Paper", Vector3.ZERO, Vector3(0.42, 0.012, 0.32), paper)
	else:
		TownParts.box(self, "Paper", Vector3.ZERO, Vector3(0.3, 0.025, 0.22), paper)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.24
	shape.shape = sphere
	add_child(shape)


func get_interaction_text() -> String:
	return "Read %s" % note_title.to_lower()


func interact(_interactor: Node) -> void:
	if not sets_fact.is_empty() and not WorldState.get_fact(sets_fact, false):
		WorldState.set_fact(sets_fact, true)
		Events.town_state_changed.emit()
	if not teaches_word.is_empty():
		SpokenWords.teach(teaches_word)
	if not lore_entry.is_empty():
		LoreDatabase.discover(lore_entry)
	Events.dialogue_requested.emit(note_title, note_role, lines)
