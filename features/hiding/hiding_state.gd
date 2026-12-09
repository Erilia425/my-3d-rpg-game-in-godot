class_name HidingState
extends RefCounted
## One transient fact: whether Rowan is currently inside a hiding place.
##
## A static service like `WorldClock`, `QuestLog` or `Ledger` — no autoload and
## no seventh service in the project settings. `PlayerController` is the only writer;
## creatures and fog are readers. The fact is deliberately never saved: a load
## always puts the player back outside, the same way sitting does.

static var _hidden := false


static func is_hidden() -> bool:
	return _hidden


static func set_hidden(value: bool) -> void:
	_hidden = value


static func reset() -> void:
	_hidden = false
