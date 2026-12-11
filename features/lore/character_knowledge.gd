class_name CharacterKnowledge
extends RefCounted
## Who in the Hollow knows which pieces of history.
##
## A static service like `QuestLog` (no autoload). An NPC never learns everything
## because Rowan found a document: each person has a small, authored set of
## entries they could reasonably know, and only says something when the player
## has also found it. This keeps character knowledge partial and consistent.
##
## Lines are said once, recorded as a QuestLog flag, so a conversation does not
## repeat the same lore forever. A person's ordinary dialogue is untouched.

## person id -> Array of {entry, lines, needs}
## `entry` is the lore id the player must have discovered.
## `needs` is an optional second lore id the person must also know of.
static var KNOWLEDGE: Dictionary = {
	&"npc.the_blind_seamstress": [
		{
			"entry": &"lore.first_child.ledger_fragment",
			"lines": PackedStringArray([
				"You found the line in the old ledger. One unfinished child, and an account nobody closed. "
				+ "I knew of the account. I did not know the line was still readable.",
			]),
		},
		{
			"entry": &"lore.first_child.bone_accountants",
			"needs": &"lore.first_child.ledger_fragment",
			"lines": PackedStringArray([
				"Bone Accountants. Before my needles, before the Ledger. They tried to give that child an ending and it would not take. "
				+ "Ask the keepers what happened next; I was not there.",
			]),
		},
	],
	&"npc.auntie_bell": [
		{
			"entry": &"lore.first_child.ledger_fragment",
			"lines": PackedStringArray([
				"That old account again. I keep bread, not history, dear. But I remember a child nobody would name, and a loaf left out for them every winter.",
			]),
		},
	],
	&"npc.silas_graye": [
		{
			"entry": &"lore.first_child.bone_accountants",
			"lines": PackedStringArray([
				"Before the Ledger, the Bone Accountants. Different book, same mistake: they thought an ending could be forced. It can.",
				"Just not on that. The account is still open because the thing in it refused to close.",
			]),
		},
		{
			"entry": &"lore.first_child.first_correction",
			"needs": &"lore.first_child.bone_accountants",
			"lines": PackedStringArray([
				"Three minutes, they say. The Correction worked for three minutes. I have heard the number from two keepers and neither would look at me while saying it.",
			]),
		},
	],
	&"npc.corin_vale": [
		{
			"entry": &"lore.first_child.bone_accountants",
			"lines": PackedStringArray([
				"A tooth is a name, not a debt. The Accountants forgot that. They wanted a name to end something, and a name does not work that way.",
			]),
		},
	],
	&"npc.sister_holloway": [
		{
			"entry": &"lore.first_child.first_correction",
			"lines": PackedStringArray([
				"The candles here are for futures that never arrived. One of them was lit for a child before there was a village to light it in. Nobody remembers who lit it first.",
			]),
		},
	],
	&"npc.the_crow_collector": [
		{
			"entry": &"lore.first_child.margins",
			"lines": PackedStringArray([
				"Names, promises, birthdays. Left behind, all of them. I can give a memory back, but from the Margins I have taken things that were never put down.",
			]),
		},
	],
	&"npc.the_moth_dancer": [
		{
			"entry": &"lore.first_child.margins",
			"lines": PackedStringArray([
				"At the old settlement the trees keep trying to remember the shape of rooms. Dance there and you will find yourself following a step you did not learn.",
			]),
		},
		{
			"entry": &"lore.first_child.delay_protocol",
			"needs": &"lore.first_child.margins",
			"lines": PackedStringArray([
				"You found the Delay Protocol. It says four places were set at that table. I have only ever seen three. Did you invite someone, Rowan?",
			]),
		},
	],
	&"npc.tamsin_knead": [
		{
			"entry": &"lore.briarbank.markets",
			"lines": PackedStringArray([
				"You have heard of the markets, then. A bargain here is never only a price; there is always a second mark on the paper.",
			]),
		},
		{
			"entry": &"lore.briarbank.guilds",
			"needs": &"lore.briarbank.markets",
			"lines": PackedStringArray([
				"Guild work, animal work, cake work. It all stopped being ordinary the year the cake multiplied. We still trade; we just count twice now.",
			]),
		},
	],
	&"npc.ossa_marrow": [
		{
			"entry": &"lore.redmere.burial",
			"lines": PackedStringArray([
				"You have heard of Redmere, then. The bone grows because the boundary is kept, not because anyone died here.",
			]),
		},
		{
			"entry": &"lore.redmere.peacekeepers",
			"needs": &"lore.redmere.burial",
			"lines": PackedStringArray([
				"A Peacekeeper is a promise given weight. If you see one on the road, step aside. They are not there to hurt you, and they are not there to help.",
			]),
		},
	],
	&"npc.thatch": [
		{
			"entry": &"lore.first_child.margins",
			"lines": PackedStringArray([
				"Bees avoid the thin places. Not the fog — the other ones. The hives hum a different note there and I do not hum along.",
			]),
		},
	],
}


static func get_entries(person_id: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in KNOWLEDGE.get(person_id, []):
		result.append((entry as Dictionary).duplicate(true))
	return result


## Lines this person can say right now, given what the player has found.
## The `needs` field stops a person commenting before they have a reason to.
static func get_lines(person_id: StringName) -> PackedStringArray:
	var result := PackedStringArray()
	for entry in get_entries(person_id):
		var lore_id := StringName(entry.get("entry", &""))
		var needs := StringName(entry.get("needs", &""))
		if not LoreDatabase.is_discovered(lore_id):
			continue
		if not needs.is_empty() and not LoreDatabase.is_discovered(needs):
			continue
		if was_said(person_id, lore_id):
			continue
		result.append_array(entry.get("lines", PackedStringArray()))
	return result


## Returns the lines a person can say now and marks them spoken, so the same
## piece of history is not repeated every conversation.
static func take_lines(person_id: StringName) -> PackedStringArray:
	var result := PackedStringArray()
	for entry in get_entries(person_id):
		var lore_id := StringName(entry.get("entry", &""))
		var needs := StringName(entry.get("needs", &""))
		if not LoreDatabase.is_discovered(lore_id):
			continue
		if not needs.is_empty() and not LoreDatabase.is_discovered(needs):
			continue
		if was_said(person_id, lore_id):
			continue
		result.append_array(entry.get("lines", PackedStringArray()))
		say(person_id, lore_id)
	return result


static func say(person_id: StringName, lore_id: StringName) -> void:
	QuestLog.set_flag(StringName("lore.said.%s.%s" % [
		String(person_id).substr(4), String(lore_id)
	]))


static func was_said(person_id: StringName, lore_id: StringName) -> bool:
	return QuestLog.has_flag(StringName("lore.said.%s.%s" % [
		String(person_id).substr(4), String(lore_id)
	]))
