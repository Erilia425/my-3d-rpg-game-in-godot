extends Node
## Marriage: trust-gated, coin-gated, saved as a quest flag, and worth stamina.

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
	QuestLog.reset()
	WorldState.reset()
	Progression.reset()
	CrimeLog.reset()
	MarriageLog.reset()

	var elowen := &"npc.elowen_thistle"
	_check(not MarriageLog.is_married(), "a fresh game is unmarried")
	_check(MarriageLog.eligible().is_empty(), "no one is eligible without trust")
	var refused := MarriageLog.marry(elowen)
	_check(not refused.is_empty(), "a stranger refuses the vows")
	_check(not MarriageLog.is_married(), "a refused proposal changes nothing")

	WorldState.remember(elowen, &"helped", 3)
	_check(MarriageLog.is_eligible(elowen), "three points of trust make a candidate eligible")
	var poor := MarriageLog.marry(elowen)
	_check(not poor.is_empty(), "the gift still costs coins")
	Progression.add_coins(MarriageLog.GIFT_COINS)
	var married := MarriageLog.marry(elowen)
	_check(married.is_empty(), "with trust and coins the vows are made")
	_check(MarriageLog.is_married(), "the marriage is recorded")
	_check(MarriageLog.spouse_name() == "Elowen Thistle", "the spouse is named")
	_check(Progression.get_coins() == 0, "the gift is taken once")
	var again := MarriageLog.marry(&"npc.corin_vale")
	_check(not again.is_empty(), "a second marriage is refused")

	var saved := QuestLog.save_data()
	MarriageLog.reset()
	_check(not MarriageLog.is_married(), "reset clears the vows")
	QuestLog.load_data(saved)
	_check(MarriageLog.is_married(), "the marriage survives a save round trip")
	_check(MarriageLog.spouse_name() == "Elowen Thistle", "the spouse name survives too")

	# The altar states the marriage, and can cycle names before one is made.
	var altar := MarriageAltar.new()
	add_child(altar)
	await get_tree().process_frame
	_check(String(altar.get_interaction_text()).contains("Married to"), "the altar names the spouse")
	MarriageLog.reset()
	_check(String(altar.get_secondary_interaction_text()) == "Consider another", "the altar can consider another")
	_check(bool(altar.secondary_interact(null)), "considering another works")
	altar.queue_free()

	# Married Rowan gets the shared-home stamina.
	var root := Node3D.new()
	add_child(root)
	var player: PlayerController = (preload("res://features/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	await get_tree().process_frame
	var stats := player.get_node("%StatsComponent") as StatsComponent
	var single := stats.get_max_stamina()
	WorldState.remember(elowen, &"helped", 3)
	Progression.add_coins(MarriageLog.GIFT_COINS)
	_check(MarriageLog.marry(elowen).is_empty(), "the test re-marries for the stamina check")
	player.apply_progression()
	_check(stats.get_max_stamina() > single, "marriage raises the stamina pool")

	root.queue_free()
	MarriageLog.reset()
	QuestLog.reset()
	WorldState.reset()
	Progression.reset()
	_finish()


func _finish() -> void:
	if _failed.is_empty():
		print("MARRIAGE_SMOKE_OK (%d checks)" % _checks)
		get_tree().quit(0)
	else:
		push_error("MARRIAGE_SMOKE_FAILED: %s" % ", ".join(_failed))
		get_tree().quit(1)
