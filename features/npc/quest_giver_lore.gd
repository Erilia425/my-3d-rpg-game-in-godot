class_name QuestGiverLore
extends RefCounted
## Lore for the ten quest givers, kept as data rather than scattered in scripts.
##
## No autoload, no save block and no new input action. `QuestlineHub` reads these
## lines into the existing `QuestNpc` exports, and `QuestlineAdventure` places a
## readable note from the same profile. The givers keep their archetype display
## names: no personal name is assigned here.
##
## Every entry is development material. See Shared_Lore/QUEST_GIVER_CHARACTERS.md
## for which parts are ESTABLISHED, ACCEPTED, PROPOSED or OPEN. These lines do not
## answer the fort's mystery, the Miner's abandoned mine, the Noble's heirloom or
## the Traveler's identity.

static var PROFILES: Dictionary = {
	"Veteran": {
		"role": "Former soldier",
		"daily": PackedStringArray([
			"I was there. That's all you need to know.",
			"The fort's records don't agree with each other. Someone ought to read them who wasn't there.",
			"I keep my tools in order. Buildings don't stay standing by themselves.",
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


## Ordinary-day lines. The fallback summary is kept if no profile exists.
static func greetings(npc_name: String, fallback: String) -> PackedStringArray:
	var result := PackedStringArray()
	var raw: Variant = profile(npc_name).get("daily", PackedStringArray())
	if raw is PackedStringArray:
		result = (raw as PackedStringArray).duplicate()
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
