extends Node
## Faction standing from existing deeds, and the two perks it drives.

var _checks := 0
var _failed: Array[String] = []


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if ok:
		print("  PASS: %s" % label)
	else:
		_failed.append(label)
		push_error("FAIL: %s" % label)


func _ready() -> void:
	WorldState.reset()
	QuestLog.reset()
	Progression.reset()
	CrimeLog.reset()

	_check(FactionLog.keepers_rep() == 0, "the Keepers start neutral")
	_check(FactionLog.keepers_word() == "Watched", "an unknown Rowan is watched")
	_check(FactionLog.hive_rep() == 0, "the Hive starts distant")
	_check(FactionLog.hive_word() == "Distant", "the Hive word starts at Distant")
	_check(is_equal_approx(FactionLog.fine_multiplier(), 1.0), "no discount without trust")

	WorldState.set_fact(&"fact.chapel_bell.rings", true)
	WorldState.set_fact(&"fact.chapel_crypt.open", true)
	_check(FactionLog.keepers_rep() == 5, "the chapel deeds raise Keepers standing")
	_check(FactionLog.keepers_word() == "Trusted", "a trusted name reads as Trusted")
	_check(is_equal_approx(FactionLog.fine_multiplier(), 0.8), "trusted Keepers cut the fine")

	CrimeLog.record_kill(&"npc.test_villager")
	_check(FactionLog.keepers_rep() == 4, "a killing costs Keepers standing")
	Progression.add_coins(100)
	var paid := CrimeLog.pay_fine()
	_check(paid.is_empty(), "the discounted fine is payable")
	_check(Progression.get_coins() == 100 - 36, "the fine is 80%% of the bounty")

	WorldState.add_counter(&"activity.beekeeping.harvests", 15)
	_check(FactionLog.hive_rep() == 3, "apiary work raises the Hive")
	_check(FactionLog.hive_word() == "Welcomed", "the Hive word reaches Welcomed")
	_check(FactionLog.hive_harvest_bonus() == 1, "the Hive grants a second jar")

	var board := FactionBoard.new()
	add_child(board)
	await get_tree().process_frame
	_check(String(board.get_summary()).contains("Keepers"), "the board states Keepers standing")
	_check(String(board.get_summary()).contains("Hive"), "the board states Hive standing")
	board.queue_free()

	WorldState.reset()
	QuestLog.reset()
	CrimeLog.reset()
	Progression.reset()
	_finish()


func _finish() -> void:
	if _failed.is_empty():
		print("FACTIONS_SMOKE_OK (%d checks)" % _checks)
		get_tree().quit(0)
	else:
		push_error("FACTIONS_SMOKE_FAILED: %s" % ", ".join(_failed))
		get_tree().quit(1)
