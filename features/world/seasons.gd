class_name Seasons
extends RefCounted
## Four ordinary seasons, derived from the calendar.
##
## Like `Weather`, a season is a function of `WorldClock.day`, not saved state:
## load any old save and the world is in the season that day always had. The
## year is 28 days, seven per season, which lines up with the existing 7-day
## weather roll without changing a single weather result.

const NAMES: Array[String] = ["Spring", "Summer", "Autumn", "Winter"]
const DAYS_PER_SEASON := 7
const YEAR_DAYS := 28


static func index_for_day(day: int) -> int:
	var safe := maxi(day, 1) - 1
	return posmod(int(safe / DAYS_PER_SEASON), NAMES.size())


static func name_for_day(day: int) -> String:
	return NAMES[index_for_day(day)]


## 1..7 inside the current season.
static func day_of_season(day: int) -> int:
	return posmod(maxi(day, 1) - 1, DAYS_PER_SEASON) + 1


static func is_winter(day: int) -> bool:
	return index_for_day(day) == 3


static func is_autumn(day: int) -> bool:
	return index_for_day(day) == 2


## A subtle colour grade per season. Used by the dressing node for particle
## colour and a plain tint, never for a hard biome repaint.
static func tint_for_day(day: int) -> Color:
	match index_for_day(day):
		0:
			return Color(0.78, 0.92, 0.72, 1.0)
		1:
			return Color(1.0, 0.94, 0.72, 1.0)
		2:
			return Color(0.95, 0.7, 0.45, 1.0)
		_:
			return Color(0.78, 0.85, 1.0, 1.0)


## One line for the HUD and Field Notes.
static func describe(day: int) -> String:
	return "%s · day %d of %d" % [name_for_day(day), day_of_season(day), DAYS_PER_SEASON]
