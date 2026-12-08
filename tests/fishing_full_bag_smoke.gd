extends Node
## Full inventory refuses a catch without committing side effects.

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
	QuestLog.reset()
	WorldState.reset()
	FishingLog.reset()
	WorldClock.reset()

	var spot := FishingSpot.new()
	add_child(spot)
	await get_tree().process_frame
	spot._build_ui()

	var player_packed := load("res://features/player/player.tscn") as PackedScene
	var player: PlayerController = null
	if player_packed != null:
		player = player_packed.instantiate() as PlayerController
	if player == null:
		_check(false, "player scene loads")
		_finish()
		return
	add_child(player)
	await get_tree().process_frame

	var inventory := player.get_node("InventoryComponent") as InventoryComponent
	_check(inventory != null, "player inventory component")
	if inventory != null:
		inventory.capacity = 1
	var honey := ItemDatabase.get_item(&"item.honey")
	var filled := player.add_item(honey, 1)
	_check(filled == 1, "one item fills a one-slot bag")

	var total_before := FishingLog.total()
	var best_before := FishingLog.best_cast()
	var streak_before := int(FishingLog.save_data().get("streak", 0))
	var day_before := WorldClock.get_day()
	var hour_before := WorldClock.get_hour()
	var quest_before := QuestLog.save_data()

	spot._player = player
	spot._cast_quality = 1.0
	spot._catch()

	_check(FishingLog.total() == total_before, "full bag does not count a catch")
	_check(FishingLog.best_cast() == best_before, "full bag does not improve best cast")
	_check(int(FishingLog.save_data().get("streak", 0)) == streak_before, "full bag does not extend streak")
	_check(WorldClock.get_day() == day_before and WorldClock.get_hour() == hour_before, "full bag spends no time")
	_check(QuestLog.save_data() == quest_before, "full bag sets no discovery or seen flags")
	_check(spot._info.text.contains("bag is full"), "full bag explains refusal")

	_finish()


func _finish() -> void:
	print("FISHING_FULL_BAG_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("FISHING_FULL_BAG_SMOKE_OK" if _failures == 0 else "FISHING_FULL_BAG_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
