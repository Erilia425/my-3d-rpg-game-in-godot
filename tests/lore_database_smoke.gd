extends Node
## Stage 1 narrative system smoke test.
##
##   godot --headless --path . tests/lore_database_smoke.tscn

var _failures: PackedStringArray = []
var _saved_discoveries: Dictionary = {}
var _mark_hidden := false


func _ready() -> void:
	await get_tree().process_frame
	QuestLog.reset()
	LoreDatabase.reset()

	_check_definitions()
	_check_discovery()
	_check_mystery_quest()
	_check_save_round_trip()
	_check_ending_stays_open()
	_check_world_reactions()
	_check_world_notes()
	await _check_archive_ui()
	_check_timeline()
	_check_other_worlds()

	QuestLog.reset()
	LoreDatabase.reset()
	if _failures.is_empty():
		print("LORE_DATABASE_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("LORE_DATABASE_SMOKE_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)


func _check_definitions() -> void:
	_check(LoreDatabase.has_entry(&"lore.first_child.ledger_fragment"), "the ledger fragment is defined")
	_check(LoreDatabase.has_entry(&"lore.first_child.delay_protocol"), "the protocol is defined")
	var entry := LoreDatabase.get_entry(&"lore.first_child.first_correction")
	_check(
		String(entry.get("reliability", "")) == "contradictory",
		"the conflicting record is marked contradictory"
	)
	_check(
		String(entry.get("status", "")) != "",
		"author status is stored but not shown to the player"
	)
	var mystery := LoreDatabase.get_mystery(&"mystery.first_child")
	_check(not mystery.is_empty(), "the First Child mystery is defined")
	_check(
		(mystery.get("entry_ids", []) as Array).size() == 5,
		"the mystery has five possible clues"
	)
	_check(
		int(mystery.get("resolves_at", 0)) == 5,
		"the mystery resolves at the protocol"
	)


func _check_discovery() -> void:
	_check(LoreDatabase.discover(&"lore.first_child.ledger_fragment"), "a note can reveal an entry")
	_check(not LoreDatabase.discover(&"lore.first_child.ledger_fragment"), "an entry is discovered once")
	_check(
		QuestLog.has_flag(&"lore.first_child.ledger_fragment"),
		"discovery also sets a QuestLog flag for reactions"
	)
	_check(
		LoreDatabase.get_clues(&"mystery.first_child").size() == 1,
		"one discovered entry is one clue"
	)
	_check(
		QuestLog.get_summary(QuestLog.FIRST_CHILD).contains("account nobody closed"),
		"the quest summary follows the first clue"
	)
	for id in [
		&"lore.first_child.bone_accountants",
		&"lore.first_child.first_correction",
		&"lore.first_child.margins",
	]:
		LoreDatabase.discover(id)
	_check(
		LoreDatabase.get_mystery_progress(&"mystery.first_child") == 4,
		"four clues are counted"
	)
	_check(not LoreDatabase.is_mystery_complete(&"mystery.first_child"), "four clues are not enough")
	_check(not LoreDatabase.is_discovered(&"not.a.lore.entry"), "an unknown id is not discovered")


func _check_mystery_quest() -> void:
	var id := QuestLog.FIRST_CHILD
	_check(QuestLog.is_active(id), "the first clue starts the investigation")
	LoreDatabase.discover(&"lore.first_child.first_correction")
	LoreDatabase.discover(&"lore.first_child.margins")
	_check(
		QuestLog.get_summary(id).contains("Margins"),
		"the summary changes after three clues"
	)
	_check(not QuestLog.is_completed(id), "four clues do not finish the quest")
	_check(not WorldState.has_outcome(id), "no ending is recorded early")

	LoreDatabase.discover(&"lore.first_child.delay_protocol")
	_check(QuestLog.is_completed(id), "the final clue completes the quest")
	_check(
		WorldState.is_outcome(id, &"protocol_read"),
		"the ending is recorded once in WorldState"
	)
	var resolution := String(
		LoreDatabase.get_mystery(&"mystery.first_child").get("resolution", "")
	)
	_check(resolution.contains("open"), "the written resolution keeps the final question open")


func _check_save_round_trip() -> void:
	var blob := LoreDatabase.save_data()
	_saved_discoveries = blob.duplicate(true)
	LoreDatabase.reset()
	_check(LoreDatabase.get_discovered().is_empty(), "reset clears discoveries")
	LoreDatabase.load_data(blob)
	_check(
		LoreDatabase.is_discovered(&"lore.first_child.ledger_fragment"),
		"discoveries survive a save round trip"
	)

	var save := SaveManager.build_save_dict({}, {})
	_check(save.get("world", {}).has("lore"), "the save carries a lore block")
	LoreDatabase.reset()
	SaveManager.apply_save(save)
	_check(
		LoreDatabase.get_mystery_progress(&"mystery.first_child") == 5,
		"clues survive a full save and load (5)"
	)


