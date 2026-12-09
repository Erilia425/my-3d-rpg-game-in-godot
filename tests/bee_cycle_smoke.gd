extends Node
## Smoke test for the apiary's visible pollen cycle. Instantiates the real town,
## checks the cycle is wired into Thatch's apiary, then drives its deterministic
## clock and verifies a full hive -> flower -> hive round trip.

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
	var town: Node = (preload("res://scenes/town.tscn") as PackedScene).instantiate()
	add_child(town)
	await get_tree().process_frame

	var yard: Node = town.find_child("ThatchsApiary", true, false)
	_check(yard != null, "town has Thatch's apiary")
	if yard == null:
		_finish()
		return

	var cycle: Node = yard.get_node_or_null("BeeCycle")
	_check(cycle != null, "apiary has a BeeCycle")
	var particles: Node = yard.get_node_or_null("ApiaryBees")
	_check(particles != null and bool(particles.get("emitting")), "ambient bee particles still emit")

	if cycle != null:
		var bees: Array = cycle.call("get_bees")
		_check(bees.size() >= 6 and bees.size() <= 12, "bee count stays small (%d)" % bees.size())
		_check(not cycle.is_in_group(&"saveable") and not cycle.is_in_group(&"enemy"), "bees are decoration only")
		var flowers: Array = cycle.get("flower_points")
		var hives: Array = cycle.get("hive_points")
		_check(flowers.size() > 0, "cycle has flower waypoints")
		_check(hives.size() >= 4, "cycle has hive waypoints")
		var near_flower := false
		for p in flowers:
			if (p as Vector2).distance_to(Vector2(-2.4, 2.6)) < 2.0:
				near_flower = true
		_check(near_flower, "a flower waypoint sits in the apiary bed")

		cycle.set_process(false)
		cycle.call("advance", 0.5)
		_check(cycle.call("get_state", 0) != &"", "bees have a starting state")
		var states: Dictionary = {}
		for i in 40:
			cycle.call("advance", 0.5)
			states[cycle.call("get_state", 0)] = true
		_check(states.size() >= 3, "bees pass through at least three states")
		_check(states.has(&"foraging"), "a bee forages at a flower")
		_check(states.has(&"depositing"), "a bee returns to deposit")
		_check(int(cycle.call("get_round_trips")) >= 1, "at least one full pollen round trip completes")

	_finish()


func _finish() -> void:
	if _failed.is_empty():
		print("BEE_CYCLE_SMOKE_OK (%d checks)" % _checks)
		get_tree().quit(0)
	else:
		push_error("BEE_CYCLE_SMOKE_FAILED: %s" % ", ".join(_failed))
		get_tree().quit(1)
