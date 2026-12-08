class_name QuestLog
extends RefCounted
## Tracks which quests the player has started and finished.
##
## A static service like `WorldClock`: the project keeps its six approved
## autoloads, and there is exactly one quest log per running game. `Game` saves
## it inside the `world` block of the save file, next to the clock, and clears it
## for a new game.
##
## Definitions live in `DEFS`; only progress lives in `_active` / `_completed`.
## A quest is described by an id, a title, and one short summary line. Anything
## larger (objectives, rewards, branching) belongs in a `QuestData` resource in a
## later phase. See AGENTS.md sections 4.5 and 4.6.

const SPOREBREAD := &"quest.sporebread"
const ROWAN_LEDGER := &"quest.rowan_ledger"
const THATCH_HIVE := &"quest.thatch_hive"
const SEAMSTRESS_THREAD := &"quest.seamstress_thread"
## Small one-line errands in the two outlying villages. They are deliberately
## simple: a single delivery and a single reward, so the villages have a reason
## to be visited without growing a second quest system.
const ASHFALL_MUSHROOMS := &"quest.ashfall_mushrooms"
const ASHFALL_SNAGS := &"quest.ashfall_snags"
const THORNRIDGE_STONE := &"quest.thornridge_stone"
const THORNRIDGE_ORE := &"quest.thornridge_ore"
## The first multi-outcome notice-board story: Sister Holloway's bell rope.
const CHAPEL_BELL := &"quest.chapel_bell"
## Master Orrin's bone errand: six shards from the Bone Meadow for Boneguard.
const BONE_FORGE := &"quest.bone_forge"
## The Bone Warden's follow-up: a Heartstone for the Marrow Blade.
const BONE_WARDEN := &"quest.bone_warden"
## The First Child investigation. Its summary changes as clues are discovered.
const FIRST_CHILD := &"quest.first_child"

const LEDGER_IMPOSSIBLE := &"quest.ledger_impossible_entry"
## Boss errands from the two teachers who understand the materials.
const SEAMSTRESS_SPIDERS := &"quest.seamstress_spiders"
const THATCH_BEES := &"quest.thatch_bees"
## Corin's recovered-tooth investigation. A physical tooth, a tracked creature,
## an Anchor, and a Ledger consequence are recorded independently.
const WEIGHT_OF_TOOTH := &"quest.weight_of_a_tooth"

const DEFS: Dictionary = {
	WEIGHT_OF_TOOTH: {
		"title": "Weight of a Tooth",
		"summary": (
			"Recover a tooth, follow a creature's trail, spend an Anchor, "
			+ "and return to Corin Vale."
		),
	},
	&"quest.trouble_at_old_mill": {
		"title": "Trouble at the Old Mill",
		"summary": "Miller asks you to investigate noises beneath an abandoned mill.",
	},
	&"quest.hunters_last_trail": {
		"title": "Hunter's Last Trail",
		"summary": "Hunter's Family needs help finding a renowned hunter pursuing a legendary beast.",
	},
	&"quest.forgotten_fort": {
		"title": "The Forgotten Fort",
		"summary": "Veteran wants an abandoned military fort cleared and its hidden records investigated.",
	},
	&"quest.shadows_on_main_street": {
		"title": "Shadows on Main Street",
		"summary": "Shopkeeper asks for help after townspeople disappear after sunset.",
	},
	&"quest.lost_spellbook": {
		"title": "The Lost Spellbook",
		"summary": "Mage needs an apprentice's dangerous spellbook recovered and what it affected dealt with.",
	},
	&"quest.debt_collector": {
		"title": "Debt Collector",
		"summary": "Merchant needs help finding three debtors and resolving a dispute.",
	},
	&"quest.echoes_of_battlefield": {
		"title": "Echoes of the Battlefield",
		"summary": "Priest seeks fallen soldiers' belongings, haunting source, crypt, and rest on a World War II battlefield.",
	},
	&"quest.devils_mine": {
		"title": "The Devil's Mine",
		"summary": "Miner wants an old silver mine explored and valuable ore recovered.",
	},
	&"quest.noble_favor": {
		"title": "A Noble Favor",
		"summary": "Noble asks for help recovering a stolen family heirloom.",
	},
	&"quest.traveler_in_black": {
		"title": "The Traveler in Black",
		"summary": "A mysterious stranger requests help retrieving an artifact.",
	},
	&"quest.farm_main": {
		"title": "Farm Main Quest",
		"summary": "Mara Vale asks you to inspect the Farmhouse, Barn, and Cider Mill, restore farm work, and return.",
	},
	LEDGER_IMPOSSIBLE: {
		"title": "The Ledger's Impossible Entry",
		"summary": (
			"Four pieces of evidence contradict one debt in the Ledger. "
			+ "Arrange them on the investigation board and name what is wrong."
		),
	},
	SEAMSTRESS_SPIDERS: {
		"title": "The Web's Old Mother",
		"summary": (
			"Take the Webbed Stair south of the old cottages and settle the "
			+ "Spider Mother, then return to the Blind Seamstress."
		),
	},
	THATCH_BEES: {
		"title": "The Two Hives",
		"summary": (
			"Go through the apiary gate east of the Hive Tower and settle both "
			+ "bee bosses, then return to Thatch."
		),
	},
	SPOREBREAD: {
		"title": "Sporebread for Auntie Bell",
		"summary": "Bring Auntie Bell one Sporebread.",
	},
	ROWAN_LEDGER: {
		"title": "The Ledger's Debt",
		"summary": "Fern found a page torn from your ledger. Read the ledger on your desk.",
	},
	THATCH_HIVE: {
		"title": "Flowers for the Hive",
		"summary": "Bring Thatch one Flower for the Hive Tower's bees.",
	},
	SEAMSTRESS_THREAD: {
		"title": "Thread for the Seamstress",
		"summary": "Bring the Blind Seamstress one Hearth-Silk Thread.",
	},
	ASHFALL_MUSHROOMS: {
		"title": "Mushrooms for the Pot",
		"summary": "Bring Maren Ash two Mushrooms for the village pot.",
	},
	ASHFALL_SNAGS: {
		"title": "Deadfall for the Boardwalk",
		"summary": "Bring Pell three Spruce Logs for the bog boardwalk.",
	},
	THORNRIDGE_STONE: {
		"title": "Stone for the Causeway",
		"summary": "Bring Bryn Thorne three Fieldstone for the bridge repairs.",
	},
	THORNRIDGE_ORE: {
		"title": "Ore for the Quarry",
		"summary": "Bring Sable two Iron Ore from the hills.",
	},
	CHAPEL_BELL: {
		"title": "The Bell Rope",
		"summary": "Bring Sister Holloway two Hearth-Silk Thread for the chapel bell rope.",
	},
	BONE_FORGE: {
		"title": "Bone for the Forge",
		"summary": "Bring Master Orrin six Bone Shards from the Bone Meadow.",
	},
	BONE_WARDEN: {
		"title": "The Warden's Heart",
		"summary": "Bring the Bone Warden a Heartstone from the meadow.",
	},
	FIRST_CHILD: {
		"title": "The First Child",
		"summary": "An old account is still open. Follow the records the Hollow left behind.",
	},
}

