class_name FishingLog
extends RefCounted
## Rowan's record of the Listening River.
##
## A static service like `QuestLog` (no autoload). It holds only what fishing
## has taught him; the river conditions come from WorldClock and Weather, and
## the fish items live in the inventory. Saved under `world.fishing`.

const COMMON := &"riverfish"
const BELL := &"bellfish"
const VOICE := &"child_call"
const BRAMBLEFIN := &"bramblefin"
const GOLDSTRIPE := &"goldstripe"
const BUTTONFISH := &"buttonfish"
const ROOT_SLIP := &"root_slip"
const THREADFIN := &"threadfin"

static var _catches: Dictionary = {}
static var _best_cast: float = 0.0
static var _streak: int = 0


static func reset() -> void:
	_catches.clear()
	_best_cast = 0.0
	_streak = 0


static func record(kind: StringName, cast_quality: float) -> void:
	var key := String(kind)
	_catches[key] = int(_catches.get(key, 0)) + 1
	_best_cast = maxf(_best_cast, cast_quality)
	_streak += 1


static func miss() -> void:
	_streak = 0


static func count(kind: StringName) -> int:
	return int(_catches.get(String(kind), 0))


static func total() -> int:
	var sum := 0
	for value in _catches.values():
		sum += int(value)
	return sum


static func mastery() -> float:
	# Adaptive difficulty: the bite window narrows as Rowan learns the river.
	return clampf(float(total()) / 12.0, 0.0, 1.0)


static func best_cast() -> float:
	return _best_cast


static func get_catches() -> Dictionary:
	return _catches.duplicate(true)


static func save_data() -> Dictionary:
	return {
		"catches": _catches.duplicate(true),
		"best": _best_cast,
		"streak": _streak,
	}


static func load_data(data: Dictionary) -> void:
	reset()
	if data.has("catches") and data["catches"] is Dictionary:
		for key in (data["catches"] as Dictionary):
			_catches[String(key)] = maxi(0, int((data["catches"] as Dictionary)[key]))
	_best_cast = maxf(0.0, float(data.get("best", 0.0)))
	_streak = maxi(0, int(data.get("streak", 0)))
