class_name LoreWorldReactions
extends RefCounted
## How the playable world answers what Rowan has learned.
##
## A static service like `QuestLog` (no autoload). Its only state is the same
## `WorldState` and `LoreDatabase` record that already saves; every reader is
## derived, so a reload rebuilds the same world without new save fields.
##
## Stage 5 uses one investigation: finding the ledger crosses out a name in the
## old settlement, and resolving the First Child quest leaves a small silk mark
## on the door of the house that held the account.

const GATE_FACT := &"lore.reaction.first_child.gate"
const RESOLVED_FACT := &"lore.reaction.first_child.resolved"


static func refresh() -> void:
	var discovered := LoreDatabase.is_discovered(&"lore.first_child.ledger_fragment")
	WorldState.set_fact(GATE_FACT, discovered)
	var resolved := WorldState.has_outcome(QuestLog.FIRST_CHILD)
	WorldState.set_fact(RESOLVED_FACT, resolved)


static func crossed_name_out() -> bool:
	return WorldState.get_fact(GATE_FACT, false)


static func silk_mark_visible() -> bool:
	return WorldState.get_fact(RESOLVED_FACT, false)