## IDs currently in progress, mapped to `true`. A dictionary rather than an
## array so lookups stay O(1) and duplicates are impossible.
static var _active: Dictionary = {}
static var _completed: Dictionary = {}
## Named one-shot world events (gifts given, places visited). Kept here so they
## ride along in the same save block as quest progress without new autoloads.
static var _flags: Dictionary = {}
## Investigations replace their summary as clues arrive. Not saved: the mystery
## service re-applies it after a load.
static var _dynamic_summaries: Dictionary = {}


static func set_dynamic_summary(id: StringName, text: String) -> void:
	_dynamic_summaries[id] = text


static func clear_dynamic_summaries() -> void:
	_dynamic_summaries.clear()


static func reset() -> void:
	_active.clear()
	_completed.clear()
	_flags.clear()


## Records a one-shot world event by name. Returns true only the first time, so
## callers can gate a reward on it.
static func set_flag(flag: StringName) -> bool:
	if flag == &"" or _flags.has(flag):
		return false
	_flags[flag] = true
	return true


static func has_flag(flag: StringName) -> bool:
	return _flags.has(flag)


static func clear_flag(flag: StringName) -> void:
	_flags.erase(flag)


static func start(id: StringName) -> bool:
	if id == &"" or _active.has(id) or _completed.has(id):
		return false
	_active[id] = true
	return true


static func is_active(id: StringName) -> bool:
	return _active.has(id)


static func is_completed(id: StringName) -> bool:
	return _completed.has(id)


## Quest ids currently in progress, in the order they were started.
static func get_active_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: Variant in _active.keys():
		ids.append(StringName(id))
	return ids


## Quest ids already finished, in the order they were completed.
static func get_completed_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: Variant in _completed.keys():
		ids.append(StringName(id))
	return ids


## Marks a quest finished. Returns true only on the first completion, so callers
## can gate a reward on the return value.
static func complete(id: StringName) -> bool:
	if id == &"" or _completed.has(id):
		return false
	_active.erase(id)
	_completed[id] = true
	return true


## Gives up on an active quest on purpose. Unlike `complete()` this does not mark
## it finished, because the player did not do it: the quest simply leaves the
## journal. Returns true only when the quest was actually in progress, so a
## caller can refuse to record a refusal for a quest nobody asked for.
static func abandon(id: StringName) -> bool:
	if id == &"" or not _active.has(id):
		return false
	_active.erase(id)
	return true


static func get_title(id: StringName) -> String:
	var def: Dictionary = DEFS.get(id, {})
	return LocaleText.translate(String(def.get("title", "")))


static func get_summary(id: StringName) -> String:
	if _dynamic_summaries.has(id):
		return LocaleText.translate(String(_dynamic_summaries[id]))
	var def: Dictionary = DEFS.get(id, {})
	return LocaleText.translate(String(def.get("summary", "")))


## One line per active quest for the HUD tracker. Empty when nothing is active,
## so the caller can hide the label.
static func get_tracker_text() -> String:
	if _active.is_empty():
		return ""

	var lines := PackedStringArray()
	for id in _active.keys():
		var title := get_title(id)
		if title.is_empty():
			continue
		lines.append(title)

	if lines.is_empty():
		return ""
	return "Quests\n" + "\n".join(lines)


static func save_data() -> Dictionary:
	return {
		"active": _active.keys(),
		"completed": _completed.keys(),
		"flags": _flags.keys(),
	}


## Restores the log, ignoring unknown or malformed entries instead of failing.
static func load_data(data: Dictionary) -> void:
	reset()

	for id: Variant in data.get("active", []):
		_active[StringName(id)] = true
	for id: Variant in data.get("completed", []):
		_completed[StringName(id)] = true
	for flag: Variant in data.get("flags", []):
		_flags[StringName(flag)] = true
