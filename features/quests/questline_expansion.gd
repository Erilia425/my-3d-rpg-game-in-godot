class_name QuestlineExpansion
extends RefCounted
## Verified questline additions built only on shipped systems.
##
## This is not a second quest manager. `QuestLog` remains the progress store,
## `QuestNpc` remains the NPC bridge, `WorldState` remains the world record,
## `StatsComponent` remains Anchor ownership, and `Ledger` remains accounting.
##
## The first addition is **Weight of a Tooth**. Source checks in the project show
## Corin Vale as Toothkeeper, `ToothPickup` granting physical tooth recovery,
## `StatsComponent` owning Anchor charges separately, `SpellCaster` spending one
## tooth and 10 memory for `anchor_guard_seconds`, `TrackingTrail` reading a
## creature's tracks, and `Ledger` recording imbalance. No verified Hunter
## placement, tooth item in inventory, separate tracking source for teeth, or
## canonical Weight-specific reward was found, so none is invented here. The
## optional 5-point Ledger relief reuses Corin's shipped lesson reward amount.

const WEIGHT_OF_TOOTH := &"quest.weight_of_a_tooth"

## User-supplied questlines implemented as original, minimal Mycelgrove Hollow
## adventures. Only scenes/mechanics already shipped are reused. No source lore,
## renderer, autoload, save-version, generated-asset, NPC-duplicate, item-duplicate,
## enemy-duplicate, or project-setting change is made. Rewards are verified shipped
## `QuestNpc` coins + XP + favor + trust/mood; no invented reward items are added.
static var QUESTLINE_DEFS: Array[Dictionary] = [
	{
		"id": &"quest.trouble_at_old_mill",
		"title": "Trouble at the Old Mill",
		# Giver decided 2026-12-11: Oren Vale gives this at the Farm and at the
		# working Cider Mill. The abandoned mill stays a separate location.
		"summary": "Oren Vale asks you to investigate noises beneath an abandoned mill.",
		"npc": "Oren Vale",
		"scene": "res://scenes/questlines/trouble_at_old_mill.tscn",
		# He already stands in the world, so the hub must not spawn a second copy.
		"giver_in_world": true,
		"speak": &"speak_with_miller",
		"return": &"return_to_miller",
		"objectives": [
			{"id": &"speak_with_miller", "title": "Speak with Miller."},
			{"id": &"investigate_abandoned_mill", "title": "Investigate the abandoned mill."},
			{"id": &"enter_hidden_cellar", "title": "Enter a hidden cellar."},
			{"id": &"follow_tunnels", "title": "Follow tunnels beneath the structure."},
			{"id": &"defeat_creatures", "title": "Defeat creatures nesting underground."},
			{"id": &"discover_old_magical_shrine", "title": "Discover an old magical shrine."},
			{"id": &"return_to_miller", "title": "Return to Miller."},
		],
	},
	{
		"id": &"quest.hunters_last_trail",
		"title": "Hunter's Last Trail",
		"summary": "Hunter's Family needs help finding a renowned hunter pursuing a legendary beast.",
		"npc": "Hunter",
		"scene": "res://scenes/questlines/hunters_last_trail.tscn",
		"speak": &"speak_with_hunters_family",
		"return": &"kill_or_capture_beast",
		"objectives": [
			{"id": &"speak_with_hunters_family", "title": "Speak with Hunter's Family."},
			{"id": &"visit_hunters_camp", "title": "Visit the hunter's camp."},
			{"id": &"follow_tracks", "title": "Follow tracks through the forest."},
			{"id": &"defeat_hostile_wildlife", "title": "Defeat hostile wildlife."},
			{"id": &"locate_cave_system", "title": "Locate a cave system."},
			{"id": &"find_hunter", "title": "Find the hunter."},
			{"id": &"kill_or_capture_beast", "title": "Kill or capture the beast."},
		],
	},
	{
		"id": &"quest.forgotten_fort",
		"title": "The Forgotten Fort",
		"summary": "Veteran wants an abandoned military fort cleared and its hidden records investigated.",
		"npc": "Veteran",
		"scene": "res://scenes/questlines/forgotten_fort.tscn",
		"speak": &"speak_with_veteran",
		"return": &"choose_fort_outcome",
		"objectives": [
			{"id": &"speak_with_veteran", "title": "Speak with Veteran."},
			{"id": &"travel_to_fort", "title": "Travel to Fort."},
			{"id": &"eliminate_guards_outside", "title": "Eliminate guards outside."},
			{"id": &"search_barracks", "title": "Search barracks."},
			{"id": &"discover_hidden_documents", "title": "Discover hidden documents."},
			{"id": &"confront_occupying_leader", "title": "Confront the occupying leader."},
			{"id": &"choose_fort_outcome", "title": "Decide what to do with the fort."},
		],
	},
	{
		"id": &"quest.shadows_on_main_street",
		"title": "Shadows on Main Street",
		"summary": "Shopkeeper asks for help after townspeople disappear after sunset.",
		"npc": "Shopkeeper",
		"scene": "res://scenes/questlines/shadows_on_main_street.tscn",
		"speak": &"speak_with_shopkeeper",
		"return": &"report_to_town_authorities",
		"objectives": [
			{"id": &"speak_with_shopkeeper", "title": "Speak with Shopkeeper."},
			{"id": &"question_witnesses", "title": "Question witnesses."},
			{"id": &"patrol_town_at_night", "title": "Patrol the town at night."},
			{"id": &"follow_suspicious_figures", "title": "Follow suspicious figures."},
			{"id": &"discover_underground_hideout", "title": "Discover an underground hideout."},
			{"id": &"rescue_captives", "title": "Rescue captives."},
			{"id": &"report_to_town_authorities", "title": "Report to town authorities."},
		],
	},
	{
		"id": &"quest.lost_spellbook",
		"title": "The Lost Spellbook",
		"summary": "Mage needs an apprentice's dangerous spellbook recovered and what it affected dealt with.",
		"npc": "Mage",
		"scene": "res://scenes/questlines/lost_spellbook.tscn",
		"speak": &"speak_with_mage",
		"return": &"return_spellbook",
		"objectives": [
			{"id": &"speak_with_mage", "title": "Speak with Mage."},
			{"id": &"investigate_apprentices_quarters", "title": "Investigate Apprentice's Quarters."},
			{"id": &"follow_magical_disturbances", "title": "Follow magical disturbances."},
			{"id": &"travel_to_ruins", "title": "Travel to Ruins."},
			{"id": &"recover_spellbook", "title": "Recover the spellbook."},
			{"id": &"defeat_magic_affected_enemies", "title": "Defeat enemies affected by its magic."},
			{"id": &"return_spellbook", "title": "Return the book."},
		],
	},
	{
		"id": &"quest.debt_collector",
		"title": "Debt Collector",
		"summary": "Merchant needs help finding three debtors and resolving a dispute.",
		"npc": "Merchant",
		"scene": "res://scenes/questlines/debt_collector.tscn",
		"speak": &"speak_with_merchant",
		"return": &"return_for_reward",
		"objectives": [
			{"id": &"speak_with_merchant", "title": "Speak with Merchant."},
			{"id": &"locate_debtor_one", "title": "Locate debtor one."},
			{"id": &"locate_debtor_two", "title": "Locate debtor two."},
			{"id": &"locate_debtor_three", "title": "Locate debtor three."},
			{"id": &"learn_why_they_fled", "title": "Learn why they fled."},
			{"id": &"choose_side", "title": "Choose whether to help Merchant or the debtors."},
			{"id": &"resolve_dispute", "title": "Resolve the dispute."},
			{"id": &"return_for_reward", "title": "Return for reward."},
		],
	},
	{
		"id": &"quest.echoes_of_battlefield",
		"title": "Echoes of the Battlefield",
		"summary": "Priest seeks fallen soldiers' belongings, haunting source, crypt, and rest on a World War II battlefield.",
		"npc": "Priest",
		"scene": "res://scenes/questlines/echoes_of_battlefield.tscn",
		"speak": &"meet_priest",
		"return": &"lay_dead_to_rest",
		"objectives": [
			{"id": &"meet_priest", "title": "Meet Priest."},
			{"id": &"investigate_battlefield", "title": "Investigate battlefield."},
			{"id": &"recover_fallen_soldiers_belongings", "title": "Recover fallen soldiers' belongings."},
			{"id": &"discover_haunting_source", "title": "Discover the source of the haunting."},
			{"id": &"enter_crypt_beneath_field", "title": "Enter a crypt beneath the field."},
			{"id": &"defeat_spirit_leader", "title": "Defeat the spirit leader."},
			{"id": &"lay_dead_to_rest", "title": "Lay the dead to rest."},
		],
	},
	{
		"id": &"quest.devils_mine",
		"title": "The Devil's Mine",
		"summary": "Miner wants an old silver mine explored and valuable ore recovered.",
		"npc": "Miner",
		"scene": "res://scenes/questlines/devils_mine.tscn",
		"speak": &"speak_with_miner",
		"return": &"return_to_miner",
		"objectives": [
			{"id": &"speak_with_miner", "title": "Speak with Miner."},
			{"id": &"explore_mine", "title": "Explore the mine."},
			{"id": &"investigate_strange_sounds", "title": "Investigate strange sounds."},
			{"id": &"discover_ancient_ruins", "title": "Discover ancient ruins underground."},
			{"id": &"defeat_creatures", "title": "Defeat creatures within."},
			{"id": &"recover_valuable_ore", "title": "Recover valuable ore."},
			{"id": &"return_to_miner", "title": "Return to Miner."},
		],
	},
	{
		"id": &"quest.noble_favor",
		"title": "A Noble Favor",
		"summary": "Noble asks for help recovering a stolen family heirloom.",
		"npc": "Noble",
		"scene": "res://scenes/questlines/noble_favor.tscn",
		"speak": &"speak_with_noble",
		"return": &"decide_return_item",
		"objectives": [
			{"id": &"speak_with_noble", "title": "Speak with Noble."},
			{"id": &"investigate_manor", "title": "Investigate the manor."},
			{"id": &"follow_clues_to_hideout", "title": "Follow clues to a hideout."},
			{"id": &"infiltrate_hideout", "title": "Infiltrate the hideout."},
			{"id": &"recover_heirloom", "title": "Recover heirloom."},
			{"id": &"learn_thieves_motives", "title": "Learn the thieves' motives."},
			{"id": &"decide_return_item", "title": "Decide whether to return the item."},
		],
	},
	{
		"id": &"quest.traveler_in_black",
		"title": "The Traveler in Black",
		"summary": "A mysterious stranger requests help retrieving an artifact.",
		"npc": "Traveler",
		"scene": "res://scenes/questlines/traveler_in_black.tscn",
		"speak": &"meet_traveler_at_inn",
		"return": &"deal_with_consequences",
		"objectives": [
			{"id": &"meet_traveler_at_inn", "title": "Meet Traveler at Inn."},
			{"id": &"journey_to_ancient_ruins", "title": "Journey to Ancient Ruins."},
			{"id": &"solve_puzzles", "title": "Solve puzzles within."},
			{"id": &"recover_artifact", "title": "Recover artifact."},
			{"id": &"learn_true_identity", "title": "Learn Traveler's true identity."},
			{"id": &"choose_recipient", "title": "Decide who receives the artifact."},
			{"id": &"deal_with_consequences", "title": "Deal with the consequences."},
		],
	},
	{
		"id": &"quest.farm_main",
		"title": "Farm Main Quest",
		"summary": "Mara Vale asks you to inspect the Farmhouse, Barn, and Cider Mill, restore farm work, and return.",
		"npc": "Mara Vale",
		# Mara already stands in the Farmhouse and holds this errand there; the
		# hub must not spawn a second copy of her.
		"giver_in_world": true,
		"scene": "res://features/world/interiors/rooms/farmhouse.tscn",
		"speak": &"speak_with_farmkeeper",
		"return": &"return_to_farmkeeper",
		"objectives": [
			{"id": &"speak_with_farmkeeper", "title": "Speak with Mara Vale."},
			{"id": &"inspect_farmhouse", "title": "Inspect the Farmhouse."},
			{"id": &"inspect_farm_barn", "title": "Inspect the Farm Barn."},
			{"id": &"inspect_cider_mill", "title": "Inspect the Cider Mill."},
			{"id": &"restore_farm_work", "title": "Restore farm work."},
			{"id": &"return_to_farmkeeper", "title": "Return to Mara Vale."},
		],
	},
]