func _check_ending_stays_open() -> void:
	LoreDatabase.discover(&"lore.first_child.delay_protocol")
	_check(LoreDatabase.is_mystery_complete(&"mystery.first_child"), "the final clue resolves the chain")
	var text := String(LoreDatabase.get_entry(&"lore.first_child.delay_protocol").get("text", ""))
	_check(text.contains("DESIGNATION ASSIGNED: FERN"), "the protocol names Fern")
	_check(
		text.contains("not written here"),
		"the mystery's last question stays unanswered"
	)


func _check_world_reactions() -> void:
	_check(
		LoreWorldReactions.crossed_name_out(),
		"finding the ledger crosses out the old settlement name"
	)
	_check(
		LoreWorldReactions.silk_mark_visible(),
		"resolving the quest leaves a silk mark in the keeper's office"
	)
	var keeper := load("res://features/world/interiors/rooms/keeper_office.tscn") as PackedScene
	var room := keeper.instantiate() as Node3D
	add_child(room)
	await get_tree().process_frame
	var mark := room.get_node_or_null("SilkMark") as MeshInstance3D
	_check(mark != null, "the silk mark is built in the Keeper's Office")
	if mark != null:
		_check(mark.visible, "the silk mark reads the resolved fact on load")
	room.free()

	WorldState.clear_fact(LoreWorldReactions.RESOLVED_FACT)
	_mark_hidden = true
	var room2 := keeper.instantiate() as Node3D
	add_child(room2)
	await get_tree().process_frame
	var hidden := room2.get_node_or_null("SilkMark") as MeshInstance3D
	_check(hidden != null and not hidden.visible, "without the resolution the mark is hidden")
	room2.free()
	WorldState.set_fact(LoreWorldReactions.RESOLVED_FACT, true)


func _check_world_notes() -> void:
	var keeper := load("res://features/world/interiors/rooms/keeper_office.tscn") as PackedScene
	var room := keeper.instantiate() as Node3D
	var ledger_note := room.get_node_or_null("FirstChildLedgerNote") as CaveNote
	var correction_note := room.get_node_or_null("FirstCorrectionNote") as CaveNote
	_check(ledger_note != null, "the first clue is in the Keeper's Office")
	_check(correction_note != null, "the conflicting account is in the same room")
	if correction_note != null:
		_check(
			String(correction_note.get("lore_entry")) == "lore.first_child.first_correction",
			"reading it reveals the contradictory record"
		)
	room.free()

	var loom := (load("res://features/world/interiors/rooms/old_loom_tower.tscn") as PackedScene).instantiate()
	var accountants := loom.get_node_or_null("BoneAccountantsNote") as CaveNote
	_check(accountants != null, "the Bone Accountant note is in the Old Loom Tower")
	loom.free()

	var town := (load("res://scenes/town.tscn") as PackedScene).instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame
	var margins := town.get_node_or_null("Realm/RuinsMarginsNote") as CaveNote
	_check(margins != null, "the Margins clue waits at the old settlement")
	town.free()

	var seamstress: StringName = &"npc.the_blind_seamstress"
	var words := CharacterKnowledge.take_lines(seamstress)
	_check(words.size() == 2, "the Seamstress has two lore-gated lines")
	var joined := " ".join(words)
	_check(joined.contains("old ledger"), "she comments on the ledger once it is found")
	_check(joined.contains("Bone Accountants"), "she comments on the Accountants once found")
	_check(
		CharacterKnowledge.take_lines(seamstress).is_empty(),
		"the same lore is not spoken twice"
	)

	# Silas knows the Ledger's side of the story, and only once he has a reason.
	var silas: StringName = &"npc.silas_graye"
	var silas_words := CharacterKnowledge.take_lines(silas)
	_check(silas_words.size() == 3, "Silas has three lore lines once both records are found")
	_check(" ".join(silas_words).contains("Correction"), "Silas knows about the Correction")

	# A villager with no authored knowledge says nothing about the First Child.
	var fern := CharacterKnowledge.take_lines(&"npc.fern")
	_check(fern.is_empty(), "Fern only speaks her own dialogue about this history")

	LoreDatabase.reset()
	_check(
		CharacterKnowledge.take_lines(seamstress).is_empty(),
		"an undiscovered story is never spoken"
	)
	LoreDatabase.load_data(_saved_discoveries)


