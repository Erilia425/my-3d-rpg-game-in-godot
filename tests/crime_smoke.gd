extends Node
## Crime: killing a villager puts a bounty on Rowan, the Keepers' box clears it,
## and the record survives a save.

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
	Game.set_state(Game.State.PLAYING)
	WorldState.reset()
	Progression.reset()
	CrimeLog.reset()

	_check(CrimeLog.get_bounty() == 0, "a fresh game has no bounty")
	_check(not CrimeLog.is_wanted(), "a fresh game is not wanted")

	# Essential people cannot be removed, so a save cannot lose a quest giver.
	var quest_npc := QuestNpc.new()
	add_child(quest_npc)
	var plain_npc := Npc.new()
	add_child(plain_npc)
	await get_tree().process_frame
	quest_npc.kill()
	_check(not quest_npc.killed, "an essential quest giver cannot be killed")
	plain_npc.kill()
	_check(plain_npc.killed, "an ordinary villager still can be")
	quest_npc.queue_free()
	plain_npc.queue_free()

	CrimeLog.record_kill(&"npc.test_villager")
	_check(CrimeLog.get_bounty() == CrimeLog.KILL_BOUNTY, "killing a villager records the bounty")
	_check(CrimeLog.is_wanted(), "killing a villager makes Rowan wanted")
	_check(WorldState.get_mood() == CrimeLog.KILL_MOOD, "the town mood falls")
	_check(WorldState.get_trust(&"npc.test_villager") == CrimeLog.KILL_TRUST,
		"the victim remembers the killing")

	var refused := CrimeLog.pay_fine()
	_check(not refused.is_empty(), "a fine without coins is refused")
	_check(CrimeLog.get_bounty() == CrimeLog.KILL_BOUNTY, "a refused fine changes nothing")

	# Keeper labour: no coins needed, and the clock moves on while working.
	var time_before := WorldClock.get_time_string()
	var rounds := 0
	while CrimeLog.get_bounty() > 0 and rounds < 20:
		CrimeLog.work_off()
		rounds += 1
	_check(CrimeLog.get_bounty() == 0, "working off the bounty clears it")
	_check(not CrimeLog.is_wanted(), "working off the bounty clears the wanted flag")
	_check(rounds == ceili(float(CrimeLog.KILL_BOUNTY) / CrimeLog.WORK_OFF_BOUNTY),
		"each work period clears its share (%d)" % rounds)
	_check(WorldClock.get_time_string() != time_before, "working off the bounty takes time")

	CrimeLog.record_kill(&"npc.test_villager")
	Progression.add_coins(60)
	var paid := CrimeLog.pay_fine()
	_check(paid.is_empty(), "the fine is paid when the coins are there")
	_check(CrimeLog.get_bounty() == 0, "paying clears the bounty")
	_check(not CrimeLog.is_wanted(), "paying clears the wanted flag")
	_check(Progression.get_coins() == 60 - CrimeLog.KILL_BOUNTY, "the fine costs exactly the bounty")

	# The record survives the existing world-state save.
	CrimeLog.record_kill(&"npc.another_villager")
	var saved := WorldState.save_data()
	WorldState.reset()
	_check(CrimeLog.get_bounty() == 0, "reset clears the record")
	WorldState.load_data(saved)
	_check(CrimeLog.get_bounty() == CrimeLog.KILL_BOUNTY, "the bounty survives a save round trip")

	# The station speaks and can clear the record.
	var box := KeeperFineBox.new()
	add_child(box)
	await get_tree().process_frame
	_check(String(box.get_interaction_text()).contains("fine"), "the box offers the fine")
	Progression.add_coins(CrimeLog.KILL_BOUNTY)
	box.interact(null)
	_check(CrimeLog.get_bounty() == 0, "the box clears the bounty when paid")
	box.queue_free()

	# The HUD shows the word only while there is a bounty.
	CrimeLog.record_kill(&"npc.third_villager")
	var root := Node3D.new()
	add_child(root)
	var player: Node = (preload("res://features/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	var hud: Node = (preload("res://features/ui/hud.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	await get_tree().process_frame
	await get_tree().process_frame
	hud.call("_refresh_clock")
	var label: Node = hud.find_child("BountyLabel", true, false)
	_check(label != null, "the HUD has a bounty line")
	if label != null:
		_check((label as Label).visible, "the bounty line shows while wanted")
		_check(String((label as Label).text).contains("bounty"), "the line names the bounty")
	root.queue_free()

	_finish()


func _finish() -> void:
	CrimeLog.reset()
	Progression.reset()
	if _failed.is_empty():
		print("CRIME_SMOKE_OK (%d checks)" % _checks)
		get_tree().quit(0)
	else:
		push_error("CRIME_SMOKE_FAILED: %s" % ", ".join(_failed))
		get_tree().quit(1)
