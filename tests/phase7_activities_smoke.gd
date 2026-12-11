extends Node
## First Phase 7 slice: fishing progression and the Ledger investigation.

var _checks := 0
var _failed := 0


func _ready() -> void:
	await get_tree().process_frame
	_check_items()
	await _check_world()
	await _check_stations()
	await _check_activity_games()
	_check_investigation()
	_check_fishing_save()
	_check_festival()
	print("CHECKS=%d FAILED=%d" % [_checks, _failed])
	if _failed == 0:
		print("PHASE7_ACTIVITIES_SMOKE_OK")
		get_tree().quit(0)
	else:
		push_error("PHASE7_ACTIVITIES_SMOKE_FAILED")
		get_tree().quit(1)


func _check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		push_error("FAIL: %s" % label)


func _check_festival() -> void:
	var old_day := WorldClock.get_day()
	WorldClock.set_day(4)
	_check("a quiet day has no festival", not VillageFestival.is_festival_day())
	_check("the next festival is announced", VillageFestival.next_festival_day() == 5)
	WorldClock.set_day(5)
	_check("the fifth day holds a festival", VillageFestival.is_festival_day())
	FishingLog.reset()
	FishingLog.record(FishingLog.BRAMBLEFIN, 0.8)
	FishingLog.record(FishingLog.GOLDSTRIPE, 0.7)
	_check("two catches qualify for the river contest", VillageFestival.eligible(0))
	var first := VillageFestival.enter(0)
	_check("the contest can be entered", bool(first.get("ok", false)))
	_check("a festival ribbon is paid", StringName(first.get("reward", &"")) == &"item.riverfish")
	_check("the same contest cannot be entered twice today", not bool(VillageFestival.enter(0).get("ok", false)))
	FishingLog.reset()
	WorldClock.set_day(old_day)


func _check_items() -> void:
	for id in [
		&"item.riverfish", &"item.bellfish", &"item.child_call",
		&"item.brass_gear", &"item.bell_chime",
		&"item.bramblefin", &"item.goldstripe", &"item.buttonfish",
		&"item.root_slip", &"item.threadfin", &"item.moth_dust",
	]:
		_check("%s is defined" % String(id), ItemDatabase.has_item(id))
		var data := ItemDatabase.get_item(id)
		_check("%s has an icon" % String(id), data != null and data.icon != null)


func _check_world() -> void:
	var packed := load("res://scenes/town.tscn") as PackedScene
	var town := packed.instantiate() as Node3D
	add_child(town)
	await get_tree().process_frame
	var realm := town.get_node_or_null("Realm")
	_check("the realm is present", realm != null)
	if realm == null:
		return

	var spots := realm.find_children("FishingSpot*", "Node3D", true, false)
	_check("four fishing spots wait on the river (%d)" % spots.size(), spots.size() == 4)
	for spot in spots:
		_check("a fishing spot is interactable", spot.is_in_group(&"interactable"))

	_check(
		"the investigation board stands in town",
		realm.get_node_or_null("LedgerInvestigationBoard") != null
	)
	_check("the apiary has a hive station", realm.get_node_or_null("BeekeepingStation") != null)
	_check("the forest edge has a tracking trail", realm.get_node_or_null("TrackingTrail") != null)
	_check("the Lower Works has a machine", realm.get_node_or_null("LowerWorksClockwork") != null)
	_check("the chapel has bells to listen to", realm.get_node_or_null("ChapelBells") != null)
	_check("the square has a festival board", realm.get_node_or_null("VillageFestivalBoard") != null)
	_check("the apothecary bench is placed", realm.get_node_or_null("ApothecaryStation") != null)
	_check("the moth watch is placed", realm.get_node_or_null("MothWatch") != null)
	_check("the board is signed", realm.get_node_or_null("LedgerBoardSignLabel") != null)
	for fact in LedgerMystery.EVIDENCE.values():
		var notes := realm.find_children("Ledger*Clue", "StaticBody3D", true, false)
		var found := false
		for note in notes:
			if StringName(note.get("sets_fact")) == StringName(fact):
				found = true
		_check("%s has a readable note" % String(fact), found)
	town.queue_free()
	await get_tree().process_frame


func _check_stations() -> void:
	var bakery := load("res://features/world/interiors/bakery_interior.tscn") as PackedScene
	var bakery_room := bakery.instantiate() as Node3D
	add_child(bakery_room)
	await get_tree().process_frame
	var ovens := bakery_room.get_node_or_null("BakingStation")
	_check("the bakery has working ovens", ovens != null and ovens.is_in_group(&"interactable"))
	bakery_room.queue_free()

	var loom := load("res://features/world/interiors/rooms/old_loom_tower.tscn") as PackedScene
	var loom_room := loom.instantiate() as Node3D
	add_child(loom_room)
	await get_tree().process_frame
	var weaving := loom_room.get_node_or_null("WeavingLoom")
	_check("the loom tower has a pattern puzzle", weaving != null and weaving.is_in_group(&"interactable"))
	loom_room.queue_free()
	await get_tree().process_frame

	var almanac_sections: Array = HollowAlmanac.sections()
	_check("the Almanac has nine sections", almanac_sections.size() == 9)
	_check(
		"the Almanac lists the village days",
		String((almanac_sections[almanac_sections.size() - 1] as Dictionary).get("title", "")) == "Village days"
	)
	_check("the Almanac writes an observation", not HollowAlmanac.recent_observation().is_empty())


