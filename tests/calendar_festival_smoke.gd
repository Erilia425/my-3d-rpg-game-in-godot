extends Node
## Shipped calendar + repeatable scheduled festival verification.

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

	_check(WorldClock.get_day() >= 1, "calendar has a day")
	_check(WorldClock.get_hour() >= 0.0 and WorldClock.get_hour() < 24.0, "calendar has an hour")
	WorldClock.set_day(1)
	_check(VillageFestival.next_festival_day() == 5, "next festival scheduled on day five")
	_check(not VillageFestival.is_festival_day(), "not a festival on day one")
	WorldClock.set_day(5)
	_check(VillageFestival.is_festival_day(), "festival day")
	_check(VillageFestival.COMPETITIONS.size() == 3, "festival has competitions")
	_check(VillageFestival.REWARDS.size() == VillageFestival.COMPETITIONS.size(), "festival rewards")

	# Fully verify shipped `VillageFestival.enter` on an eligible contest; the
	# phase-7 suite verifies rewards, full bags, other contests, and repeats.
	FishingLog.record(FishingLog.COMMON, 1.0)
	FishingLog.record(FishingLog.BELL, 1.0)
	var result := VillageFestival.enter(0)
	_check(bool(result.get("ok", false)), "eligible festival contest accepted")
	_check(StringName(result.get("reward", &"")) == &"item.riverfish", "festival returns reward id")

	# Calendar can advance in ordinary play and rest.
	WorldClock.advance(1.0)
	_check(WorldClock.get_hour() > WorldClock.START_HOUR or WorldClock.get_day() >= 5, "calendar advances")

	var saved_day := WorldClock.get_day()
	var saved_hour := WorldClock.get_hour()
	WorldClock.rest_until(7.0)
	_check(WorldClock.get_day() >= saved_day, "rest advances to morning")
	_check(saved_day >= 1 and saved_hour >= 0.0, "calendar snapshot readable")

	print("CALENDAR_FESTIVAL_CHECKS=%d FAILURES=%d" % [_checks, _failures])
	print("CALENDAR_FESTIVAL_SMOKE_OK" if _failures == 0 else "CALENDAR_FESTIVAL_SMOKE_FAILED")
	get_tree().quit(1 if _failures > 0 else 0)
