extends Node
## Four seasons derived from the calendar, their dressing, and the HUD line.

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
	_check_mapping()
	await _check_town()
	_finish()


func _check_mapping() -> void:
	_check(Seasons.name_for_day(1) == "Spring", "day 1 is spring")
	_check(Seasons.name_for_day(7) == "Spring", "day 7 is still spring")
	_check(Seasons.name_for_day(8) == "Summer", "day 8 is summer")
	_check(Seasons.name_for_day(14) == "Summer", "day 14 is still summer")
	_check(Seasons.name_for_day(15) == "Autumn", "day 15 is autumn")
	_check(Seasons.name_for_day(22) == "Winter", "day 22 is winter")
	_check(Seasons.name_for_day(28) == "Winter", "day 28 is still winter")
	_check(Seasons.name_for_day(29) == "Spring", "day 29 wraps to spring")
	_check(Seasons.day_of_season(22) == 1, "winter starts on its day 1")
	_check(Seasons.YEAR_DAYS == Seasons.DAYS_PER_SEASON * Seasons.NAMES.size(), "the year is four seasons long")
	_check(Seasons.describe(1) == "Spring · day 1 of 7", "the HUD line names season and day")
	# Seasons must not change the weather calendar the existing suite asserts.
	_check(Weather.kind_for_day(1) == Weather.CLEAR, "spring does not change an ordinary day")
	_check(Weather.kind_for_day(7) == Weather.RAIN, "the seventh day still rains")
	_check(Weather.kind_for_day(9) == Weather.FOG, "the ninth day is still misty")


func _check_town() -> void:
	WorldClock.set_day(22)
	Game.set_state(Game.State.PLAYING)
	var town: Node = (preload("res://scenes/town.tscn") as PackedScene).instantiate()
	add_child(town)
	await get_tree().process_frame
	await get_tree().process_frame

	var dressing: Node = town.find_child("SeasonDressing", true, false)
	_check(dressing != null, "the town carries seasonal dressing")
	if dressing != null:
		_check(int(dressing.call("get_season_index")) == 3, "a winter day dresses the town as winter")
		_check(dressing.find_child("SeasonParticles", true, false) != null, "winter has falling snow")
		WorldClock.set_day(8)
		dressing.call("redress_now")
		_check(
			dressing.find_child("SeasonParticles", true, false) == null,
			"summer has no falling particles"
		)
		WorldClock.set_day(15)
		dressing.call("redress_now")
		_check(
			dressing.find_child("SeasonParticles", true, false) != null,
			"autumn brings leaves"
		)
		WorldClock.set_day(1)
		dressing.call("redress_now")
		_check(
			dressing.find_child("SeasonParticles", true, false) != null,
			"spring brings pollen"
		)

	# Winter rain is snow: the rain emitter must be silent on a winter rain day.
	# Direct child: the ambience node also has a child called "Weather".
	var weather: Node = town.get_node_or_null("Weather")
	_check(weather != null, "the town has weather")
	if weather != null:
		WorldClock.set_day(28)
		weather.call("refresh_now")
		_check(bool(weather.call("is_snowing")), "a winter rain day is snow")
		_check(not bool(weather.call("is_raining")), "a winter rain day is not rain")
		var rain := weather.get("_rain") as CPUParticles3D
		_check(rain != null and not rain.emitting, "the rain emitter is silent in winter")
		WorldClock.set_day(7)
		weather.call("refresh_now")
		_check(bool(weather.call("is_raining")), "a spring rain day is still rain")
		_check(rain != null and rain.emitting, "the rain emitter runs in spring")
	WorldClock.set_day(1)

	var season_label: Node = town.find_child("SeasonLabel", true, false)
	_check(season_label != null, "the HUD has a season line")
	if season_label != null:
		# The label refreshes on the HUD's half-second tick; ask it to refresh
		# now instead of waiting on wall-clock time.
		var hud: Node = town.find_child("HUD", true, false)
		if hud != null:
			hud.call("_refresh_clock")
		_check(String((season_label as Label).text).contains("Spring"), "the season line follows the clock")
	town.free()


func _finish() -> void:
	WorldClock.reset()
	if _failed.is_empty():
		print("SEASONS_SMOKE_OK (%d checks)" % _checks)
		get_tree().quit(0)
	else:
		push_error("SEASONS_SMOKE_FAILED: %s" % ", ".join(_failed))
		get_tree().quit(1)
