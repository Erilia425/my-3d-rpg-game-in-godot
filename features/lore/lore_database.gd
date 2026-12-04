class_name LoreDatabase
extends RefCounted
## The playable copy of the lore library.
##
## A static service like `QuestLog` and `WorldState` (no autoload). Definitions
## are plain JSON under `data/lore/`, generated from the untouched Obsidian
## documents. Only discovered ids are saved; the definitions are read-only.
##
## Author-only status is never shown to the player. The archive displays
## `reliability` instead, so a partial or contradictory record is visible as a
## mystery rather than as an author's opinion.

const ENTRY_DIR := "res://data/lore/entries/"
const MYSTERY_DIR := "res://data/lore/mysteries/"

static var _entries: Dictionary = {}
static var _mysteries: Dictionary = {}
static var _discovered: Dictionary = {}
static var _loaded := false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_load_dir(ENTRY_DIR, _entries)
	_load_dir(MYSTERY_DIR, _mysteries)


static func _load_dir(path: String, into: Dictionary) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		push_warning("LoreDatabase: cannot open %s" % path)
		return
	for file_name in dir.get_files():
		if not file_name.ends_with(".json"):
			continue
		var file := FileAccess.open(path + file_name, FileAccess.READ)
		if file == null:
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if parsed is Dictionary:
			var data: Dictionary = parsed
			var id := StringName(String(data.get("id", "")))
			if not id.is_empty():
				into[id] = data


static func get_entry(id: StringName) -> Dictionary:
	ensure_loaded()
	return _entries.get(id, {})


static func has_entry(id: StringName) -> bool:
	ensure_loaded()
	return _entries.has(id)


static func get_all_entries() -> Dictionary:
	ensure_loaded()
	return _entries.duplicate(true)


static func get_mystery(id: StringName) -> Dictionary:
	ensure_loaded()
	return _mysteries.get(id, {})


static func get_mysteries() -> Dictionary:
	ensure_loaded()
	return _mysteries.duplicate(true)


static func discover(id: StringName) -> bool:
	ensure_loaded()
	if not _entries.has(id) or _discovered.has(id):
		return false
	_discovered[id] = true
	var entry: Dictionary = _entries[id]
	var flag := StringName(String(entry.get("discovery_flag", "")))
	if not flag.is_empty() and not QuestLog.has_flag(flag):
		QuestLog.set_flag(flag)
	WorldLocations.discover_by_lore(id)
	# Refresh the investigation attached to this entry. Clues are counted from
	# only what the player has actually discovered.
	_refresh_mystery(StringName(String(entry.get("mystery_id", ""))))
	LoreWorldReactions.refresh()
	Events.town_state_changed.emit()
	return true


static func _refresh_mystery(mystery_id: StringName) -> void:
	if mystery_id.is_empty() or not _mysteries.has(mystery_id):
		return
	var definition: Dictionary = _mysteries[mystery_id]
	var clues := get_clues(mystery_id)
	MysteryLog.refresh(
		mystery_id, definition, clues.size(),
		clues.size() >= int(definition.get("resolves_at", 99))
	)


## Re-applies staged quest summaries and endings after a load. Quest and world
## state already persist; this only restores the derived presentation state.
static func refresh_all_mysteries() -> void:
	for id in _mysteries:
		_refresh_mystery(StringName(id))
	LoreWorldReactions.refresh()


static func is_discovered(id: StringName) -> bool:
	ensure_loaded()
	return _discovered.has(id)


static func get_discovered() -> Array[StringName]:
	ensure_loaded()
	var result: Array[StringName] = []
	for id in _discovered:
		result.append(StringName(id))
	return result


## Only entries connected to a mystery and already discovered count as clues.
static func get_clues(mystery_id: StringName) -> Array[StringName]:
	ensure_loaded()
	var mystery: Dictionary = _mysteries.get(mystery_id, {})
	var result: Array[StringName] = []
	for entry_id in mystery.get("entry_ids", []):
		var id := StringName(entry_id)
		if _discovered.has(id):
			result.append(id)
	return result


static func get_mystery_progress(mystery_id: StringName) -> int:
	return get_clues(mystery_id).size()


static func is_mystery_complete(mystery_id: StringName) -> bool:
	var mystery: Dictionary = _mysteries.get(mystery_id, {})
	if mystery.is_empty():
		return false
	return get_mystery_progress(mystery_id) >= int(mystery.get("resolves_at", 99))


static func save_data() -> Dictionary:
	return {"discovered": _discovered.keys()}


static func load_data(data: Dictionary) -> void:
	ensure_loaded()
	_discovered.clear()
	for id in data.get("discovered", []):
		var key := StringName(String(id))
		if _entries.has(key):
			_discovered[key] = true


static func reset() -> void:
	_discovered.clear()
