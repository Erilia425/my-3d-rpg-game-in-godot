class_name SkyDirector
extends RefCounted
## Which sky the Hollow is wearing right now.
##
## A static service like `QuestLog` (no autoload). It only *decides*; the small
## `SkyDirectorNode` added to the town applies the choice to WorldEnvironment
## and hands the same HDRI to the water shader for reflections. Four profiles
## cover the states the world already has: clear day, night, a fog surge, and
## the calendar's rain/mist days.

enum Profile { CLEAR = 0, NIGHT = 1, SURGE = 2, WEATHER = 3 }

const PROFILES: Dictionary = {
	Profile.CLEAR: {
		"name": "Clear Day",
		# A soft, low-contrast dawn sky. The old clear HDRI had a baked-in sun
		# whose stitched glare showed as hard white polygons at 2K; this one has
		# no bright disc, so the sun drawn by sky.gdshader is the only one.
		"hdri": "res://assets/sky/qwantani_dawn_puresky_2k.hdr",
		"tint": Color(0.82, 0.92, 1.16, 1.0),
	},
	Profile.NIGHT: {
		"name": "Night",
		"hdri": "res://assets/sky/qwantani_night_puresky_2k.hdr",
		"tint": Color(0.84, 0.89, 1.0, 1.0),
	},
	Profile.SURGE: {
		"name": "Fog Surge",
		"hdri": "res://assets/sky/kloofendal_misty_morning_puresky_2k.hdr",
		"tint": Color(0.93, 0.96, 0.98, 1.0),
	},
	Profile.WEATHER: {
		"name": "Rain / Mist",
		"hdri": "res://assets/sky/kloofendal_overcast_puresky_2k.hdr",
		"tint": Color(0.86, 0.90, 0.94, 1.0),
	},
}

## Night hours. The existing day/night schedules use the same 08:00–18:00 band;
## the sky lingers a little later so dusk still reads as daylight.
const NIGHT_START := 19.0
const NIGHT_END := 6.0

static var _active: int = Profile.CLEAR


## Priority: a surge owns the sky, then night, then the calendar's weather.
static func choose(surging: bool = false) -> int:
	if surging:
		return Profile.SURGE
	var hour := WorldClock.get_hour()
	if hour >= NIGHT_START or hour < NIGHT_END:
		return Profile.NIGHT
	if Weather.kind_for_day(WorldClock.get_day()) != Weather.CLEAR:
		return Profile.WEATHER
	return Profile.CLEAR


static func set_active(profile: int) -> void:
	_active = profile


static func get_active() -> int:
	return _active


static func profile_name(profile: int) -> String:
	var entry: Dictionary = get_profile(profile)
	return String(entry.get("name", "Clear Day"))


static func get_profile(profile: int) -> Dictionary:
	return PROFILES.get(profile, PROFILES[Profile.CLEAR])
