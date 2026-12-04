extends Node
## Third story batch smoke test: Rowan's goal, spoken words and district lore.
##
##   godot --headless --path . tests/story_batch3_smoke.tscn

var _failures: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	QuestLog.reset()
	WorldState.reset()
	Ledger.reset()

	_check_goal()
	_check_words()
	await _check_town()

	QuestLog.reset()
	WorldState.reset()
	Ledger.reset()
	if _failures.is_empty():
		print("STORY_BATCH3_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("STORY_BATCH3_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_goal() -> void:
	_check(RowansGoal.STAGES.size() == 4, "the goal has four acts")
	_check(RowansGoal.get_stage() == 0, "a fresh run begins with the house")
	QuestLog.set_flag(&"intro.fern_door")
	_check(RowansGoal.get_stage() == 1, "the knock starts the debt act")
	for id in [BossQuests.SEAMSTRESS_SPIDERS, BossQuests.THATCH_BEES]:
		QuestLog.start(id)
		QuestLog.complete(id)
	_check(RowansGoal.get_stage() == 2, "both boss errands advance the goal")
	Ledger.set_imbalance(10.0)
	DiscoveryLog.unlock(&"discovery.what_she_knows")
	_check(RowansGoal.get_stage() == 3, "a quiet account and the lesson reach the last act")
	_check(
		String(RowansGoal.get_text()).contains("walk out"),
		"the last act leaves the choice to leave open"
	)


func _check_words() -> void:
	_check(SpokenWords.PHRASES.size() == 5, "five safe words are approved")
	_check(SpokenWords.get_known().is_empty(), "no words are known at the start")
	_check(SpokenWords.teach(&"word.remember"), "a word can be taught")
	_check(not SpokenWords.teach(&"word.remember"), "a known word is not taught twice")
	_check(not SpokenWords.teach(&"word.not_real"), "an unapproved word is refused")
	_check(SpokenWords.get_known().size() == 1, "the taught word is listed")
	_check(SpokenWords.word_for(&"word.remember") == "Remember", "the word has a label")


func _check_town() -> void:
	var packed := load("res://scenes/town.tscn") as PackedScene
	if packed == null:
		_check(false, "the town scene loads")
		return
	var town := packed.instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame

	# The stone markers are MeshInstance3D children of Realm and are merged
	# into batches; the notes themselves survive and carry the word.
	var marrow := town.get_node_or_null("Realm/MarrowNameNote") as CaveNote
	_check(
		marrow != null and String(marrow.get("teaches_word")) == "word.remember",
		"the Marrow note teaches Remember"
	)

	for name in [
		"AngelMothNote", "StrawberryGroundNote", "RootClubNote",
		"BriarbankNotice", "KitNotice", "SpiderRefusalNote", "BakeryGirlNote",
	]:
		var note := town.get_node_or_null("Realm/%s" % name) as CaveNote
		_check(note != null, "%s is readable in the town" % name)
		if note != null:
			_check(note.lines.size() >= 2, "%s tells more than one line" % name)
			_check(_no_year(note.lines), "%s names no year" % name)
	town.free()


func _no_year(lines: PackedStringArray) -> bool:
	for line in lines:
		for year in ["1974", "1894", "1904", "1871", "1874"]:
			if line.contains(year):
				return false
	return true


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