## Rewards are tied to the quest, not to a flat table. All item ids already exist
## in `data/items/`; nothing new is created. The Mill entry matches the accepted
## Oren Vale decision in MILLER_FAMILY.md.
static var QUEST_REWARDS: Dictionary = {
	&"quest.trouble_at_old_mill": {"coins": 25, "xp": 40, "favor": 1, "item": &"item.iron_ore", "amount": 1, "trust": 1, "mood": 1},
	&"quest.hunters_last_trail": {"coins": 30, "xp": 45, "favor": 1, "item": &"item.bone_shard", "amount": 2, "trust": 1, "mood": 1},
	&"quest.forgotten_fort": {"coins": 40, "xp": 60, "favor": 2, "item": &"item.arrow", "amount": 3, "trust": 1, "mood": 1},
	&"quest.shadows_on_main_street": {"coins": 25, "xp": 35, "favor": 1, "item": &"item.health_potion", "amount": 2, "trust": 1, "mood": 1},
	&"quest.lost_spellbook": {"coins": 35, "xp": 50, "favor": 1, "item": &"item.memory_honey", "amount": 2, "trust": 1, "mood": 1},
	&"quest.debt_collector": {"coins": 30, "xp": 40, "favor": 1, "item": &"item.honey", "amount": 2, "trust": 1, "mood": 1},
	&"quest.echoes_of_battlefield": {"coins": 35, "xp": 55, "favor": 1, "item": &"item.silk_candle", "amount": 2, "trust": 1, "mood": 1},
	&"quest.devils_mine": {"coins": 40, "xp": 55, "favor": 2, "item": &"item.amethyst", "amount": 2, "trust": 1, "mood": 1},
	&"quest.noble_favor": {"coins": 35, "xp": 50, "favor": 2, "item": &"item.emerald", "amount": 1, "trust": 1, "mood": 1},
	&"quest.traveler_in_black": {"coins": 45, "xp": 65, "favor": 2, "item": &"item.memory_thread", "amount": 1, "trust": 1, "mood": 1},
}


