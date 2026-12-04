class_name NpcDialogueChoices
extends RefCounted
## Two or three answers for an ordinary conversation with any villager.
##
## A static service like `QuestLog` (no autoload). It deliberately does not
## change quest text or the manner lines already written for each person: the
## choices are appended to whatever the NPC was going to say, and a chosen
## answer opens one short reply.
##
## Reputation changes once per person per answer per day. The day is stored as
## a counter value rather than part of the key, so the save does not grow a new
## fact for every day played.

const KIND := &"npc.kind"
const ASK := &"npc.ask"
const COLD := &"npc.cold"


static func choices_for(speaker: String) -> Array[Dictionary]:
	return [
		{"id": KIND, "text": "Thank them", "reply": _kind_reply(speaker)},
		{"id": ASK, "text": "Ask about the Hollow", "reply": _ask_reply(speaker)},
		{"id": COLD, "text": "Speak coldly", "reply": _cold_reply(speaker)},
	]


## Applies the reputation part of an answer. Returns false when the same answer
## has already been used today, so a conversation cannot be farmed.
static func apply(speaker: String, choice_id: StringName) -> bool:
	var key := _day_key(speaker, choice_id)
	var stamp := WorldClock.get_day() + 1
	if WorldState.get_counter(key) == stamp:
		return false
	WorldState.set_counter(key, stamp)

	var person := _person(speaker)
	match choice_id:
		KIND:
			WorldState.remember(person, WorldState.DEED_HELPED, 1)
			WorldState.add_counter(&"story.good_choices", 1)
			WorldState.add_mood(1)
		COLD:
			WorldState.remember(person, WorldState.DEED_REFUSED, -1)
			WorldState.add_counter(&"story.bad_choices", 1)
			WorldState.add_mood(-1)
		_:
			# "Ask" is free; it only reads knowledge the player already has.
			return true
	Events.town_state_changed.emit()
	return true


static func _person(speaker: String) -> StringName:
	return StringName("npc.%s" % speaker.to_snake_case())


static func _day_key(speaker: String, choice_id: StringName) -> StringName:
	return StringName("dialogue.%s.%s" % [String(_person(speaker)), String(choice_id)])


static func _used_today(speaker: String, choice_id: StringName) -> bool:
	return WorldState.get_counter(_day_key(speaker, choice_id)) == WorldClock.get_day() + 1


static func _kind_reply(speaker: String) -> PackedStringArray:
	if _used_today(speaker, KIND):
		return PackedStringArray(["You have already been kind to them today."])
	return PackedStringArray([
		"%s looks surprised, then warmer. Something in the village has been heard." % speaker
	])


static func _cold_reply(speaker: String) -> PackedStringArray:
	if _used_today(speaker, COLD):
		return PackedStringArray(["There is nothing left to say to them today."])
	return PackedStringArray([
		"%s goes quiet. The answer will be remembered in this house." % speaker
	])


## Reads what this person knows from the shared lore record without consuming
## the one-shot line their greeting may already have said.
static func _ask_reply(speaker: String) -> PackedStringArray:
	for entry in CharacterKnowledge.get_entries(_person(speaker)):
		var lore_id := StringName(entry.get("entry", &""))
		var needs := StringName(entry.get("needs", &""))
		if not LoreDatabase.is_discovered(lore_id):
			continue
		if not needs.is_empty() and not LoreDatabase.is_discovered(needs):
			continue
		var lines: PackedStringArray = entry.get("lines", PackedStringArray())
		if not lines.is_empty():
			return lines
	return PackedStringArray([
		"%s knows only their corner of the Hollow. Every answer here is partial, even from a friend." % speaker
	])