func _check_timeline() -> void:
	var id: StringName = &"timeline.hollow_main"
	_check(not HistoricalTimeline.get_timeline(id).is_empty(), "the Hollow timeline is defined")
	_check(
		HistoricalTimeline.get_known_events(id).size() == 4,
		"the four discovered events appear in order"
	)
	_check(HistoricalTimeline.get_contradictions(id) == 1, "one event is marked contradictory")
	var events := HistoricalTimeline.get_known_events(id)
	_check(
		int(events[0].get("order", 0)) < int(events[1].get("order", 0)),
		"events follow author order"
	)
	_check(
		String(events[1].get("village", "")).contains("Another"),
		"the second account is kept beside the first"
	)
	LoreDatabase.reset()
	_check(HistoricalTimeline.get_known_events(id).is_empty(), "unknown records stay hidden")
	LoreDatabase.load_data(_saved_discoveries)


func _check_other_worlds() -> void:
	_check(
		HistoricalTimeline.get_timelines().size() == 4,
		"four separate timelines are defined"
	)
	_check(
		HistoricalTimeline.get_timelines().has(&"timeline.redmere_burial"),
		"Redmere has its own timeline"
	)
	for id in [
		&"lore.briarbank.markets",
		&"lore.strawberry_ground.disaster",
		&"lore.briarwell.kit",
	]:
		var entry := LoreDatabase.get_entry(id)
		_check(not entry.is_empty(), "%s is defined" % id)
		_check(
			String(entry.get("world_id", "hollow")) != "hollow",
			"%s belongs to another world" % id
		)
		_check(
			String(entry.get("mystery_id", "")).is_empty(),
			"%s does not start a Hollow mystery" % id
		)
		LoreDatabase.discover(id)

	_check(
		HistoricalTimeline.get_known_events(&"timeline.briarbank_main").size() == 2,
		"Briarbank's two events are known"
	)
	_check(
		HistoricalTimeline.get_known_events(&"timeline.briarwell_kit").size() == 1,
		"Kit's independent story is known"
	)
	_check(
		HistoricalTimeline.get_known_events(&"timeline.hollow_main").size() == 4,
		"other worlds did not enter the Hollow's chronology"
	)

	var town := load("res://scenes/town.tscn") as PackedScene
	var scene := town.instantiate() as Node3D
	add_child(scene)
	await get_tree().process_frame
	var briarbank := scene.get_node_or_null("Realm/BriarbankNotice") as CaveNote
	var kit := scene.get_node_or_null("Realm/KitNotice") as CaveNote
	var strawberry := scene.get_node_or_null("Realm/StrawberryGroundNote") as CaveNote
	_check(briarbank != null, "the Briarbank notice is in the world")
	_check(kit != null, "the Kit notice is in the world")
	_check(strawberry != null, "the Strawberry Ground notice is in the world")
	if briarbank != null:
		_check(
			String(briarbank.get("lore_entry")) == "lore.briarbank.markets",
			"reading the Briarbank notice records its own entry"
		)
	scene.free()


func _check_archive_ui() -> void:
	var packed := load("res://features/ui/field_notes.tscn") as PackedScene
	if packed == null:
		_check(false, "Field Notes loads")
		return
	var notes := packed.instantiate() as Control
	add_child(notes)
	await get_tree().process_frame

	var tabs := notes.get_node_or_null("Tabs") as TabContainer
	# The tabs are built in code, so find them by class if the root has no name.
	if tabs == null:
		tabs = _find_tab_container(notes)
	_check(tabs != null, "Field Notes has a tab container")
	if tabs != null:
		_check(tabs.get_child_count() == 4, "Field Notes has Notes, Archive, Timeline and Almanac tabs")
		_check(tabs.get_tab_title(1) == "Archive", "the second tab is the Archive")
		_check(tabs.get_tab_title(2) == "Timeline", "the third tab is the Timeline")
		_check(tabs.get_tab_title(3) == "Almanac", "the fourth tab is the Almanac")
		var archive_page := tabs.get_child(1) as Control
		var has_entries := false
		if archive_page != null:
			has_entries = _find_vbox_with_child(archive_page) != null
		_check(
			has_entries,
			"the Archive page has a scrollable entry list"
		)

	notes.call("open")
	await get_tree().process_frame
	notes.call("close")
	notes.queue_free()


func _find_vbox_with_child(node: Node) -> VBoxContainer:
	if node is VBoxContainer and node.get_child_count() > 0:
		return node as VBoxContainer
	for child in node.get_children():
		var found := _find_vbox_with_child(child)
		if found != null:
			return found
	return null


func _find_tab_container(node: Node) -> TabContainer:
	if node is TabContainer:
		return node as TabContainer
	for child in node.get_children():
		var found := _find_tab_container(child)
		if found != null:
			return found
	return null


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: " + message)
	else:
		_failures.append(message)
		push_error("  FAIL: " + message)
