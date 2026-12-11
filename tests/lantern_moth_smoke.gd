extends Node
## Lantern Moth content: the Hollow is playable, the exit works, the boss can
## be beaten and spared once, and the Old Settlement gate follows its fact.

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	BossRewards.reset()
	WorldState.reset()

	var packed := load("res://features/world/cave/lantern_hollow.tscn") as PackedScene
	_check(packed != null, "lantern hollow loads")
	if packed == null:
		_finish()
		return
	var hollow := packed.instantiate() as Node3D
	add_child(hollow)
	for i in 3:
		await get_tree().process_frame

	var player := get_tree().get_first_node_in_group("player") as PlayerController
	_check(player != null, "the hollow owns a player")
	_check(hollow.find_child("HUD", true, false) != null, "the hollow owns a HUD")
	_check(hollow.find_child("PauseMenu", true, false) != null, "the hollow owns a pause menu")
	_check(hollow.find_child("ExitLabel", true, false) != null, "the exit is visible")

	var exit := hollow.find_child("ExitDoor", true, false) as Area3D
	_check(exit != null, "the hollow owns an exit trigger")
	if exit != null:
		_check(exit.collision_layer == 0, "the exit does not block the world")
		_check(exit.collision_mask == 2, "the exit watches the player layer")
	if exit != null and player != null:
		var old_position := player.global_position
		player.global_position = exit.global_position
		for i in 5:
			await get_tree().physics_frame
		_check(player in exit.get_overlapping_bodies(), "the exit detects the player")
		player.global_position = old_position
		for i in 2:
			await get_tree().physics_frame

	var moth := hollow.find_child("LanternMoth", true, false) as LanternMoth
	_check(moth != null, "the moth stands in the hollow")
	if moth == null:
		_finish()
		return
	_check(not moth.is_hostile(), "the moth starts passive")
	_check(moth.get_interaction_text().is_empty(), "the standing moth has no spare prompt")

	moth.call("_open_weakpoint", 1.0)
	await get_tree().process_frame
	_check(moth.is_weakpoint_exposed(), "a missed dive exposes the thorax")
	moth.call("_on_weakpoint_hit", 100000.0)
	await get_tree().process_frame
	_check(moth.is_beaten(), "a strong weak-point hit beats the moth")
	_check(not moth.is_physics_processing(), "a beaten moth stops acting")
	_check(moth.collision_layer == 16, "a beaten moth becomes interactable")
	_check(moth.get_interaction_text().contains("moth"), "the spare prompt names the moth")
	_check(not moth.get_interaction_text().begins_with("E"), "the HUD adds the E key once")

	if player != null:
		moth.call("interact", player)
		await get_tree().process_frame
		_check(BossRewards.has_outcome(&"lantern_moth"), "sparing records the outcome")
		_check(BossRewards.get_outcome(&"lantern_moth") == &"spared", "the ending is spared")
		_check(
			BossRewards.has_world_flag(&"fact.moth.lantern_hollow_cleared"),
			"sparing grants the remembered-room flag"
		)
		_check(not moth.visible, "the spared moth leaves the hollow")
		_check(
			not BossRewards.complete(&"lantern_moth", &"spared", player),
			"the reward can never pay twice"
		)

	# Restore a clean tree after the dialogue window and its soft pause.
	get_tree().paused = false
	UiPause.reset()
	hollow.queue_free()
	await get_tree().process_frame

	BossRewards.reset()
	WorldState.reset()
	var gate_script := load("res://features/world/town/old_settlement_gate.gd") as GDScript
	_check(gate_script != null, "the remembered gate script loads")
	if gate_script != null:
		var gate := gate_script.new() as StaticBody3D
		add_child(gate)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check(not gate.visible, "the gate stays hidden before the Pale Watcher")
		_check(gate.collision_layer == 0, "the hidden gate is not solid")
		WorldState.set_fact(&"fact.moth.hidden_place", true)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check(gate.visible, "the gate appears after the Pale Watcher")
		_check(gate.collision_layer == 17, "the revealed gate is interactable")
		_check(
			String(gate.call("get_interaction_text")).contains("remembered"),
			"the revealed gate names the remembered house"
		)
		gate.queue_free()

	WorldState.reset()
	await get_tree().process_frame
	_finish()


func _finish() -> void:
	print("LANTERN_MOTH_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("LANTERN_MOTH_SMOKE_OK" if _failures == 0 else "LANTERN_MOTH_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