static func reward(quest_id: StringName) -> Dictionary:
	var raw: Variant = QUEST_REWARDS.get(quest_id, {})
	if raw is Dictionary:
		return raw as Dictionary
	return {}


## **NobleRule**, source did not contain a canonical rule. This is a deliberately
## small project-local rule that supports, but does not add to, the supplied Noble
## Favor: a noble may request aid, but cannot unilaterally claim a stolen heirloom;
## the player chooses return vs. keep; consequences are recorded. No noble status,
## noble currency, noble reveal, noble artifact identity, or unrelated mystery is
## invented. Canonical lore can override it if supplied; no `NobleRule` class or
## autoload is added.
const NOBLE_RULE := (
	"A noble may request aid, but cannot unilaterally claim a stolen heirloom. "
	+ "Recovered property can be returned or kept; consequences are recorded."
)

static var WEIGHT_OF_TOOTH_DEF: Dictionary = {
	"id": WEIGHT_OF_TOOTH,
	"offer_lines": PackedStringArray([
		"Some names come back with less than the owner left. A tooth is not a coin, but its weight is known.",
		"Follow what disturbed the ground, recover a tooth, and see whether an Anchor holds anything steady.",
		"Return when the Ledger has noticed. I can file what is found; I cannot invent what is missing.",
	]),
	"waiting_lines": PackedStringArray([
		"Four checks: a recovered tooth, a followed trail, an Anchor spent, and a Ledger consequence.",
		"A tooth in your pocket is not yet an Anchor. An Anchor spent is not the same as a Ledger spill.",
	]),
	"turn_in_lines": PackedStringArray([
		"Good. The tooth is physical; the Anchor is temporary; the Ledger has made its mark.",
		"I can file the tooth's name without pretending to know which name it is.",
	]),
	"reward_relief": 5.0, # Same verified Ledger relief amount used by Corin's shipped lesson.
	"trust_on_complete": 1,
	"mood_on_complete": 1,
}


