class_name QuestGiverLore
extends RefCounted
## Lore for every quest giver, kept as data rather than scattered in scripts.
##
## Each profile has: an ordinary-day line, a history heard before the quest, a
## relationship, a private line held until turn-in, and a readable note. No
## autoload, no save block, no new input action and no personal name.
##
## See Shared_Lore/QUEST_GIVER_CHARACTERS.md for ESTABLISHED / ACCEPTED /
## PROPOSED / OPEN. Nothing here resolves the fort, the mine, the heirloom or
## the Traveler's identity.

static var PROFILES: Dictionary = {
	"Veteran": {
		"role": "Former soldier",
		"daily": PackedStringArray([
			"I was there. That's all you need to know.",
			"The fort's records don't agree with each other. Someone ought to read them who wasn't there.",
			"I keep my tools in order. Buildings don't stay standing by themselves.",
		]),
		"history": PackedStringArray([
			"Before the service I worked with wood. Floors, doors, repairs that didn't show.",
			"I still check a room's structure before I check who's in it. Old habit.",
		]),
		"relationship": PackedStringArray([
			"The Miner knows how to keep a roof up. We trade notes about old structures. That isn't friendship.",
		]),
		"private": PackedStringArray([
			"No. That name wasn't there. I would remember. I remember every name.",
			"I don't know which frightens me more: that it's written there, or that the hand looks like mine.",
		]),
		"note_title": "Duty roster",
		"note_lines": PackedStringArray([
			"A folded roster. Several names are crossed out. One has been written again in the same hand, slightly differently each time.",
			"The paper is older than the ink.",
		]),
	},
	"Shopkeeper": {
		"role": "Shopkeeper",
		"daily": PackedStringArray([
			"Morning. You're out early — bread or seeds?",
			"I know what people buy. I don't know why they buy it. That's the difference.",
			"One of my regulars hasn't been in for three days. They always came on Thursdays.",
		]),
		"history": PackedStringArray([
			"I took the shop over years ago. You learn a street by its purchases: who buys at dawn, who comes in after an argument.",
			"I began keeping a private list when the absences stopped looking ordinary.",
		]),
		"relationship": PackedStringArray([
			"One regular buys the same thing every week. They've never once said why.",
		]),
		"private": PackedStringArray([
			"I kept a list. Who came in, what they took, when they stopped coming. Nobody asked me to.",
			"There's a name on that list I've seen twice this week. The person swears they've never been here.",
		]),
		"note_title": "Shop ledger",
		"note_lines": PackedStringArray([
			"Ordinary purchases in a careful hand. Then a column of names with no goods against them.",
			"The last entry is a date nobody else marked.",
		]),
	},
	"Mage": {
		"role": "Mage",
		"daily": PackedStringArray([
			"It isn't a spellbook the way you're thinking. It's a record of what someone was trying to do.",
			"I told my apprentice: understanding a thing and controlling it are not the same.",
			"Please don't touch the jars. The labels are there for a reason.",
		]),
		"history": PackedStringArray([
			"I once had an apprentice. They were allowed to study a book that should have stayed shut.",
			"I enjoy teaching. That's the part I'm ashamed of, not the fear.",
		]),
		"relationship": PackedStringArray([
			"A supplier brings me odd ingredients and never asks what they're for. I've stopped asking too.",
		]),
		"private": PackedStringArray([
			"They weren't trying to hurt anyone. They were trying to bring someone back.",
			"That's the part I didn't tell you. I should have.",
		]),
		"note_title": "Corrected page",
		"note_lines": PackedStringArray([
			"The same sentence rewritten five times, each version more certain than the last.",
			"The final line is unfinished.",
		]),
	},
	"Miner": {
		"role": "Miner",
		"daily": PackedStringArray([
			"Don't touch the tools. They're set out in the order I use them.",
			"I know the difference between a cave-in and something that wants you to stay.",
			"You stop digging when the timber starts singing. That's the rule.",
		]),
		"history": PackedStringArray([
			"I worked the old silver mine. I know what's under it and what was sent out of it.",
			"I still walk to the entrance sometimes. Alone. With a rule I won't explain.",
		]),
		"relationship": PackedStringArray([
			"The Veteran asks about old tunnels. I answer about timber. We don't talk about the fort.",
		]),
		"private": PackedStringArray([
			"The last shipment wasn't silver. I knew that when I sent it.",
			"Some things get buried because somebody wants them out of sight. I was paid to keep digging anyway.",
		]),
		"note_title": "Old mine map",
		"note_lines": PackedStringArray([
			"One shaft is marked in two different hands. The second marking is newer than the mine's closure.",
		]),
	},
	"Noble": {
		"role": "Noble",
		"daily": PackedStringArray([
			"You'll forgive me if I'm careful about who I ask. A family name travels further than a person does.",
			"The heirloom is not valuable in the way people assume.",
			"I would prefer this be handled quietly.",
		]),
		"history": PackedStringArray([
			"I was raised to treat the family name as a responsibility, not a reward.",
			"I was told a story about the heirloom. I've begun to suspect the story was written for me.",
		]),
		"relationship": PackedStringArray([
			"Our attendant has served the house for years. They answer questions before they're asked.",
		]),
		"private": PackedStringArray([
			"It was never about the title. It was given to us by someone who disappeared.",
			"I was told a story about it. I've begun to suspect the story was written for me.",
		]),
		"note_title": "Family inventory",
		"note_lines": PackedStringArray([
			"One entry has been erased and rewritten so many times the paper is thin.",
			"Whatever was listed there, the family stopped naming it.",
		]),
	},
	"Traveler": {
		"role": "Traveler",
		"daily": PackedStringArray([
			"I'm only passing through. I've said that to three people today and none of them believed me.",
			"You know the old roads better than I do. That's why I'm asking.",
			"I don't answer questions about the colour of my coat.",
		]),
		"history": PackedStringArray([
			"I arrived with very little luggage and a careful knowledge of old roads.",
			"I've been seen at different hours in different places. Nobody can say where I sleep.",
		]),
		"relationship": PackedStringArray([
			"Someone here recognises me and pretends not to. I let them.",
		]),
		"private": PackedStringArray([
			"You have the artifact. Good. You were told only part of its history — that was deliberate.",
			"The rest is not mine to give. Not yet.",
		]),
		"note_title": "Road distances",
		"note_lines": PackedStringArray([
			"A page of distances in a careful hand. One location is circled that appears on no village map.",
			"There is no name beside it.",
		]),
	},
	"Hunter": {
		"role": "Hunter",
		"daily": PackedStringArray([
			"My family asked you, so I'll say it once: follow the tracks, don't widen them.",
			"A hunter's camp is a promise to come back. His hasn't been taken down.",
			"I don't chase beasts. I follow people who do.",
		]),
		"history": PackedStringArray([
			"I learned the trade from a family that kept a camp ready for anyone who came back.",
			"I follow the people who chase beasts, not the beasts themselves. That's a different job.",
		]),
		"relationship": PackedStringArray([
			"A former partner still leaves a place by the fire. Nobody has used it in years.",
		]),
		"private": PackedStringArray([
			"The tracks you found weren't his. He was following someone else.",
			"Beast or no beast, he went into those caves for a reason he never wrote down.",
		]),
		"note_title": "Camp tally",
		"note_lines": PackedStringArray([
			"Three bedrolls. Four sets of prints leading in, three leading out.",
			"The fourth set stops at the cave mouth.",
		]),
	},
	"Merchant": {
		"role": "Merchant",
		"daily": PackedStringArray([
			"Three people owe me money. Two would pay if I asked nicely. One has a reason.",
			"I keep accounts because people forget. That's all.",
			"You can ask them why they ran. I can't make them answer.",
		]),
		"history": PackedStringArray([
			"I've kept the accounts longer than anyone has asked to see them.",
			"The third debtor's entry has no amount against it. Only a date and a place.",
		]),
		"relationship": PackedStringArray([
			"That debtor's sibling still comes in and never buys anything. I never ask.",
		]),
		"private": PackedStringArray([
			"The third debtor didn't steal from me. They took something I'd have hidden too.",
			"I still want the coins back. That doesn't mean I want them found.",
		]),
		"note_title": "Debt ledger",
		"note_lines": PackedStringArray([
			"Three columns. The third has no amounts — only a date and a place.",
		]),
	},
	"Priest": {
		"role": "Priest",
		"daily": PackedStringArray([
			"The field still gives things back. Not all of them should be picked up.",
			"I collect names, not relics. A name is enough to pray with.",
			"The crypt was sealed for a reason. Please be careful with it.",
		]),
		"history": PackedStringArray([
			"I keep a box of letters nobody has claimed. A name is enough to pray with; a letter is harder.",
			"I was told the crypt was sealed for a reason. I was never told which one.",
		]),
		"relationship": PackedStringArray([
			"A villager brings me a name every year and refuses to say where they found it.",
		]),
		"private": PackedStringArray([
			"One name on the belongings doesn't match the register. It was crossed out before the battle.",
			"I've been asking the wrong question. I wanted to know who died here. I should have asked who was never listed.",
		]),
		"note_title": "Burial register",
		"note_lines": PackedStringArray([
			"One name has been scratched out, then pressed back into the paper from the other side.",
		]),
	},
	"Oren Vale": {
		"role": "Cider Miller",
		"daily": PackedStringArray([
			"The press can wait until morning. Sit by the fire a while.",
			"The mill wheel keeps turning in my head, even after I come home.",
			"Finch sleeps lightly. He hears every bird beyond the window.",
		]),
		"history": PackedStringArray([
			"I've worked the press since before anyone thought to ask what it cost me.",
			"I planted something behind the farmhouse and watered it for three days. I still don't say what it was.",
		]),
		"relationship": PackedStringArray([
			"Bell knows the orchard better than anyone. She has never asked about the bare circle of soil.",
		]),
		"private": PackedStringArray([
			"Three days. That's all it took. I still don't know what I planted.",
			"He calls me Father. I answer to it. That's the part I don't talk about.",
		]),
		"note_title": "Behind the farmhouse",
		"note_lines": PackedStringArray([
			"The soil has never grown grass in a perfect circle there. Nothing has been planted in it since.",
		]),
	},
	"Mara Vale": {
		"role": "Farmkeeper",
		"daily": PackedStringArray([
			"The orchard is older than the house. The apples still know which way the sun moves.",
			"Finch sleeps lightly. He hears every bird beyond the window.",
			"There's a basket by the door for anything you find in the fields. Leave it there.",
		]),
		"history": PackedStringArray([
			"I've kept this farm going longer than anyone thinks to ask about. The orchard predates the house.",
			"Every year I leave one planting row blank. I've never given a reason and nobody's demanded one.",
		]),
		"relationship": PackedStringArray([
			"Finch hears things beyond the window. I've learned to go quiet when he does.",
		]),
		"private": PackedStringArray([
			"I've kept this farm going longer than anyone asks about. That's the part I don't talk about.",
			"The house keeps its debts. I've learned to keep mine in the orchard.",
		]),
		"note_title": "Planting record",
		"note_lines": PackedStringArray([
			"Three rows marked for apples. A fourth is left blank every year, even when the others are full.",
		]),
	},
}


