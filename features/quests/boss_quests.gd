class_name BossQuests
extends RefCounted
## Two boss errands given by the teachers who understand the materials.
##
## A static service like `QuestLog` (no autoload). Progress lives in `QuestLog`
## under normal quest ids, so the journal, save file and F4 console already know
## about it. The defeat itself is read from the systems that recorded it: a boss
## outcome for the Spider Mother, and the two bee defeat flags for Thatch.
##
## The teacher keeps every line they already had. These lines are *appended* to
## the conversation, and the reward is paid once when the quest is turned in.

const SEAMSTRESS_SPIDERS := &"quest.seamstress_spiders"
const THATCH_BEES := &"quest.thatch_bees"

## Plain arrays are used because Godot does not accept PackedStringArray(...)
## inside a constant expression. Callers convert at the point of use.
const DEFS: Dictionary = {
	SEAMSTRESS_SPIDERS: {
		"title": "The Web's Old Mother",
		"summary": (
			"The Blind Seamstress wants the Spider Mother dealt with. Take the "
			+ "Webbed Stair south of the old cottages, past the violet lanterns, "
			+ "and come back when her story is settled."
		),
		"offer": [
			"There is an old mother under the cottages, and her children keep coming back.",
			"Take the Webbed Stair south of the old houses. The violet lanterns mark it. "
			+ "The Spider Mother waits below; the Web Below opens beside the same stair.",
			"End her wandering for me. You need not enjoy it. Just come back and tell me it is done.",
		],
		"waiting": [
			"The Webbed Stair is still where I told you: south of the old cottages, "
			+ "between the violet lanterns. The old mother is below.",
		],
		"complete": [
			"So the Web's old mother is finished. Sit down; you have earned a moment.",
			"Take these threads for your trouble. I had them set aside for a cloak.",
		],
		"craft": [
			"Now for what she left you. A Spindle — broken, living or open — with "
			+ "Marrow Silk and Hearth-Silk Thread makes a Spindle Cloak. It is good "
			+ "for anyone who walks where memory is thick.",
			"The kind of spindle changes the cloak's story, not the way it is sewn. "
			+ "Marrow Silk comes from the loom; thread from Bell or from me.",
		],
		"after": [
			"The stair is quieter now. If you have her spindle, bring it to a bench "
			+ "with Marrow Silk and Hearth-Silk Thread and I will show you the cloak.",
		],
		"coins": 30,
		"items": [&"item.hearth_silk_thread"],
		"amounts": [2],
	},
	THATCH_BEES: {
		"title": "The Two Hives",
		"summary": (
			"Thatch wants the Waxen Matriarch and the Thorn-Stinger driven off in "
			+ "the Flowering Groves, reached from the apiary gate beside the Hive Tower."
		),
		"offer": [
			"Two hives have gone wrong out past the tower. One is all wax and weight, "
			+ "the other all thorn and temper.",
			"Go through the apiary gate east of the Hive Tower. The flowering groves "
			+ "are beyond it. Take the smoker I gave you: one puff makes them stop fighting.",
			"Settle both — the Waxen Matriarch and the Thorn-Stinger — then come back. "
			+ "I will show you what their leavings are for.",
		],
		"waiting": [
			"The apiary gate is east of the Hive Tower. Both queens still fly, "
			+ "and neither will listen to a swarm's smoker until you use it.",
		],
		"complete": [
			"Both hives quiet? The groves will smell of flowers again by morning.",
			"Here is prepared honey for the road. The rest of it is yours to work.",
		],
		"craft": [
			"A Crownwax Heart makes a Crownwax Plate: ten armour, a little "
			+ "spore resistance, and barely any slowdown.",
			"A Hollowglass Stinger makes a Hollowglass Spear: fourteen damage "
			+ "and reach to match. Bring either to a forge bench with the other supplies.",
		],
		"after": [
			"If you still have a heart or a stinger, bring it to the forge. "
			+ "I will talk you through the plate or the spear.",
		],
		"coins": 30,
		"items": [&"item.memory_honey"],
		"amounts": [2],
	},
}


static func get_def(id: StringName) -> Dictionary:
	return DEFS.get(id, {})


static func is_defeated(id: StringName) -> bool:
	match id:
		SEAMSTRESS_SPIDERS:
			return BossRewards.get_outcome(BossRewards.SPIDER_MOTHER) != &""
		THATCH_BEES:
			return (
				QuestLog.has_flag(&"bee.bee.matriarch.defeated")
				and QuestLog.has_flag(&"bee.bee.thorn.defeated")
			)
	return false


## Pays the reward once. The caller only invokes this on the transition from
## active to completed, so a second conversation cannot pay twice.
static func give_reward(id: StringName, inventory: InventoryComponent) -> void:
	var def := get_def(id)
	if def.is_empty():
		return
	var coins := int(def.get("coins", 0))
	if coins > 0:
		Progression.add_coins(coins)
	var items: Array = def.get("items", [])
	var amounts: Array = def.get("amounts", [])
	for index in items.size():
		var data := ItemDatabase.get_item(StringName(items[index]))
		var amount := int(amounts[index]) if index < amounts.size() else 1
		if data != null and inventory != null:
			inventory.add_item(data, amount)