## `Trouble at the Old Mill` is given by Oren Vale wherever he stands, rather than
## by a generic copy of him at the hub. The wording is the hub's own generic text,
## so no new dialogue is invented; only the giver changes.
static var MILL_QUEST_DEF: Dictionary = {
	"id": &"quest.trouble_at_old_mill",
	"offer_lines": PackedStringArray([
		"Trouble at the Old Mill",
		"Oren Vale asks you to investigate noises beneath an abandoned mill.",
		"I have listed what I need. Nothing unverified has been added.",
	]),
	"waiting_lines": PackedStringArray([
		"Keep going; check the scene notes in order.",
		"Return when every required step is done.",
	]),
	"turn_in_lines": PackedStringArray([
		"Done. Thank you.",
		"Your choices and findings are recorded.",
	]),
	"reward_coins": 25,
	"reward_xp": 40,
	"reward_favor": 1,
	"trust_on_complete": 1,
	"mood_on_complete": 1,
}


## Appends verified extra quests to an existing NPC; never adds a villager.
static func attach_to_npc(npc: QuestNpc) -> void:
	if npc == null:
		return
	match npc.npc_name:
		"Corin Vale":
			_add_extra_quest(npc, WEIGHT_OF_TOOTH_DEF)
		# Every Oren Vale placement — farmhouse, Cider Mill, and the west road —
		# receives the mill errand automatically. `_add_extra_quest` refuses a
		# duplicate id, so a future scene export cannot double it.
		"Oren Vale":
			_add_extra_quest(npc, MILL_QUEST_DEF)


