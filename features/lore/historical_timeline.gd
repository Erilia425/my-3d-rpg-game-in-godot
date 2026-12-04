class_name HistoricalTimeline
extends RefCounted
## Conflicting accounts of the past, kept side by side.
##
## A static service like `LoreDatabase` (no autoload). The `outside` order is
## author-only chronology; it is shown here as an account, not as the truth.
## The `village` order is what the Hollow's own records say. Nothing is
## reconciled: an event marked contradictory stays contradictory.
##
## An event appears in the game only when its source lore entry has been found.

const TIMELINE_DIR := "res://data/lore/timelines/"

static var _timelines: Dictionary = {}
static var _loaded := false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var dir := DirAccess.open(TIMELINE_DIR)
	if dir == null:
		push_warning("HistoricalTimeline: cannot open %s" % TIMELINE_DIR)
		return
	for file_name in dir.get_files():
		if not file_name.ends_with(".json"):
			continue
		var file := FileAccess.open(TIMELINE_DIR + file_name, FileAccess.READ)
		if file == null:
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if parsed is Dictionary:
			var data: Dictionary = parsed
			var id := StringName(String(data.get("id", "")))
			if not id.is_empty():
				_timelines[id] = data


static func get_timelines() -> Dictionary:
	ensure_loaded()
	return _timelines.duplicate(true)


static func get_timeline(id: StringName) -> Dictionary:
	ensure_loaded()
	return _timelines.get(id, {})


## Events whose source record the player has discovered, in author order.
static func get_known_events(id: StringName) -> Array[Dictionary]:
	var timeline := get_timeline(id)
	var result: Array[Dictionary] = []
	for event in timeline.get("events", []):
		var entry: Dictionary = event
		var source := StringName(String(entry.get("source", "")))
		if not LoreDatabase.is_discovered(source):
			continue
		result.append(entry.duplicate(true))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("order", 0)) < int(b.get("order", 0))
	)
	return result


static func get_contradictions(id: StringName) -> int:
	var count := 0
	for event in get_known_events(id):
		if bool(event.get("contradiction", false)):
			count += 1
	return count
