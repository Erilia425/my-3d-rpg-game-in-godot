extends Node
## Verifies that all ten quest givers have lore in the game, not just a quest.
## Checks the data profiles, the town hub dialogue and notes, and the personal
## note inside each of the ten adventure scenes. No content is created here.

const NAMES: Array[String] = [
	"Veteran", "Shopkeeper", "Mage", "Miner", "Noble",
	"Traveler", "Hunter", "Merchant", "Priest", "Oren Vale", "Mara Vale",
]

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)
	else:
		print("PASS: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	_check_profiles()
	await _check_hub()
	await _check_adventures()
	print("QUEST_GIVER_LORE_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("QUEST_GIVER_LORE_OK" if _failures == 0 else "QUEST_GIVER_LORE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)


func _check_profiles() -> void:
	for name_text in NAMES:
		var profile := QuestGiverLore.profile(name_text)
		_check(not profile.is_empty(), "%s has a lore profile" % name_text)
		_check(
			QuestGiverLore.greetings(name_text, "fallback").size() >= 3,
			"%s has ordinary-day dialogue" % name_text
		)
		_check(
			QuestGiverLore.role_for(name_text) != "Quest giver",
			"%s has a role beyond 'Quest giver'" % name_text
		)
		_check(not QuestGiverLore.note_lines(name_text).is_empty(), "%s has a readable note" % name_text)


func _check_hub() -> void:
	var town := (load("res://scenes/town.tscn") as PackedScene).instantiate()
	add_child(town)
	await get_tree().process_frame
	await get_tree().process_frame

	var hub := town.get_node_or_null("QuestlineHub")
	_check(hub != null, "town holds the questline hub")
	if hub == null:
		town.queue_free()
		await get_tree().process_frame
		return

	var givers := 0
	var notes := 0
	var enriched := 0
	var named_roles := 0
	for child in hub.get_children():
		if child is CaveNote and String(child.name).begins_with("GiverLoreNote_"):
			notes += 1
		elif child is Npc:
			givers += 1
			if (child as Npc).greeting_lines.size() >= 3:
				enriched += 1
			if (child as Npc).role != "Quest giver":
				named_roles += 1

	_check(notes == NAMES.size(), "hub has one lore note per giver (found %d)" % notes)
	_check(givers == QuestlineExpansion.QUESTLINE_DEFS.size() - 1, "hub has one fewer giver: Oren is world-placed (found %d)" % givers)
	_check(enriched == givers, "every hub giver has ordinary-day dialogue (%d of %d)" % [enriched, givers])
	_check(named_roles == givers, "every hub giver has a personal role (%d of %d)" % [named_roles, givers])

	# The private reveal must be attached to the turn-in, not spoken immediately.
	var veteran: Npc = null
	for child in hub.get_children():
		if child is Npc and String((child as Npc).npc_name) == "Veteran":
			veteran = child as Npc
			break
	if veteran != null:
		var revealed := false
		for entry in veteran.extra_quests:
			for line in entry.get("turn_in_lines", PackedStringArray()):
				if String(line).contains("I remember every name"):
					revealed = true
		_check(revealed, "the Veteran's private reveal waits until turn-in")

	town.queue_free()
	await get_tree().process_frame


func _check_adventures() -> void:
	for definition in QuestlineExpansion.QUESTLINE_DEFS:
		var id := StringName(definition.get("id", &""))
		var path := String(definition.get("scene", ""))
		if not ResourceLoader.exists(path):
			_check(false, "%s scene exists" % id)
			continue
		var room := (load(path) as PackedScene).instantiate()
		add_child(room)
		await get_tree().process_frame
		var note := _find_note(room)
		_check(note != null, "%s holds a giver lore note" % id)
		if note != null:
			_check(
				not (note as CaveNote).lines.is_empty(),
				"%s lore note has text" % id
			)
		room.queue_free()
		await get_tree().process_frame


func _find_note(root: Node) -> Node:
	for child in root.get_children():
		if child.name == "GiverLoreNote":
			return child
		var found := _find_note(child)
		if found != null:
			return found
	return null
