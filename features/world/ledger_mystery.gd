class_name LedgerMystery
extends RefCounted
## The Ledger's Impossible Entry: a deduction investigation spread over town.
##
## Evidence is written as ordinary WorldState facts by the readable notes, so
## nothing here needs its own save block. It reads the record, offers three
## explanations, and writes one outcome once.

const QUEST := &"quest.ledger_impossible_entry"

const EVIDENCE: Dictionary = {
	&"entry": &"mystery.ledger.entry",
	&"signature": &"mystery.ledger.signature",
	&"witness": &"mystery.ledger.witness",
	&"date": &"mystery.ledger.date",
}

const EXPLANATIONS: Array[String] = [
	"The debt is real and Bell owes it.",
	"The Ledger invented the debt to balance itself.",
	"The debt is real, but the name attached to it is wrong.",
]
const ANSWER := 2

const OUTCOME_LINE := (
	"The date and the signature agree. The witness does not. Someone wrote a "
	+ "real promise under the wrong name, and the Ledger has been keeping the "
	+ "shape of the mistake ever since."
)


static func has_evidence(id: StringName) -> bool:
	return WorldState.get_fact(StringName(EVIDENCE.get(id, &"")), false)


static func found_count() -> int:
	var total := 0
	for id in EVIDENCE:
		if has_evidence(StringName(id)):
			total += 1
	return total


static func can_investigate() -> bool:
	return found_count() == EVIDENCE.size()


static func is_solved() -> bool:
	return QuestLog.is_completed(QUEST)


## Returns a dictionary with `ok`, `text` and optionally `reward`.
static func propose(index: int) -> Dictionary:
	if QuestLog.is_completed(QUEST):
		return {"ok": false, "text": "The entry is already answered. The Ledger keeps the record."}
	if not can_investigate():
		return {
			"ok": false,
			"text": "Only %d of %d pieces of evidence are in hand." % [found_count(), EVIDENCE.size()],
		}
	if index < 0 or index >= EXPLANATIONS.size():
		return {"ok": false, "text": "That is not an explanation."}

	if index != ANSWER:
		WorldState.add_counter(&"mystery.ledger.wrong_answers", 1)
		return {
			"ok": false,
			"text": "The papers do not agree with that. Look at the witness again.",
		}

	QuestLog.complete(QUEST)
	WorldState.record_outcome(QUEST, &"completed")
	WorldState.remember(&"npc.silas_graye", WorldState.DEED_HELPED, 1)
	WorldState.set_fact(&"fact.ledger.entry.resolved", true)
	Events.town_state_changed.emit()
	return {
		"ok": true,
		"text": OUTCOME_LINE,
		"reward": &"item.ledger_page",
	}
