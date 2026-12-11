class_name BossRewards
extends RefCounted
## The record of which boss outcomes happened, and what they unlocked.
##
## A static service like `QuestLog`, `WorldClock` and `CaveHunt`: the project
## keeps its six approved autoloads, and there is exactly one set of boss
## outcomes per running game.
##
## **Save the outcome, not the reward.** The outcome is the fact; abilities,
## recipes and flags are read from that fact through the definition. A reload
## therefore cannot pay a spindle twice, and a quest can ask "was she spared?"
## long after the fight.
##
## Since save version 2 the outcomes themselves live in `WorldState`, under the
## same ids ("record the outcome" is now one thing for quests and bosses alike).
## This class stays as the boss-shaped door onto them: it validates against
## `DEFS`, pays the matching `.tres`, and keeps every existing caller unchanged.
##
## Progress is written once: `complete()` returns false for a boss that already
## has an outcome, so a boss can never be ended twice or rewarded twice.

const SPIDER_MOTHER := &"spider_mother"
const MYCELIAD_GUARDIAN := &"myceliad_guardian"
const LANTERN_MOTH := &"lantern_moth"

## Boss id -> outcomes -> reward definition. Adding a boss is one dictionary
## entry and one `.tres` per outcome.
const DEFS: Dictionary = {
	SPIDER_MOTHER: {
		&"slain": preload("res://data/boss_rewards/spider_mother_slain.tres"),
		&"spared": preload("res://data/boss_rewards/spider_mother_spared.tres"),
		&"released": preload("res://data/boss_rewards/spider_mother_released.tres"),
	},
	MYCELIAD_GUARDIAN: {
		&"slain": preload("res://data/boss_rewards/myceliad_guardian_slain.tres"),
		&"spared": preload("res://data/boss_rewards/myceliad_guardian_spared.tres"),
		&"restored": preload("res://data/boss_rewards/myceliad_guardian_restored.tres"),
	},
	LANTERN_MOTH: {
		&"spared": preload("res://data/boss_rewards/lantern_moth_spared.tres"),
	},
}

## boss id -> outcome id now lives in `WorldState`. Kept only so the migration
## could be written without touching any caller.

static func reset() -> void:
	for boss_id: Variant in DEFS.keys():
		WorldState.clear_outcome(StringName(boss_id))


## The definition for one ending, or null when the pair is unknown.
static func get_reward(boss_id: StringName, outcome_id: StringName) -> BossRewardData:
	var outcomes: Dictionary = DEFS.get(boss_id, {})
	return outcomes.get(outcome_id) as BossRewardData


## Records an outcome and pays its reward exactly once. `interactor` is the
## player (anything with `get_inventory_component()`); passing null still
## records the outcome and the unlocks, which is what tests and tools want.
static func complete(
	boss_id: StringName, outcome_id: StringName, interactor: Node = null
) -> bool:
	if boss_id == &"" or outcome_id == &"":
		return false
	if WorldState.has_outcome(boss_id):
		return false

	var reward := get_reward(boss_id, outcome_id)
	if reward == null:
		push_warning("BossRewards: no reward for %s/%s" % [boss_id, outcome_id])
		return false

	WorldState.record_outcome(boss_id, outcome_id)
	_pay(reward, interactor)
	return true


static func has_outcome(boss_id: StringName) -> bool:
	return WorldState.has_outcome(boss_id)


static func get_outcome(boss_id: StringName) -> StringName:
	return WorldState.get_outcome(boss_id)


## True when any recorded outcome granted this ability.
static func has_ability(ability: StringName) -> bool:
	for boss_id: Variant in DEFS.keys():
		var id := StringName(boss_id)
		var reward := get_reward(id, WorldState.get_outcome(id))
		if reward != null and reward.abilities.has(ability):
			return true
	return false


## True when any recorded outcome granted this world flag.
static func has_world_flag(flag: StringName) -> bool:
	for boss_id: Variant in DEFS.keys():
		var id := StringName(boss_id)
		var reward := get_reward(id, WorldState.get_outcome(id))
		if reward != null and reward.world_flags.has(flag):
			return true
	return false


## True when the recipe's gate is satisfied, or when it has no gate. The
## crafting station asks this before it lists a row.
static func can_use_recipe(recipe: RecipeData) -> bool:
	if recipe == null:
		return false
	if recipe.required_ability.is_empty():
		return true
	return has_ability(recipe.required_ability)


# --- persistence -----------------------------------------------------------


## Boss outcomes only, derived from `WorldState`. Writing is now done by
## `WorldState`; this shape is kept so existing tests, tools and version-1
## migration can still speak in "boss -> outcome" pairs.
static func save_data() -> Dictionary:
	var out: Dictionary = {}
	for boss_id: Variant in DEFS.keys():
		var id := StringName(boss_id)
		var outcome := WorldState.get_outcome(id)
		if outcome != &"":
			out[String(id)] = String(outcome)
	return out


## Imports a stored "boss -> outcome" table into `WorldState`. Used by save
## version 1 (which had a `world.bosses` block) and by `apply_save` when it
## meets an older file. Unknown pairs are ignored rather than trusted; an
## outcome already recorded is kept, never overwritten.
static func load_data(data: Dictionary) -> void:
	for key: Variant in data:
		var boss_id := StringName(key)
		var outcome_id := StringName(data[key])
		if get_reward(boss_id, outcome_id) != null:
			WorldState.record_outcome(boss_id, outcome_id)


# --- paying ----------------------------------------------------------------


static func _pay(reward: BossRewardData, interactor: Node) -> void:
	if reward.xp > 0:
		Progression.add_xp(reward.xp)
	if reward.coins > 0:
		Progression.add_coins(reward.coins)

	if not reward.discovery_id.is_empty():
		if DiscoveryLog.unlock(reward.discovery_id):
			Events.notification_requested.emit(
				"Discovery: %s" % DiscoveryLog.get_title(reward.discovery_id)
			)

	for ability in reward.abilities:
		# Every ending grants the same unique ability. Progression owns the
		# permanent record and the active slots; this service only announces it.
		Progression.unlock_boss_ability(StringName(ability))
		Events.notification_requested.emit(
			"%s unlocked" % String(ability).capitalize().replace("_", " ")
		)

	for index in reward.items.size():
		var item_id: StringName = reward.items[index]
		var amount := reward.item_amounts[index] if index < reward.item_amounts.size() else 1
		_give(interactor, item_id, amount)

	# The summary panel reads the definition itself; the bus carries ids only.
	Events.boss_rewarded.emit(reward.boss_id, reward.outcome_id)


static func _give(interactor: Node, item_id: StringName, amount: int) -> void:
	var data := ItemDatabase.get_item(item_id)
	if data == null or amount <= 0:
		return

	var inventory := _inventory_of(interactor)
	if inventory == null:
		return

	var added := inventory.add_item(data, amount)
	if added > 0:
		Events.notification_requested.emit("%s acquired" % data.display_name)
	if added < amount:
		# The outcome and the ability are already recorded, so a full bag can
		# never block the progression; only the physical item is lost.
		Events.notification_requested.emit("Your bag was too full for %s" % data.display_name)


static func _inventory_of(interactor: Node) -> InventoryComponent:
	if interactor == null or not is_instance_valid(interactor):
		return null
	if interactor.has_method("get_inventory_component"):
		return interactor.call("get_inventory_component") as InventoryComponent
	return interactor.get_node_or_null("InventoryComponent") as InventoryComponent
