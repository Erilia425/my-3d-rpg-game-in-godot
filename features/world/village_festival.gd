class_name VillageFestival
extends RefCounted
## A repeatable village day, not a one-off missable event.
##
## Scheduled availability: the square holds a festival every fifth day of the
## seven-day cycle. The competitions themselves are contained, so the clock
## does not run while the player is choosing an entry.

const COMPETITIONS: Array[String] = [
	"River catch",
	"Bell's best batch",
	"Loom display",
]
const REWARDS: Array[StringName] = [
	&"item.riverfish", &"item.sporebread", &"item.hearth_silk",
]

static func is_festival_day() -> bool:
	return posmod(WorldClock.get_day(), 7) == 5


static func next_festival_day() -> int:
	var day := WorldClock.get_day()
	while not (posmod(day, 7) == 5):
		day += 1
	return day


static func eligible(index: int) -> bool:
	match index:
		0:
			return FishingLog.total() >= 2
		1:
			return WorldState.get_counter(&"activity.baking.batches") >= 2
		2:
			return WorldState.get_counter(&"activity.weaving.patterns") >= 1
	return false


static func enter(index: int) -> Dictionary:
	if not is_festival_day():
		return {"ok": false, "text": "The square is quiet. The festival returns on day %d." % next_festival_day()}
	if index < 0 or index >= COMPETITIONS.size():
		return {"ok": false, "text": "There is no such contest."}
	if not eligible(index):
		return {"ok": false, "text": "You have not practised that craft enough to enter yet."}
	var stamp := "%d.%d" % [WorldClock.get_day(), index]
	var flag := StringName("festival.entered.%s" % stamp)
	if QuestLog.has_flag(flag):
		return {"ok": false, "text": "You have already entered that contest today."}
	QuestLog.set_flag(flag)
	WorldState.add_counter(&"activity.competitions.entered", 1)
	WorldState.add_counter(&"activity.competitions.won", 1)
	WorldState.set_fact(&"fact.festival.held", true)
	return {
		"ok": true,
		"text": "The square applauds. %s takes the ribbon." % COMPETITIONS[index],
		"reward": REWARDS[index],
	}
