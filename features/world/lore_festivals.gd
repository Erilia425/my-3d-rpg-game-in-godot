class_name LoreFestivals
extends RefCounted
## The three village days taken from the Hollow's festival lore.
##
## They are scheduled, not missable: each returns on its season day, and
## participation is recorded once per occurrence. The service owns no state of
## its own; flags live in QuestLog and the day comes from WorldClock/Seasons.

const DEFS: Dictionary = {
	&"teeth_day": {
		"name": "Teeth Day",
		"season": 3,
		"day": 7,
		"where": "the Hollow Oak",
		"line": "Children give a tooth to the basket, and Bell's sporebread quiets the ones who are frightened.",
	},
	&"hive_humming": {
		"name": "Hive Humming",
		"season": 0,
		"day": 1,
		"where": "Thatch's apiary",
		"line": "Honey is poured over silk, and the hives are thanked before the bees wake fully.",
	},
	&"looming_night": {
		"name": "Looming Night",
		"season": 2,
		"day": 1,
		"where": "the old loom tower",
		"line": "Threadkeepers review the debts, mend what can be mended, and light a candle for the rest.",
	},
}


static func display_name(id: StringName) -> String:
	return String(DEFS.get(id, {}).get("name", "A village day"))


static func get_line(id: StringName) -> String:
	return String(DEFS.get(id, {}).get("line", ""))


static func get_where(id: StringName) -> String:
	return String(DEFS.get(id, {}).get("where", "the village"))


static func is_active(id: StringName) -> bool:
	var def: Dictionary = DEFS.get(id, {})
	if def.is_empty():
		return false
	var day := WorldClock.get_day()
	return (
		Seasons.index_for_day(day) == int(def["season"])
		and Seasons.day_of_season(day) == int(def["day"])
	)


## The next occurrence, searched across one full 28-day year.
static func next_day(id: StringName) -> int:
	if not DEFS.has(id):
		return WorldClock.get_day()
	var start := WorldClock.get_day()
	for offset in 28:
		var day := start + offset
		if (
			Seasons.index_for_day(day) == int(DEFS[id]["season"])
			and Seasons.day_of_season(day) == int(DEFS[id]["day"])
		):
			return day
	return start


static func next_up() -> Dictionary:
	var best: Dictionary = {}
	var best_day := 1 << 30
	for id: Variant in DEFS.keys():
		var day := next_day(StringName(id))
		if day < best_day:
			best_day = day
			best = {"id": id, "name": display_name(StringName(id)), "day": day}
	return best


static func calendar_text() -> String:
	var lines: Array[String] = []
	for id: Variant in DEFS.keys():
		var key := StringName(id)
		var def: Dictionary = DEFS[id]
		lines.append(
			"%s â€” %s, day %d of %d (at %s)" % [
				String(def["name"]), Seasons.NAMES[int(def["season"])],
				int(def["day"]), Seasons.DAYS_PER_SEASON, String(def["where"]),
			]
		)
	return "\n".join(lines)


## The actual village day. Returns `{ok, text}`; a refused day spends nothing.
static func participate(id: StringName, player: PlayerController) -> Dictionary:
	var def: Dictionary = DEFS.get(id, {})
	if def.is_empty():
		return {"ok": false, "text": "There is no such village day."}
	if not is_active(id):
		return {
			"ok": false,
			"text": "%s is not today. It returns on day %d." % [
				display_name(id), next_day(id),
			],
		}
	var stamp := StringName("festival.%s.%d" % [String(id), WorldClock.get_day()])
	if QuestLog.has_flag(stamp):
		return {"ok": false, "text": "This %s has already been kept." % display_name(id)}

	var inventory := player.get_inventory_component()
	var stats := player.get_stats_component()
	if inventory == null or stats == null:
		return {"ok": false, "text": "The village day needs a living participant."}

	match id:
		&"teeth_day":
			if stats.get_anchoring() < 1:
				return {"ok": false, "text": "You have no tooth to give. The basket waits."}
			if not _grant(inventory, &"item.sporebread", 1):
				return {"ok": false, "text": "Your bag is full; the basket cannot give its bread."}
			stats.spend_anchoring(1)
			_keep(stamp)
			return {
				"ok": true,
				"text": "You give a tooth. The basket gives back a warm sporebread, and the Oak is quiet.",
			}
		&"hive_humming":
			if (
				not inventory.has_item(&"item.honey")
				or not inventory.has_item(&"item.hearth_silk_thread")
			):
				return {
					"ok": false,
					"text": "The Hive Humming needs one honey and one Hearth-Silk Thread.",
				}
			inventory.remove_item(&"item.honey", 1)
			inventory.remove_item(&"item.hearth_silk_thread", 1)
			if not _grant(inventory, &"item.memory_honey", 1):
				inventory.add_item(ItemDatabase.get_item(&"item.honey"), 1)
				inventory.add_item(ItemDatabase.get_item(&"item.hearth_silk_thread"), 1)
				return {"ok": false, "text": "Your bag is full; the honey and thread are returned."}
			_keep(stamp)
			return {
				"ok": true,
				"text": "Honey meets silk. The hives settle into one long note, and the jar is prepared for memory.",
			}
		&"looming_night":
			if not inventory.has_item(&"item.hearth_silk_thread"):
				return {
					"ok": false,
					"text": "Looming Night needs one Hearth-Silk Thread for the loom.",
				}
			inventory.remove_item(&"item.hearth_silk_thread", 1)
			if not _grant(inventory, &"item.silk_candle", 1):
				inventory.add_item(ItemDatabase.get_item(&"item.hearth_silk_thread"), 1)
				return {"ok": false, "text": "Your bag is full; the thread is returned."}
			_keep(stamp)
			return {
				"ok": true,
				"text": "The thread is tied and a silk candle is lit. The Ledger's margin is a little easier to read.",
			}
	return {"ok": false, "text": "There is no such village day."}


static func _grant(inventory: InventoryComponent, item_id: StringName, amount: int) -> bool:
	var data := ItemDatabase.get_item(item_id)
	if data == null:
		return false
	return inventory.add_item(data, amount) > 0


static func _keep(stamp: StringName) -> void:
	QuestLog.set_flag(stamp)
	WorldState.add_counter(&"activity.festivals", 1)
	WorldState.set_fact(&"fact.festival.lore", true)
