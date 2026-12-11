class_name HollowAlmanac
extends RefCounted
## Everything Rowan has learned by doing, in one place.
##
## A static service read by Field Notes. It owns no state of its own: fishing
## lives in FishingLog, baking and weaving in WorldState counters, discoveries
## in QuestLog. The Almanac only puts those records where the player can see
## them, and gives a quiet clue about what has not been understood yet.

static func sections() -> Array[Dictionary]:
	return [
		{
			"title": "Fishing journal",
			"text": "%d caught  ·  %d species  ·  best cast %.2f  ·  %d unusual" % [
				FishingLog.total(), FishingLog.get_catches().size(), FishingLog.best_cast(),
				(1 if QuestLog.has_flag(&"fishing.heard_the_bell") else 0)
				+ (1 if QuestLog.has_flag(&"fishing.heard_the_call") else 0),
			],
			"note": (
				"The Lantern Minnow is gone from the underground streams. "
				+ "The Silver-Bell Newts left when their cold springs failed. "
				+ "The river keeps some sounds longer than it keeps fish."
			),
		},
		{
			"title": "Baking book",
			"text": "%d batches  ·  %d burned  ·  %d recipes" % [
				WorldState.get_counter(&"activity.baking.batches"),
				WorldState.get_counter(&"activity.baking.burns"),
				(1 if QuestLog.has_flag(&"baking.mushroom_loaf") else 0)
				+ (1 if QuestLog.has_flag(&"baking.honey_buns") else 0)
				+ (1 if QuestLog.has_flag(&"baking.berry_tarts") else 0),
			],
			"note": "Burnt bread still has a use. Ask Bell about the old tray.",
		},
		{
			"title": "Weaving patterns",
			"text": "%d finished  ·  %d repaired" % [
				WorldState.get_counter(&"activity.weaving.patterns"),
				WorldState.get_counter(&"activity.weaving.repairs"),
			],
			"note": "A broken thread is a place to look, not only a thing to mend.",
		},
		{
			"title": "The hives",
			"text": "%d inspections  ·  %d harvests  ·  %d disturbed" % [
				WorldState.get_counter(&"activity.beekeeping.inspections"),
				WorldState.get_counter(&"activity.beekeeping.harvests"),
				WorldState.get_counter(&"activity.beekeeping.disturbed"),
			],
			"note": "A silent colony is not an empty colony.",
		},
		{
			"title": "Trails read",
			"text": "%d clues  ·  %d conclusions  ·  %d correct" % [
				WorldState.get_counter(&"activity.tracking.clues"),
				WorldState.get_counter(&"activity.tracking.conclusions"),
				WorldState.get_counter(&"activity.tracking.correct"),
			],
			"note": "The ground usually agrees with itself. People do not.",
		},
		{
			"title": "Machines and bells",
			"text": "%d repairs  ·  %d jams  ·  %d melodies  ·  %d extra notes" % [
				WorldState.get_counter(&"activity.clockwork.repairs"),
				WorldState.get_counter(&"activity.clockwork.jams"),
				WorldState.get_counter(&"activity.music.finished"),
				WorldState.get_counter(&"activity.music.extra"),
			],
			"note": "The note between the notes comes from below the floor.",
		},
		{
			"title": "Scents and wings",
			"text": "%d mixtures  ·  %d moth dusts  ·  %d startled" % [
				WorldState.get_counter(&"activity.apothecary.mixed"),
				WorldState.get_counter(&"activity.moths.caught"),
				WorldState.get_counter(&"activity.moths.startled"),
			],
			"note": "The wrong light sends a moth away. The right one may follow you home.",
		},
		{
			"title": "Village competitions",
			"text": "%d entered  ·  %d won" % [
				WorldState.get_counter(&"activity.competitions.entered"),
				WorldState.get_counter(&"activity.competitions.won"),
			],
			"note": "The Hollow keeps score in favors, not coins.",
		},
		{
			"title": "Village days",
			"text": _village_days_text(),
			"note": "Teeth Day, Hive Humming and Looming Night keep the old calendar.",
		},
	]


static func _village_days_text() -> String:
	var next: Dictionary = LoreFestivals.next_up()
	if next.is_empty():
		return "No village day is scheduled."
	return "%d kept  ·  next: %s on day %d" % [
		WorldState.get_counter(&"activity.festivals"),
		String(next.get("name", "a village day")),
		int(next.get("day", WorldClock.get_day())),
	]


static func recent_observation() -> String:
	if WorldState.get_fact(&"horror.old_settlement.room_echo_seen", false):
		return "Field Notes count four places at the old settlement. Rowan remembers three; the fourth place is marked leave it empty."
	if QuestLog.has_flag(&"fishing.heard_the_call"):
		return "Something beneath the river has begun using voices it learned in the village."
	if WorldState.get_counter(&"activity.baking.burns") > 0:
		return "The scent of burnt bread carries further than the smell of fresh bread."
	if WorldState.get_counter(&"activity.weaving.repairs") > 0:
		return "A repaired pattern remembers the hand that broke it."
	return "Nothing has been noted yet. The Hollow is waiting to be watched."
