class_name SpokenWords
extends RefCounted
## The optional spoken-word layer, with a keyboard/mouse equivalent for every
## phrase (Q32). No voice acting and no new input action: reading a word-stone
## teaches a phrase, and Field Notes lists the phrases you know.
##
## Everyone in the Hollow can say these words. What separates people is what
## they can contain and pay for, not who is allowed to speak.

const PHRASES: Array[Dictionary] = [
	{
		"id": &"word.remember", "word": "Remember",
		"fact": &"word.remember",
		"line": "Say it over a thing that is being forgotten. Memory is borrowed, never owned.",
	},
	{
		"id": &"word.settle", "word": "Settle",
		"fact": &"word.settle",
		"line": "Close an account without pretending it was never open. Debts are not evil; ignoring them is.",
	},
	{
		"id": &"word.release", "word": "Release",
		"fact": &"word.release",
		"line": "Let a held thing go. The Ledger will still have the record.",
	},
	{
		"id": &"word.bind", "word": "Bind",
		"fact": &"word.bind",
		"line": "Ask a thing to stay where it was put. Silk holds; honey carries; teeth anchor.",
	},
	{
		"id": &"word.witness", "word": "Witness",
		"fact": &"word.witness",
		"line": "Stand where something happened and let the Hollow count you as having seen it.",
	},
]


static func get_phrases() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for phrase in PHRASES:
		result.append((phrase as Dictionary).duplicate())
	return result


static func get_known() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for phrase in PHRASES:
		if WorldState.get_fact(StringName(phrase["fact"]), false):
			result.append((phrase as Dictionary).duplicate())
	return result


static func teach(fact: StringName) -> bool:
	if not has_phrase(fact):
		return false
	if WorldState.get_fact(fact, false):
		return false
	WorldState.set_fact(fact, true)
	Events.town_state_changed.emit()
	Events.notification_requested.emit("You have learned a word: %s" % word_for(fact))
	return true


static func has_phrase(fact: StringName) -> bool:
	for phrase in PHRASES:
		if StringName(phrase["fact"]) == fact:
			return true
	return false


static func word_for(fact: StringName) -> String:
	for phrase in PHRASES:
		if StringName(phrase["fact"]) == fact:
			return String(phrase["word"])
	return ""