## Drive the two new stations with a real player so the puzzle rules, rewards
## and one-shot flags are checked, not just that the nodes exist in the realm.
func _check_activity_games() -> void:
	WorldState.reset()
	QuestLog.reset()
	Game.set_state(Game.State.PLAYING)
	var player := (load("res://features/player/player.tscn") as PackedScene).instantiate() as PlayerController
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3.ZERO
	var bag := player.get_inventory_component()

	var bench := ApothecaryStation.new()
	add_child(bench)
	_check("the apothecary bench has visible furniture", bench.get_node_or_null("BenchTop") != null)
	bench.interact(player)
	_check("the apothecary opens the first specimen", bench._index == 0)
	bench._answer(1)
	_check("a wrong identification is counted", WorldState.get_counter(&"activity.apothecary.wrong") == 1)
	_check("a wrong identification pays nothing", bag.get_amount(&"item.stamina_potion") == 0)
	bench._answer(0)
	_check("a correct identification pays a stamina potion", bag.get_amount(&"item.stamina_potion") == 1)
	_check("the specimen is remembered", QuestLog.has_flag(&"apothecary.cooling_herb"))
	bench.close()
	bench.interact(player)
	_check("the bench moves to the next specimen", bench._index == 1)
	bench.close()
	bench.queue_free()

	var old_hour := WorldClock.hour
	WorldClock.hour = 22.0
	var watch := MothCatching.new()
	add_child(watch)
	_check("the moth watch has a visible lantern", watch.get_node_or_null("LanternGlass") != null)
	_check("the lantern is a night activity", MothCatching.is_night())
	watch.interact(player)
	watch._set_light(1)
	watch._move_slowly()
	_check("the wrong light startles a moth", WorldState.get_counter(&"activity.moths.startled") == 1)
	watch._set_light(0)
	watch._move_slowly()
	_check("catching a moth pays dust", bag.get_amount(&"item.moth_dust") == 1)
	_check("the catch is remembered", QuestLog.has_flag(&"moth.caught.0"))
	watch.close()
	watch.queue_free()
	WorldClock.hour = old_hour
	_check("daylight sends the moths away", not MothCatching.is_night())

	player.queue_free()
	await get_tree().process_frame
	WorldState.reset()
	QuestLog.reset()


func _check_investigation() -> void:
	WorldState.reset()
	QuestLog.reset()
	for fact in LedgerMystery.EVIDENCE.values():
		WorldState.set_fact(StringName(fact), true)
	_check("all four pieces of evidence are found", LedgerMystery.can_investigate())
	var before := WorldClock.get_hour()
	var wrong := LedgerMystery.propose(0)
	_check("a wrong explanation is refused", not bool(wrong.get("ok", false)))
	_check("the investigation does not advance time", is_equal_approx(before, WorldClock.get_hour()))
	_check("the wrong answer was counted", WorldState.get_counter(&"mystery.ledger.wrong_answers") == 1)
	var right := LedgerMystery.propose(LedgerMystery.ANSWER)
	_check("the right explanation resolves the case", bool(right.get("ok", false)))
	_check("it writes one quest outcome", QuestLog.is_completed(LedgerMystery.QUEST))
	_check("the reward is a ledger page", StringName(right.get("reward", &"")) == &"item.ledger_page")
	_check("a second answer is refused", not bool(LedgerMystery.propose(LedgerMystery.ANSWER).get("ok", false)))
	WorldState.reset()
	QuestLog.reset()


func _check_fishing_save() -> void:
	FishingLog.reset()
	FishingLog.record(FishingLog.COMMON, 0.7)
	FishingLog.record(FishingLog.BELL, 0.9)
	_check("two catches are recorded", FishingLog.total() == 2)
	_check("mastery grows with catches", FishingLog.mastery() > 0.0)
	var data: Dictionary = FishingLog.save_data()
	var dict := SaveManager.build_save_dict({}, {"fishing": data})
	_check("the save carries the fishing block", (dict.get("world", {}) as Dictionary).has("fishing"))
	FishingLog.reset()
	_check("reset clears the record", FishingLog.total() == 0)
	FishingLog.load_data(dict["world"]["fishing"])
	_check("the record survives a round trip", FishingLog.total() == 2)
	FishingLog.reset()
