class_name MysteryLog
extends RefCounted
## Turns lore discoveries into real, staged investigations.
##
## A static service like `QuestLog` (no autoload). It does not own another save
## block: quest state lives in `QuestLog`, the ending in `WorldState`, and the
## stage summary is re-applied after a load from the discoveries already saved.
## Clues are optional by design — the player can miss some and still finish at
## the recorded resolution, but the archive shows the missing pieces.

const REWARD_XP := 40


## Called by LoreDatabase after any discovery. `clues` is the number of found
## entries for this mystery and `complete` is whether it reached its threshold.
static func refresh(
	mystery_id: StringName, definition: Dictionary, clues: int, complete: bool
) -> void:
	var quest_id := StringName(String(definition.get("quest_id", "")))
	if quest_id.is_empty() or not QuestLog.DEFS.has(quest_id):
		return

	if clues > 0 and not QuestLog.is_active(quest_id) and not QuestLog.is_completed(quest_id):
		QuestLog.start(quest_id)
		Events.notification_requested.emit(
			"A new question: %s" % String(definition.get("title", "a mystery"))
		)

	QuestLog.set_dynamic_summary(quest_id, _stage_text(definition, clues))

	if not complete or WorldState.has_outcome(quest_id):
		return

	# One ending, recorded once. The First Child's written resolution stops at
	# the Delay Protocol and deliberately leaves its last question open.
	QuestLog.complete(quest_id)
	WorldState.record_outcome(
		quest_id, StringName(String(definition.get("resolution_id", "resolved")))
	)
	WorldState.remember(&"npc.the_blind_seamstress", WorldState.DEED_HELPED, 1)
	Progression.add_xp(REWARD_XP)
	Events.notification_requested.emit(
		String(definition.get("resolution", "The record ends here."))
	)
	LoreWorldReactions.refresh()
	Events.town_state_changed.emit()


static func _stage_text(definition: Dictionary, clues: int) -> String:
	var stages: Array = definition.get("stages", [])
	var result := String(definition.get("question", "Follow the records."))
	for stage in stages:
		if clues >= int((stage as Dictionary).get("at", 99)):
			result = String((stage as Dictionary).get("text", result))
	return result


static func get_quest_id(mystery_id: StringName) -> StringName:
	var definition := LoreDatabase.get_mystery(mystery_id)
	return StringName(String(definition.get("quest_id", "")))