static func profile(npc_name: String) -> Dictionary:
	var raw: Variant = PROFILES.get(npc_name, {})
	if raw is Dictionary:
		return raw as Dictionary
	return {}


static func role_for(npc_name: String) -> String:
	var raw: Variant = profile(npc_name).get("role", "Quest giver")
	if raw is String:
		return raw as String
	return "Quest giver"


## Ordinary-day lines, plus the history and relationship that make the giver a
## person before the quest starts. The fallback summary is kept if no profile.
static func greetings(npc_name: String, fallback: String) -> PackedStringArray:
	var result := PackedStringArray()
	var entry := profile(npc_name)
	for key in ["daily", "history", "relationship"]:
		var raw: Variant = entry.get(key, PackedStringArray())
		if raw is PackedStringArray:
			result.append_array(raw as PackedStringArray)
	if result.is_empty():
		result.append(fallback)
	return result


## The things they do not say until the errand is finished.
static func turn_in(npc_name: String, fallback: PackedStringArray) -> PackedStringArray:
	var result := fallback.duplicate()
	var raw: Variant = profile(npc_name).get("private", PackedStringArray())
	if raw is PackedStringArray:
		result.append_array(raw as PackedStringArray)
	return result


static func note_title(npc_name: String) -> String:
	var raw: Variant = profile(npc_name).get("note_title", "Note")
	if raw is String:
		return raw as String
	return "Note"


static func note_lines(npc_name: String) -> PackedStringArray:
	var raw: Variant = profile(npc_name).get("note_lines", PackedStringArray())
	if raw is PackedStringArray:
		return (raw as PackedStringArray).duplicate()
	return PackedStringArray()
