class_name CharacterProfile
extends RefCounted
## The player's name and looks, chosen once at New Game.
##
## This is deliberately a thin static service (the `QuestLog` / `Ledger` pattern,
## no autoload). Lore stays intact: the default is Rowan, and the story keeps
## calling him that. A renamed or retinted Rowan is still the same person with
## the same history — only the label on the HUD and the colours on his body
## change. The record is saved in `world.character`.

const DEFAULT_NAME := "Rowan"
const DEFAULT_LOOK: StringName = &"rowan"
const DEFAULT_BUILD: StringName = &"natural"

## `tint` multiplies the portrait and the primitive body colours. White is the
## canon Rowan look, so the default never changes how he appears.
const LOOKS: Array[Dictionary] = [
	{&"id": &"rowan", &"name": "Rowan", &"tint": Color(1.0, 1.0, 1.0, 1.0)},
	{&"id": &"ash", &"name": "Ash", &"tint": Color(1.0, 0.93, 0.86, 1.0)},
	{&"id": &"moss", &"name": "Moss", &"tint": Color(0.82, 1.0, 0.86, 1.0)},
	{&"id": &"dusk", &"name": "Dusk", &"tint": Color(0.82, 0.88, 1.0, 1.0)},
	{&"id": &"ember", &"name": "Ember", &"tint": Color(1.0, 0.83, 0.78, 1.0)},
	{&"id": &"frost", &"name": "Frost", &"tint": Color(0.9, 0.97, 1.0, 1.0)},
]

## Build only scales the visual body; it never touches collision or camera
## height, so a "Sturdy" Rowan cannot wedge himself in a doorway.
const BUILDS: Array[Dictionary] = [
	{&"id": &"lean", &"name": "Lean", &"scale": 0.93},
	{&"id": &"natural", &"name": "Natural", &"scale": 1.0},
	{&"id": &"sturdy", &"name": "Sturdy", &"scale": 1.07},
]

static var _display_name: String = DEFAULT_NAME
static var _look: StringName = DEFAULT_LOOK
static var _build: StringName = DEFAULT_BUILD


static func get_display_name() -> String:
	return _display_name


static func get_look() -> StringName:
	return _look


static func get_build() -> StringName:
	return _build


static func get_tint() -> Color:
	for entry in LOOKS:
		if StringName(entry[&"id"]) == _look:
			return entry[&"tint"] as Color
	return Color.WHITE


static func get_build_scale() -> float:
	for entry in BUILDS:
		if StringName(entry[&"id"]) == _build:
			return float(entry[&"scale"])
	return 1.0


## Copies only: a caller cannot edit the definition tables through this view.
static func get_look_list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in LOOKS:
		result.append((entry as Dictionary).duplicate())
	return result


static func get_build_list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in BUILDS:
		result.append((entry as Dictionary).duplicate())
	return result


static func set_profile(raw_name: String, look: StringName, build: StringName) -> void:
	_display_name = clean_name(raw_name)
	_look = look if _has_id(LOOKS, look) else DEFAULT_LOOK
	_build = build if _has_id(BUILDS, build) else DEFAULT_BUILD


## Keeps the name short and printable. An empty or invalid name falls back to
## Rowan, so a save can never end up with a nameless player.
static func clean_name(raw: String) -> String:
	var text := raw.strip_edges().substr(0, 20)
	const ALLOWED := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -'"
	var out := ""
	for character in text:
		if character in ALLOWED:
			out += character
	out = out.strip_edges()
	return out if not out.is_empty() else DEFAULT_NAME


static func reset() -> void:
	_display_name = DEFAULT_NAME
	_look = DEFAULT_LOOK
	_build = DEFAULT_BUILD


static func save_data() -> Dictionary:
	return {
		"name": _display_name,
		"look": String(_look),
		"build": String(_build),
	}


static func load_data(data: Dictionary) -> void:
	reset()
	if data.is_empty():
		return
	_display_name = clean_name(String(data.get("name", DEFAULT_NAME)))
	_look = StringName(String(data.get("look", DEFAULT_LOOK)))
	_build = StringName(String(data.get("build", DEFAULT_BUILD)))
	if not _has_id(LOOKS, _look):
		_look = DEFAULT_LOOK
	if not _has_id(BUILDS, _build):
		_build = DEFAULT_BUILD


static func _has_id(table: Array[Dictionary], id: StringName) -> bool:
	for entry in table:
		if StringName(entry[&"id"]) == id:
			return true
	return false
