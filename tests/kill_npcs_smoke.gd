extends Node
## Additive NPC kill/restore state; no canonical consequences or rewards.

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
	WorldState.reset()

	var npc := Npc.new()
	npc.name = "KillableTest"
	npc.npc_name = "Killable Test"
	npc.scheduled = false
	add_child(npc)
	await get_tree().process_frame

	_check(is_instance_valid(npc), "NPC exists")
	_check(npc.killable, "NPC killing is available")
	_check(not npc.is_killed(), "NPC starts alive")
	_check(npc.get_interaction_text() == "Talk to Killable Test", "living NPC can be addressed")

	var fact := StringName("npc.killable_test.killed")
	npc.kill()
	_check(npc.is_killed(), "kill marks NPC killed")
	_check(not npc.visible, "killed NPC is hidden, not deleted")
	_check(npc.collision_layer == 0, "killed NPC cannot be hit or touched")
	_check(npc.get_interaction_text().is_empty(), "killed NPC offers no interaction")
	_check(WorldState.get_fact(fact), "killed state is written to existing WorldState")

	var saved := WorldState.save_data()
	WorldState.reset()
	WorldState.load_data(saved)
	_check(WorldState.get_fact(fact), "killed state survives save round trip")

	npc.revive()
	_check(not npc.is_killed(), "revive restores NPC")
	_check(npc.visible, "revive restores visibility")
	_check(npc.collision_layer != 0, "revive restores collision")
	_check(not WorldState.get_fact(fact), "revive clears persisted killed fact")

	npc.revive()
	_check(not npc.is_killed(), "revive is harmless when already alive")

	# Scheduled day/night placements sharing a name share kill/revive state.
	npc.scheduled = true
	var matching_placement := Npc.new()
	matching_placement.name = "KillableTestDayNight"
	matching_placement.npc_name = npc.npc_name
	matching_placement.scheduled = true
	add_child(matching_placement)
	await get_tree().process_frame
	npc.kill()
	_check(matching_placement.is_killed(), "matching scheduled placement killed")
	npc.revive()
	_check(not matching_placement.is_killed(), "matching scheduled placement revived")
	npc.scheduled = false

	# Drive the in-game debug command on the real NPC, then restore it.
	var kill_result := Debug.run_cheat("kill_npcs")
	_check(npc.is_killed(), "kill_npcs command kills NPCs")
	_check(kill_result.contains("killed"), "kill_npcs reports result")
	var revive_result := Debug.run_cheat("revive_npcs")
	_check(not npc.is_killed(), "revive_npcs command restores NPCs")
	_check(revive_result.contains("revived"), "revive_npcs reports result")

	print("KILL_NPCS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("KILL_NPCS_SMOKE_OK" if _failures == 0 else "KILL_NPCS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