static func _add_extra_quest(npc: QuestNpc, definition: Dictionary) -> void:
	var id := StringName(definition.get("id", &""))
	if id == &"":
		return
	for existing in npc.extra_quests:
		if StringName(existing.get("id", &"")) == id:
			return
	npc.extra_quests.append(definition.duplicate(true))


## Non-delivery conditions. `QuestNpc` separately checks `deliver_item`.
static func conditions_met(quest_id: StringName) -> bool:
	match quest_id:
		WEIGHT_OF_TOOTH:
			return weight_of_tooth_conditions_met()
	var definition := find_questline(quest_id)
	if not definition.is_empty():
		return all_objectives(quest_id)
	return true


static func find_questline(quest_id: StringName) -> Dictionary:
	for definition in QUESTLINE_DEFS:
		if StringName(definition.get("id", &"")) == quest_id:
			return definition
	return {}


static func objective_flag(quest_id: StringName, objective_id: StringName) -> StringName:
	return StringName("objective.%s.%s" % [quest_id, objective_id])


static func objective_done(quest_id: StringName, objective_id: StringName) -> bool:
	return QuestLog.has_flag(objective_flag(quest_id, objective_id))


static func objective_list(quest_id: StringName) -> Array[Dictionary]:
	var definition := find_questline(quest_id)
	if definition.is_empty():
		return []
	var raw: Array = definition.get("objectives", [])
	var out: Array[Dictionary] = []
	for objective in raw:
		if objective is Dictionary:
			out.append(objective as Dictionary)
	return out


static func mark_objective(quest_id: StringName, objective_id: StringName) -> bool:
	if not QuestLog.is_active(quest_id) or objective_id == &"":
		return false
	var objectives := objective_list(quest_id)
	if objectives.is_empty():
		return false
	var index := -1
	for i in objectives.size():
		if StringName(objectives[i].get("id", &"")) == objective_id:
			index = i
			break
	if index < 0:
		return false
	for earlier in index:
		var earlier_id := StringName(objectives[earlier].get("id", &""))
		if not objective_done(quest_id, earlier_id):
			return false
	QuestLog.set_flag(objective_flag(quest_id, objective_id))
	Events.town_state_changed.emit()
	return true


static func mark_speak(quest_id: StringName) -> bool:
	var definition := find_questline(quest_id)
	if definition.is_empty():
		return false
	return mark_objective(quest_id, StringName(definition.get("speak", &"")))


static func mark_return(quest_id: StringName) -> bool:
	var definition := find_questline(quest_id)
	if definition.is_empty():
		return false
	var return_id := StringName(definition.get("return", &""))
	if return_id == &"":
		return false
	QuestLog.set_flag(objective_flag(quest_id, return_id))
	Events.town_state_changed.emit()
	return true


static func all_objectives(quest_id: StringName) -> bool:
	var objectives := objective_list(quest_id)
	if objectives.is_empty():
		return false
	for objective in objectives:
		if not objective_done(quest_id, StringName(objective.get("id", &""))):
			return false
	return true


static func noble_rule() -> String:
	return NOBLE_RULE


static func weight_of_tooth_conditions_met() -> bool:
	return (
		has_recovered_tooth()
		and QuestLog.has_flag(&"tracking.carried_load")
		and QuestLog.has_flag(&"weight_of_a_tooth.anchor_cast")
		and QuestLog.has_flag(&"weight_of_a_tooth.ledger_noticed")
	)


static func has_recovered_tooth() -> bool:
	if WorldState.get_counter(&"counter.teeth_collected") >= 1:
		return true
	var facts: Variant = WorldState.save_data().get("facts", {})
	if not (facts is Dictionary):
		return false
	for key: Variant in (facts as Dictionary).keys():
		if String(key).begins_with("fact.tooth.") and bool((facts as Dictionary)[key]):
			return true
	return false


## Compact readout for tests and waiting dialogue. Every entry is independent.
static func weight_of_tooth_missing() -> Array[String]:
	var missing: Array[String] = []
	if not has_recovered_tooth():
		missing.append("recovered tooth")
	if not QuestLog.has_flag(&"tracking.carried_load"):
		missing.append("followed trail")
	if not QuestLog.has_flag(&"weight_of_a_tooth.anchor_cast"):
		missing.append("Anchor spent")
	if not QuestLog.has_flag(&"weight_of_a_tooth.ledger_noticed"):
		missing.append("Ledger consequence")
	return missing
