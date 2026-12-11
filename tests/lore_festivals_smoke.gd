extends Node
## The three lore festival days: schedule, requirements, rewards and one-per-day.

var _checks := 0
var _failures := 0


func _check(ok: bool, label_text: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + label_text)


func _ready() -> void:
	await get_tree().process_frame
	WorldClock.reset()
	WorldState.reset()
	QuestLog.reset()

	var player := (load("res://features/player/player.tscn") as PackedScene).instantiate() as PlayerController
	add_child(player)
	await get_tree().process_frame
	var stats := player.get_stats_component()
	var inventory := player.get_inventory_component()
	_check(stats != null and inventory != null, "the festival player has stats and a bag")

	# Teeth Day is winter day 7: world day 28 in the 28-day year.
	WorldClock.set_day(28)
	_check(LoreFestivals.is_active(&"teeth_day"), "Teeth Day is active in winter day 7")
	_check(not LoreFestivals.is_active(&"hive_humming"), "Hive Humming is not active on Teeth Day")
	stats.grant_anchoring(1)
	var teeth: Dictionary = LoreFestivals.participate(&"teeth_day", player)
	_check(bool(teeth.get("ok", false)), "a tooth can be given")
	_check(stats.get_anchoring() == 0, "the tooth is spent")
	_check(inventory.has_item(&"item.sporebread"), "Teeth Day gives the calming bread")
	_check(
		not bool(LoreFestivals.participate(&"teeth_day", player).get("ok", false)),
		"Teeth Day cannot be kept twice in one day"
	)

	# Hive Humming is spring day 1: world day 1.
	WorldClock.set_day(1)
	inventory.add_item(ItemDatabase.get_item(&"item.honey"), 1)
	inventory.add_item(ItemDatabase.get_item(&"item.hearth_silk_thread"), 1)
	var hive: Dictionary = LoreFestivals.participate(&"hive_humming", player)
	_check(bool(hive.get("ok", false)), "honey and silk can keep Hive Humming")
	_check(inventory.has_item(&"item.memory_honey"), "Hive Humming prepares memory honey")
	_check(not inventory.has_item(&"item.honey"), "the ordinary honey is used")

	# Looming Night is autumn day 1: world day 15.
	WorldClock.set_day(15)
	inventory.add_item(ItemDatabase.get_item(&"item.hearth_silk_thread"), 1)
	var loom: Dictionary = LoreFestivals.participate(&"looming_night", player)
	_check(bool(loom.get("ok", false)), "a thread can keep Looming Night")
	_check(inventory.has_item(&"item.silk_candle"), "Looming Night gives a silk candle")

	# A quiet day refuses without spending anything.
	WorldClock.set_day(2)
	_check(not LoreFestivals.is_active(&"looming_night"), "Looming Night is not active on day 2")
	_check(
		not bool(LoreFestivals.participate(&"looming_night", player).get("ok", false)),
		"a wrong day refuses participation"
	)

	_check(LoreFestivals.calendar_text().contains("Teeth Day"), "the calendar names Teeth Day")
	_check(LoreFestivals.calendar_text().contains("Hive Humming"), "the calendar names Hive Humming")
	_check(LoreFestivals.calendar_text().contains("Looming Night"), "the calendar names Looming Night")
	_check(not LoreFestivals.next_up().is_empty(), "the calendar has a next day")
	_check(WorldState.get_counter(&"activity.festivals") == 3, "three days were kept")

	var site_script := load("res://features/interaction/lore_festival_site.gd") as GDScript
	_check(site_script != null, "the festival site script loads")
	if site_script != null:
		var site := site_script.new() as LoreFestivalSite
		site.festival_id = &"teeth_day"
		add_child(site)
		await get_tree().process_frame
		_check(site.is_in_group(&"interactable"), "the site is interactable")
		_check(site.collision_layer == 16, "the site uses the interaction layer")
		_check(site.get_interaction_text().contains("Teeth Day"), "the site names its day")
		site.queue_free()

	player.queue_free()
	WorldState.reset()
	QuestLog.reset()
	WorldClock.reset()
	await get_tree().process_frame
	print("LORE_FESTIVALS_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("LORE_FESTIVALS_SMOKE_OK" if _failures == 0 else "LORE_FESTIVALS_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
