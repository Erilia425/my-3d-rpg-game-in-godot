class_name RowanMailbox
extends StaticBody3D
## The post box at Rowan's cottage gate.
##
## Press **E** and the box reads the town's memory back to the player: the
## house's own line from `RowansGoal`, a thank-you from whoever trusts Rowan
## most, a cold line from whoever remembers being refused, Silas Graye's warning
## once the Ledger turns Thin, a reminder when a notice-board errand lapsed, and
## a closing word on the whole village's mood.
##
## It is a **reader, not a keeper**: every line is derived from facts the game
## already records (`WorldState`, `QuestLog`, `Ledger`, `RowansGoal`), so nothing
## new is saved, no autoload is added, and a reload cannot change what the post
## says. That is the same rule the market's reactions follow. See AGENTS.md 4.6.
##
## The visual is built in code, like the memory stone and the teeth basket, so
## the shipped scene stays a single body with a collider.

## Longest note list the dialogue window should have to show. The mood line is
## always appended, so this caps the interesting notes above it.
const MAX_NOTES := 5


func _ready() -> void:
	collision_layer = 17 # world + interactable, matching the well
	collision_mask = 0
	add_to_group(&"interactable")
	_build_post()


func get_interaction_text() -> String:
	return "Check the post"


func interact(_interactor: Node) -> void:
	Events.dialogue_requested.emit("Post for Rowan", "Letters", _build_notes())


# --- what the post says ----------------------------------------------------


func _build_notes() -> PackedStringArray:
	var notes := PackedStringArray()

	# The house's own line: whatever Rowan's goal has become. A letter from the
	# place he is trying to leave a debt-free man.
	if QuestLog.has_flag(&"intro.fern_door"):
		notes.append(
			"A folded slip, in the house's own hand: \"%s.\"" % RowansGoal.get_title()
		)

	# Whoever trusts him most writes first, and names the deed they remember.
	var friend := _extreme_person(1)
	if friend != &"" and WorldState.get_trust(friend) >= 2:
		notes.append(
			"%s left you a note: %s"
			% [_person_name(friend), _warm_line(WorldState.get_last_deed(friend))]
		)

	# Whoever remembers being refused writes in fewer words.
	var slighted := _extreme_person(-1)
	if slighted != &"" and WorldState.get_trust(slighted) <= -2:
		notes.append(
			"One letter is unsigned. %s has not forgiven you, and says so plainly."
			% _person_name(slighted)
		)

	# The Ledger speaks through Silas Graye, the Debt Enforcer, once it is thin.
	var tier := Ledger.get_escalation()
	if tier >= 1:
		notes.append("Silas Graye writes, in careful script: %s" % _ledger_line(tier))

	# A lapsed errand leaves its mark here too, not only on the board.
	if WorldState.get_fact(&"fact.bounty.ignored"):
		notes.append(
			"A torn corner of a notice: the board's errands went unanswered too "
			+ "long, and someone upstream of you noticed."
		)

	# The closing word: the Hollow's mood, every time, so the post is never empty.
	# Reserve the last slot for it before trimming the notes above.
	if notes.size() > MAX_NOTES - 1:
		notes = notes.slice(0, MAX_NOTES - 1)
	notes.append(_mood_line())
	return notes


## The villager with the highest (`direction > 0`) or lowest trust, or `&""` when
## the town remembers nobody yet.
func _extreme_person(direction: int) -> StringName:
	var chosen := &""
	var chosen_trust := 0
	for entry: Dictionary in WorldState.get_people():
		var trust: int = int(entry["trust"])
		if chosen == &"" or (direction > 0 and trust > chosen_trust) \
				or (direction < 0 and trust < chosen_trust):
			chosen = StringName(entry["id"])
			chosen_trust = trust
	return chosen


func _warm_line(deed: StringName) -> String:
	match deed:
		WorldState.DEED_HELPED:
			return "the errand was worth the walk."
		WorldState.DEED_RETURNED:
			return "returning it mattered more than you know."
		WorldState.DEED_STOLE:
			return "we will not speak of it again, but I have not forgotten."
		_:
			return "it was a kindness."


func _ledger_line(tier: int) -> String:
	match tier:
		1:
			return "the Ledger reads Thin. Pay what can be paid before it thickens."
		2:
			return "the Ledger is Watched. The Tongues are bolder; borrow nothing you cannot hold."
		_:
			return "the Ledger is full. It answers whether you ask or not."


func _mood_line() -> String:
	var mood := WorldState.get_mood()
	if mood >= 10:
		return "The square is loud with talk. The Hollow is doing well, and it says so."
	if mood >= 3:
		return "Someone chalked a tally by the gate: the week has been kind."
	if mood <= -10:
		return "No chalk, no tally. The village keeps its grief to itself."
	if mood <= -3:
		return "A neighbour's note: the Hollow is uneasy. Walk gently."
	return "The box is quiet. The Hollow has no strong word about you yet."


## `npc.auntie_bell` -> `Auntie Bell`.
func _person_name(person_id: StringName) -> String:
	var raw := String(person_id).replace("npc.", "").replace("_", " ").strip_edges()
	var out := PackedStringArray()
	for part: String in raw.split(" ", false):
		out.append(part.substr(0, 1).to_upper() + part.substr(1))
	return " ".join(out) if not out.is_empty() else String(person_id)


# --- the post itself -------------------------------------------------------


func _build_post() -> void:
	var wood := _mat(Color(0.36, 0.24, 0.14))
	var metal := _mat(Color(0.33, 0.35, 0.38))
	var paint := _mat(Color(0.62, 0.24, 0.22))

	_cylinder("Post", Vector3(0, 0.6, 0), 0.07, 1.2, wood)
	_box("Body", Vector3(0, 1.5, 0), Vector3(0.44, 0.5, 0.62), metal)
	_box("Lid", Vector3(0, 1.8, 0), Vector3(0.52, 0.14, 0.7), metal)
	_box("FlagPole", Vector3(0.26, 1.7, 0), Vector3(0.03, 0.44, 0.03), metal)
	_box("Flag", Vector3(0.37, 1.86, 0), Vector3(0.18, 0.13, 0.02), paint)
	_box("Slot", Vector3(0, 1.62, 0.32), Vector3(0.28, 0.03, 0.02), wood)

	# A small plaque so the post is found by reading, not by an arrow on a screen.
	var plate := Label3D.new()
	plate.name = "Plate"
	plate.text = "Post"
	plate.position = Vector3(0, 1.5, 0.33)
	plate.font_size = 28
	plate.pixel_size = 0.0032
	plate.modulate = Color(0.96, 0.92, 0.8, 1)
	plate.outline_size = 10
	plate.outline_modulate = Color(0.14, 0.1, 0.06, 1)
	add_child(plate)

	# A low warm light keeps the post findable at dusk (the guiding-lights rule).
	var light := OmniLight3D.new()
	light.name = "PostLight"
	light.light_color = Color(1.0, 0.84, 0.56, 1)
	light.light_energy = 0.5
	light.omni_range = 4.0
	light.position = Vector3(0, 1.7, 0)
	light.shadow_enabled = false
	add_child(light)


func _mat(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	return material


func _box(node_name: String, at: Vector3, size: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)
	return instance


func _cylinder(node_name: String, at: Vector3, radius: float, height: float, material: StandardMaterial3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)
	return instance