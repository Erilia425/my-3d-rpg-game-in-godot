class_name Progression
extends RefCounted
## Tracks long-term character progress: experience, levels, skill points, coins,
## purchased skills and shop upgrades, ledger lore pages, and villager favor.
##
## A static service like `QuestLog` and `DiscoveryLog`: the project keeps its six
## approved autoloads, and there is exactly one progression record per running
## game. `Game` saves it inside the `world` block of the save file and clears it
## for a new game.
##
## Definitions live in `SKILL_DEFS` / `SHOP_DEFS` / `LORE_DEFS`; only progress
## lives in the static vars below. Nothing here reaches into the scene tree, so
## the service stays easy to test and to save.

# --- ids -------------------------------------------------------------------

const SKILL_DOUBLE_JUMP := &"skill.double_jump"
const SKILL_HEAL_STEAL := &"skill.heal_steal"
const SKILL_IRON_SKIN := &"skill.iron_skin"
const SKILL_LONG_STRIDE := &"skill.long_stride"
const SKILL_KEEN_EDGE := &"skill.keen_edge"
const SKILL_DEEP_LUNGS := &"skill.deep_lungs"

# --- movement ---------------------------------------------------------------
const SKILL_SLOW_FALL := &"skill.slow_fall"
const SKILL_QUICK_STEP := &"skill.quick_step"
const SKILL_QUIET_LANDING := &"skill.quiet_landing"
const SKILL_ROOT_GRIP := &"skill.root_grip"
# --- survival ---------------------------------------------------------------
const SKILL_MAX_HEALTH_I := &"skill.max_health_i"
const SKILL_MAX_HEALTH_II := &"skill.max_health_ii"
const SKILL_TOUGHENED_HIDE := &"skill.toughened_hide"
const SKILL_SPORE_RESISTANCE := &"skill.spore_resistance"
const SKILL_STRONGER_HEALING := &"skill.stronger_healing"
const SKILL_FASTER_RECOVERY := &"skill.faster_recovery"
const SKILL_LAST_CHANCE := &"skill.last_chance"
# --- combat -----------------------------------------------------------------
const SKILL_MELEE_DAMAGE_I := &"skill.melee_damage_i"
const SKILL_MELEE_DAMAGE_II := &"skill.melee_damage_ii"
const SKILL_HEAVY_STRIKES := &"skill.heavy_strikes"
const SKILL_FASTER_ATTACKS := &"skill.faster_attacks"
const SKILL_PIERCING_STRIKE := &"skill.piercing_strike"
const SKILL_STAGGERING_BLOW := &"skill.staggering_blow"
const SKILL_WEAKPOINT_DAMAGE := &"skill.weakpoint_damage"
const SKILL_FINISHING_BLOW := &"skill.finishing_blow"
# --- stealth and awareness --------------------------------------------------
const SKILL_QUIET_STEPS := &"skill.quiet_steps"
const SKILL_QUIET_PRESENCE := &"skill.quiet_presence"
const SKILL_HIDDEN_SCENT := &"skill.hidden_scent"
const SKILL_REDUCED_FOOTSTEPS := &"skill.reduced_footsteps"
const SKILL_FASTER_ESCAPE := &"skill.faster_escape"
const SKILL_ENEMY_AWARENESS := &"skill.enemy_awareness"
const SKILL_WEAKNESS_OBSERVATION := &"skill.weakness_observation"
# --- Hollow knowledge -------------------------------------------------------
const SKILL_THREAD_SENSE := &"skill.thread_sense"
const SKILL_MEMORY_AWARENESS := &"skill.memory_awareness"
const SKILL_FORAGERS_KNOWLEDGE := &"skill.foragers_knowledge"
const SKILL_CAREFUL_HANDS := &"skill.careful_hands"

## Branch ids, used to group rows in the Skills tab.
const BRANCH_MOVEMENT := &"movement"
const BRANCH_SURVIVAL := &"survival"
const BRANCH_COMBAT := &"combat"
const BRANCH_STEALTH := &"stealth"
const BRANCH_KNOWLEDGE := &"knowledge"

const BRANCHES = [
	BRANCH_MOVEMENT, BRANCH_SURVIVAL, BRANCH_COMBAT, BRANCH_STEALTH, BRANCH_KNOWLEDGE
]

## Unique boss abilities. These are never bought with skill points: a boss
## ending grants them permanently, and using them slowly builds mastery.
const ABILITY_THREAD_SIGHT := &"thread_sight"
const ABILITY_ROOT_LISTENING := &"root_listening"
const ABILITY_ECHO_SENSE := &"echo_sense"
const ABILITY_HOLLOWGLOW := &"hollowglow"
const ABILITY_SPORE_WARD := &"spore_ward"
const ABILITY_MEMORY_RECALL := &"memory_recall"

## Only this many unique boss abilities can be active at once. Ordinary skills
## are passive and always on, so Rowan never has to rearrange them.
const MAX_ABILITY_SLOTS := 2

const UPGRADE_BACKPACK := &"upgrade.backpack"
const UPGRADE_CHARM := &"upgrade.charm"
const UPGRADE_WHETSTONE := &"upgrade.whetstone"
const UPGRADE_BOOTS := &"upgrade.boots"

# --- definitions -----------------------------------------------------------

## Practice ids. A skill's `practice` field names one of these; the matching
## gameplay event calls `record_practice()` so Rowan has to *use* an ability
## before he can buy it. This is the "points-and-use" half of the system.
const PRACTICE_JUMP := &"jump"
const PRACTICE_FALL := &"fall"
const PRACTICE_DODGE := &"dodge"
const PRACTICE_TRAVEL := &"travel"
const PRACTICE_STAMINA := &"stamina"
const PRACTICE_SURVIVE := &"survive"
const PRACTICE_MELEE := &"melee"
const PRACTICE_HEAVY := &"heavy"
const PRACTICE_COMBO := &"combo"
const PRACTICE_ARMORED := &"armored"
const PRACTICE_STAGGER := &"stagger"
const PRACTICE_WEAKPOINT := &"weakpoint"
const PRACTICE_FINISHER := &"finisher"
const PRACTICE_POTION := &"potion"
const PRACTICE_STEALTH := &"stealth"
const PRACTICE_UNDETECTED := &"undetected"
const PRACTICE_SCENT := &"scent"
const PRACTICE_ESCAPE := &"escape"
const PRACTICE_DETECTION := &"detection"
const PRACTICE_OBSERVE := &"observe"
const PRACTICE_SILK := &"silk"
const PRACTICE_MEMORY := &"memory"
const PRACTICE_GATHER := &"gather"
const PRACTICE_GATHER_VARIETY := &"gather_variety"
const PRACTICE_SPORE := &"spore"
const PRACTICE_WADE := &"wade"

## Every skill costs skill points and has a level cap. `cost` is per level, so a
## level-3 upgrade costs `cost * level` points for its next rank. `practice`
## names the counter that must be filled before the rank can be bought, and
## `practice_required` is the count for rank one (it scales with rank).
const SKILL_DEFS: Dictionary = {
	# --- movement ------------------------------------------------------------
	SKILL_DOUBLE_JUMP: {
		"title": "Double Jump",
		"description": "Jump again in mid-air. Tap jump while falling.",
		"branch": BRANCH_MOVEMENT, "max_level": 1, "cost": 1,
		"practice": PRACTICE_JUMP, "practice_required": 5,
	},
	SKILL_SLOW_FALL: {
		"title": "Slow Fall",
		"description": "Fall more slowly, so a long drop can be controlled.",
		"branch": BRANCH_MOVEMENT, "max_level": 1, "cost": 1,
		"practice": PRACTICE_FALL, "practice_required": 3,
	},
	SKILL_QUICK_STEP: {
		"title": "Quick Step",
		"description": "A short stamina-paid dash on Q (or pad B) that carries Rowan clear of a blow.",
		"branch": BRANCH_MOVEMENT, "max_level": 1, "cost": 2,
		"practice": PRACTICE_DODGE, "practice_required": 5,
	},
	SKILL_QUIET_LANDING: {
		"title": "Quiet Landing",
		"description": "Landing makes less noise, so nearby creatures keep looking away.",
		"branch": BRANCH_MOVEMENT, "max_level": 1, "cost": 1,
		"practice": PRACTICE_FALL, "practice_required": 6,
	},
	SKILL_LONG_STRIDE: {
		"title": "Increased Walk Speed",
		"description": "+8% walk and sprint speed per rank.",
		"branch": BRANCH_MOVEMENT, "max_level": 3, "cost": 1,
		"practice": PRACTICE_TRAVEL, "practice_required": 25,
	},
	SKILL_DEEP_LUNGS: {
		"title": "Improved Stamina",
		"description": "+12 maximum stamina per rank.",
		"branch": BRANCH_MOVEMENT, "max_level": 3, "cost": 1,
		"practice": PRACTICE_STAMINA, "practice_required": 6,
	},
	SKILL_ROOT_GRIP: {
		"title": "Root Grip",
		"description": "Keep your footing on roots, wading and slick ground.",
		"branch": BRANCH_MOVEMENT, "max_level": 1, "cost": 1,
		"practice": PRACTICE_WADE, "practice_required": 3,
	},
	# --- survival ------------------------------------------------------------
	SKILL_MAX_HEALTH_I: {
		"title": "Max Health I",
		"description": "+15 maximum health.",
		"branch": BRANCH_SURVIVAL, "max_level": 1, "cost": 1,
		"practice": PRACTICE_SURVIVE, "practice_required": 4,
	},
	SKILL_MAX_HEALTH_II: {
		"title": "Max Health II",
		"description": "A further +15 maximum health.",
		"branch": BRANCH_SURVIVAL, "max_level": 1, "cost": 2,
		"practice": PRACTICE_SURVIVE, "practice_required": 10,
		"requires": SKILL_MAX_HEALTH_I,
	},
	SKILL_IRON_SKIN: {
		"title": "Mossy Hide",
		"description": "+15 maximum health per rank.",
		"branch": BRANCH_SURVIVAL, "max_level": 4, "cost": 1,
		"practice": PRACTICE_SURVIVE, "practice_required": 3,
	},
	SKILL_TOUGHENED_HIDE: {
		"title": "Toughened Hide",
		"description": "Reduce physical damage by 8% per rank.",
		"branch": BRANCH_SURVIVAL, "max_level": 2, "cost": 2,
		"practice": PRACTICE_SURVIVE, "practice_required": 6,
	},
	SKILL_SPORE_RESISTANCE: {
		"title": "Spore Resistance",
		"description": "Resist harmful spores by 15% per rank.",
		"branch": BRANCH_SURVIVAL, "max_level": 2, "cost": 1,
		"practice": PRACTICE_SPORE, "practice_required": 3,
	},
	SKILL_STRONGER_HEALING: {
		"title": "Stronger Healing",
		"description": "Healing potions restore 25% more per rank.",
		"branch": BRANCH_SURVIVAL, "max_level": 2, "cost": 1,
		"practice": PRACTICE_POTION, "practice_required": 4,
	},
	SKILL_FASTER_RECOVERY: {
		"title": "Faster Recovery",
		"description": "Stamina regenerates 20% faster per rank.",
		"branch": BRANCH_SURVIVAL, "max_level": 2, "cost": 1,
		"practice": PRACTICE_STAMINA, "practice_required": 12,
	},
	SKILL_LAST_CHANCE: {
		"title": "Last Chance",
		"description": "Survive one otherwise fatal hit, once per encounter.",
		"branch": BRANCH_SURVIVAL, "max_level": 1, "cost": 3,
		"practice": PRACTICE_SURVIVE, "practice_required": 15,
	},
	SKILL_HEAL_STEAL: {
		"title": "Hearth Draught",
		"description": "Landing a hit restores a little health.",
		"branch": BRANCH_SURVIVAL, "max_level": 1, "cost": 1,
		"practice": PRACTICE_MELEE, "practice_required": 5,
	},
	# --- combat --------------------------------------------------------------
	SKILL_KEEN_EDGE: {
		"title": "Keen Edge",
		"description": "+2 melee damage per rank.",
		"branch": BRANCH_COMBAT, "max_level": 4, "cost": 1,
		"practice": PRACTICE_MELEE, "practice_required": 4,
	},
	SKILL_MELEE_DAMAGE_I: {
		"title": "Melee Damage I",
		"description": "+2 melee damage per rank.",
		"branch": BRANCH_COMBAT, "max_level": 2, "cost": 1,
		"practice": PRACTICE_MELEE, "practice_required": 8,
	},
	SKILL_MELEE_DAMAGE_II: {
		"title": "Melee Damage II",
		"description": "A further +3 melee damage per rank.",
		"branch": BRANCH_COMBAT, "max_level": 2, "cost": 2,
		"practice": PRACTICE_MELEE, "practice_required": 14,
		"requires": SKILL_MELEE_DAMAGE_I,
	},
	SKILL_HEAVY_STRIKES: {
		"title": "Heavy Strikes",
		"description": "Hold G (or pad right bumper) to charge a strike; every fourth swing is heavy too.",
		"branch": BRANCH_COMBAT, "max_level": 2, "cost": 2,
		"practice": PRACTICE_HEAVY, "practice_required": 5,
	},
	SKILL_FASTER_ATTACKS: {
		"title": "Faster Attacks",
		"description": "Recover from a swing 12% faster per rank.",
		"branch": BRANCH_COMBAT, "max_level": 2, "cost": 1,
		"practice": PRACTICE_COMBO, "practice_required": 8,
	},
	SKILL_PIERCING_STRIKE: {
		"title": "Piercing Strike",
		"description": "+4 damage against armoured enemies.",
		"branch": BRANCH_COMBAT, "max_level": 1, "cost": 2,
		"practice": PRACTICE_ARMORED, "practice_required": 3,
	},
	SKILL_STAGGERING_BLOW: {
		"title": "Staggering Blow",
		"description": "Melee hits build more stagger on enemies.",
		"branch": BRANCH_COMBAT, "max_level": 1, "cost": 1,
		"practice": PRACTICE_STAGGER, "practice_required": 5,
	},
	SKILL_WEAKPOINT_DAMAGE: {
		"title": "Weakpoint Damage",
		"description": "+50% damage to an exposed weak point.",
		"branch": BRANCH_COMBAT, "max_level": 1, "cost": 2,
		"practice": PRACTICE_WEAKPOINT, "practice_required": 3,
	},
	SKILL_FINISHING_BLOW: {
		"title": "Finishing Blow",
		"description": "+6 damage to enemies below a quarter health.",
		"branch": BRANCH_COMBAT, "max_level": 1, "cost": 1,
		"practice": PRACTICE_FINISHER, "practice_required": 4,
	},
	# --- stealth and awareness ----------------------------------------------
	SKILL_QUIET_STEPS: {
		"title": "Quiet Steps",
		"description": "Walking makes less noise per rank.",
		"branch": BRANCH_STEALTH, "max_level": 2, "cost": 1,
		"practice": PRACTICE_STEALTH, "practice_required": 20,
	},
	SKILL_QUIET_PRESENCE: {
		"title": "Quiet Presence",
		"description": "Enemies take longer to notice Rowan per rank.",
		"branch": BRANCH_STEALTH, "max_level": 2, "cost": 2,
		"practice": PRACTICE_UNDETECTED, "practice_required": 20,
	},
	SKILL_HIDDEN_SCENT: {
		"title": "Hidden Scent",
		"description": "Scent-trackers lose Rowan's trail more quickly.",
		"branch": BRANCH_STEALTH, "max_level": 1, "cost": 1,
		"practice": PRACTICE_SCENT, "practice_required": 3,
	},
	SKILL_REDUCED_FOOTSTEPS: {
		"title": "Reduced Footsteps",
		"description": "Running is quieter, not just walking.",
		"branch": BRANCH_STEALTH, "max_level": 1, "cost": 1,
		"practice": PRACTICE_STEALTH, "practice_required": 45,
		"requires": SKILL_QUIET_STEPS,
	},
	SKILL_FASTER_ESCAPE: {
		"title": "Faster Escape",
		"description": "Slip free of webs and restraints more quickly.",
		"branch": BRANCH_STEALTH, "max_level": 1, "cost": 1,
		"practice": PRACTICE_ESCAPE, "practice_required": 3,
	},
	SKILL_ENEMY_AWARENESS: {
		"title": "Enemy Awareness",
		"description": "Clearer feedback the moment a creature notices Rowan.",
		"branch": BRANCH_STEALTH, "max_level": 1, "cost": 1,
		"practice": PRACTICE_DETECTION, "practice_required": 5,
	},
	SKILL_WEAKNESS_OBSERVATION: {
		"title": "Weakness Observation",
		"description": "Studying a creature reveals clues about its weakness.",
		"branch": BRANCH_STEALTH, "max_level": 1, "cost": 1,
		"practice": PRACTICE_OBSERVE, "practice_required": 5,
	},
	# --- Hollow knowledge ---------------------------------------------------
	SKILL_THREAD_SENSE: {
		"title": "Thread Sense",
		"description": "Feel nearby silk and silk-bound things. Thread Sight reaches further.",
		"branch": BRANCH_KNOWLEDGE, "max_level": 1, "cost": 1,
		"practice": PRACTICE_SILK, "practice_required": 3,
	},
	SKILL_MEMORY_AWARENESS: {
		"title": "Memory Awareness",
		"description": "Sense nearby objects that hold unusual memories.",
		"branch": BRANCH_KNOWLEDGE, "max_level": 1, "cost": 1,
		"practice": PRACTICE_MEMORY, "practice_required": 3,
	},
	SKILL_FORAGERS_KNOWLEDGE: {
		"title": "Forager's Knowledge",
		"description": "Gather one extra item from plants and mushrooms per rank.",
		"branch": BRANCH_KNOWLEDGE, "max_level": 2, "cost": 1,
		"practice": PRACTICE_GATHER, "practice_required": 8,
	},
	SKILL_CAREFUL_HANDS: {
		"title": "Careful Hands",
		"description": "Better chance of a rare find while gathering per rank.",
		"branch": BRANCH_KNOWLEDGE, "max_level": 2, "cost": 1,
		"practice": PRACTICE_GATHER_VARIETY, "practice_required": 4,
	},
}

## Shop upgrades cost coins. Price grows with the rank already owned.
const SHOP_DEFS: Dictionary = {
	UPGRADE_BACKPACK: {
		"title": "Deep Pockets",
		"description": "+6 backpack slots per rank.",
		"max_level": 3,
		"base_cost": 12,
		"step": 10,
	},
	UPGRADE_CHARM: {
		"title": "Hearth Charm",
		"description": "+10 maximum health per rank.",
		"max_level": 3,
		"base_cost": 18,
		"step": 12,
	},
	UPGRADE_WHETSTONE: {
		"title": "Whetstone",
		"description": "+1 melee damage per rank.",
		"max_level": 3,
		"base_cost": 15,
		"step": 10,
	},
	UPGRADE_BOOTS: {
		"title": "Pathfinder Boots",
		"description": "+5% walk and sprint speed per rank.",
		"max_level": 3,
		"base_cost": 14,
		"step": 10,
	},
}

## Unique boss abilities. A boss ending grants one permanently; it never costs
## skill points. Using it builds mastery, which widens its effect. Only the first
## two exist in the world today; the rest are defined so a future boss is data.
const BOSS_ABILITIES: Dictionary = {
	ABILITY_THREAD_SIGHT: {
		"title": "Thread Sight",
		"description": "Reveals hidden silk paths, web traps and silk-bound objects.",
		"source": BossRewards.SPIDER_MOTHER,
		"mastery_required": 20,
		"mastery_line": "Fainter threads show themselves the longer Rowan watches.",
	},
	ABILITY_ROOT_LISTENING: {
		"title": "Root Listening",
		"description": "Hears movement through fungal and root networks.",
		"source": BossRewards.MYCELIAD_GUARDIAN,
		"mastery_required": 20,
		"mastery_line": "Disturbances further off become audible.",
	},
	ABILITY_ECHO_SENSE: {
		"title": "Echo Sense",
		"description": "Briefly reveals nearby creatures through sound.",
		"source": &"", "mastery_required": 16, "mastery_line": "The echo lasts longer.",
	},
	ABILITY_HOLLOWGLOW: {
		"title": "Hollowglow",
		"description": "Reveals what unnatural darkness conceals.",
		"source": &"", "mastery_required": 16, "mastery_line": "The glow reaches further.",
	},
	ABILITY_SPORE_WARD: {
		"title": "Spore Ward",
		"description": "Raises a short-lived protective spore cloud.",
		"source": &"", "mastery_required": 16, "mastery_line": "The cloud lasts longer.",
	},
	ABILITY_MEMORY_RECALL: {
		"title": "Memory Recall",
		"description": "Reveals fragments of an object's past.",
		"source": &"", "mastery_required": 16, "mastery_line": "Older fragments surface.",
	},
}

## Lore pages hidden around the Hollow. Collect one and the Ledger remembers it.
const LORE_DEFS: Dictionary = {
	&"page.hollow_root": {
		"title": "Page I — The Hollow Root",
		"body": "The first settlers did not clear the woods. They asked the old roots for a place to stand, and the roots agreed. Every house in Mycelgrove is built between them, never through.",
	},
	&"page.thimble": {
		"title": "Page II — Thimble's Debt",
		"body": "Entry 47. Name: Thimble. Payment: Hearth-Silk. Debt: UNPAID. The name is crossed out. Underneath, in a different hand: they were never supposed to be counted.",
	},
	&"page.bell_oven": {
		"title": "Page III — The First Loaf",
		"body": "Auntie Bell's oven was the first thing lit in the Hollow. The Sporebread that came out of it fed the builders for a week, and the recipe has not changed since.",
	},
	&"page.seamstress_thread": {
		"title": "Page IV — Silk and String",
		"body": "Ghost Spider silk is gathered, never cut. A thread given freely will hold a roof; a thread taken will unravel by morning. The Seamstress knows the difference by touch.",
	},
	&"page.thatch_hive": {
		"title": "Page V — The Hive Tower",
		"body": "Thatch keeps bees the way Rowan keeps names: carefully, and for longer than anyone expects. The honey from the tower is said to taste of whatever the Hollow is worrying about.",
	},
	&"page.forest_edge": {
		"title": "Page VI — At the Forest Edge",
		"body": "The spiders came out of the dark between the trees when the fog first rose. They are not cruel. They are simply very far from home.",
	},
	&"page.last_entry": {
		"title": "Page VII — The Last Entry",
		"body": "If you are reading this, the Ledger has chosen you. Write plainly. Count honestly. And when the fog comes, keep a light close.",
	},
}

## Items sold for coins at the market, beside the randomized upgrades.
const STOCK: Dictionary = {
	&"item.sporebread": 8,
	&"item.health_potion": 15,
	# Stall goods: Bell's baking, Thatch's honey, and the Seamstress's thread.
	&"item.honey": 6,
	&"item.hearth_silk_thread": 18,
}

# --- progress state --------------------------------------------------------

static var _xp := 0
static var _level := 1
static var _skill_points := 0
static var _coins := 0
static var _skills: Dictionary = {}
static var _upgrades: Dictionary = {}
static var _offers: Array[StringName] = []
static var _ledger_pages: Dictionary = {}
static var _ledger_found := false
static var _favor: Dictionary = {}
## "Points-and-use": these counters fill as Rowan actually does the thing.
static var _practice: Dictionary = {}
## Unique boss abilities, their use-based mastery, and the slotted subset.
static var _abilities: Dictionary = {}
static var _ability_mastery: Dictionary = {}
static var _active_abilities: Array[StringName] = []
## Anti-farming: same-creature kills within one in-game day pay less.
static var _kill_counts: Dictionary = {}
static var _kill_day := -1


static func reset() -> void:
	_xp = 0
	_level = 1
	_skill_points = 0
	_coins = 0
	_skills.clear()
	_upgrades.clear()
	_offers.clear()
	_ledger_pages.clear()
	_ledger_found = false
	_favor.clear()
	_practice.clear()
	_abilities.clear()
	_ability_mastery.clear()
	_active_abilities.clear()
	_kill_counts.clear()
	_kill_day = -1


# --- experience and levels -------------------------------------------------


static func get_level() -> int:
	return _level


static func get_xp() -> int:
	return _xp


## XP still needed for the next level.
static func xp_for_next_level() -> int:
	return 25 + (_level - 1) * 20


static func get_skill_points() -> int:
	return _skill_points


## Awards XP and levels up as many times as the total allows. Returns how many
## levels were gained so the caller can announce it.
static func add_xp(amount: int) -> int:
	if amount <= 0:
		return 0

	_xp += amount
	var gained := 0
	while _xp >= xp_for_next_level():
		_xp -= xp_for_next_level()
		_level += 1
		_skill_points += 1
		gained += 1

	if gained > 0:
		Events.notification_requested.emit(
			"Level %d reached — %d skill point%s" % [
				_level, _skill_points, "" if _skill_points == 1 else "s"
			]
		)
	return gained


# --- anti-farming -----------------------------------------------------------


## XP for a kill, with diminishing returns for the same creature on the same
## day. The first kill pays full rate; each repeat pays 20% less down to a 10%
## floor. The tally forgets itself when the in-game day changes, so variety and
## time both restore the reward. Boss rewards and quests use `add_xp()` and are
## never scaled.
static func award_kill_xp(base_xp: int, enemy_id: StringName) -> int:
	if base_xp <= 0:
		return 0
	var day := WorldClock.day
	if _kill_day != day:
		_kill_day = day
		_kill_counts.clear()
	var key := String(enemy_id)
	var prior := int(_kill_counts.get(key, 0))
	var amount := maxi(1, int(round(float(base_xp) * get_kill_multiplier(enemy_id))))
	_kill_counts[key] = prior + 1
	add_xp(amount)
	return amount


## The fraction of base XP the next kill of this creature would pay.
static func get_kill_multiplier(enemy_id: StringName) -> float:
	if WorldClock.day != _kill_day:
		return 1.0
	return maxf(0.1, 1.0 - 0.2 * float(int(_kill_counts.get(String(enemy_id), 0))))


static func get_kill_count(enemy_id: StringName) -> int:
	if WorldClock.day != _kill_day:
		return 0
	return int(_kill_counts.get(String(enemy_id), 0))


## Debug and event rewards may grant points directly. Normal play earns them
## only through `add_xp()`.
static func add_skill_points(amount: int) -> void:
	if amount > 0:
		_skill_points += amount


# --- coins -----------------------------------------------------------------


static func get_coins() -> int:
	return _coins


static func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	_coins += amount


static func spend_coins(amount: int) -> bool:
	if amount < 0 or _coins < amount:
		return false
	_coins -= amount
	return true


# --- skill tree ------------------------------------------------------------


static func get_skill_level(id: StringName) -> int:
	return int(_skills.get(id, 0))


static func has_skill(id: StringName) -> bool:
	return get_skill_level(id) > 0


static func get_skill_def(id: StringName) -> Dictionary:
	return SKILL_DEFS.get(id, {})


# --- practice ("points-and-use") -------------------------------------------


static func get_practice_count(id: StringName) -> int:
	return int(_practice.get(id, 0))


## Called by gameplay when Rowan actually performs the action a skill teaches.
static func record_practice(id: StringName, amount: int = 1) -> void:
	if id == &"" or amount <= 0:
		return
	_practice[id] = get_practice_count(id) + amount


## Practice grows with rank: the second rank asks for twice the evidence.
static func get_practice_required(id: StringName) -> int:
	var def := get_skill_def(id)
	if def.is_empty():
		return 0
	return maxi(1, int(def.get("practice_required", 1)) * (get_skill_level(id) + 1))


static func is_practice_met(id: StringName) -> bool:
	var def := get_skill_def(id)
	if def.is_empty():
		return false
	var practice := StringName(def.get("practice", &""))
	if practice == &"":
		return true
	return get_practice_count(practice) >= get_practice_required(id)


static func get_skill_branch(id: StringName) -> StringName:
	return StringName(get_skill_def(id).get("branch", &""))


enum SkillStatus { LOCKED, PRACTICE, AVAILABLE, MAXED }


## One call the Skills tab uses to decide a row's label and disabled state.
static func get_skill_status(id: StringName) -> SkillStatus:
	var def := get_skill_def(id)
	if def.is_empty():
		return SkillStatus.LOCKED
	if get_skill_level(id) >= int(def.get("max_level", 1)):
		return SkillStatus.MAXED
	var requires := StringName(def.get("requires", &""))
	if requires != &"" and not has_skill(requires):
		return SkillStatus.LOCKED
	if not is_practice_met(id):
		return SkillStatus.PRACTICE
	if _skill_points < get_skill_cost(id):
		return SkillStatus.LOCKED
	return SkillStatus.AVAILABLE


static func get_skill_status_text(id: StringName) -> String:
	var def := get_skill_def(id)
	match get_skill_status(id):
		SkillStatus.MAXED:
			return "Known"
		SkillStatus.PRACTICE:
			var practice := StringName(def.get("practice", &""))
			return "Practice %d/%d" % [
				get_practice_count(practice), get_practice_required(id)
			]
		SkillStatus.LOCKED:
			var requires := StringName(def.get("requires", &""))
			if requires != &"" and not has_skill(requires):
				return "Requires %s" % String(get_skill_def(requires).get("title", requires))
			return "%d point%s" % [
				get_skill_cost(id), "" if get_skill_cost(id) == 1 else "s"
			]
		SkillStatus.AVAILABLE:
			return "Learn"
	return ""


static func get_skill_cost(id: StringName) -> int:
	var def := get_skill_def(id)
	if def.is_empty():
		return 0
	return int(def.get("cost", 1)) * (get_skill_level(id) + 1)


static func can_unlock_skill(id: StringName) -> bool:
	return get_skill_status(id) == SkillStatus.AVAILABLE


## Spends skill points on the next rank. Returns true when a rank was bought.
static func unlock_skill(id: StringName) -> bool:
	if not can_unlock_skill(id):
		return false
	_skill_points -= get_skill_cost(id)
	_skills[id] = get_skill_level(id) + 1
	return true


## Passing a branch returns just that branch; the no-arg form keeps every old
## caller working.
static func get_skill_ids(branch: StringName = &"") -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: Variant in SKILL_DEFS.keys():
		var key := StringName(id)
		if branch == &"" or get_skill_branch(key) == branch:
			ids.append(key)
	return ids


# --- unique boss abilities --------------------------------------------------


static func get_ability_def(id: StringName) -> Dictionary:
	return BOSS_ABILITIES.get(id, {})


static func get_ability_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: Variant in BOSS_ABILITIES.keys():
		ids.append(StringName(id))
	return ids


## A boss ending grants the ability permanently. Re-awarding an already owned
## ability just returns false; mastery can still grow through use.
static func unlock_boss_ability(id: StringName) -> bool:
	if id == &"" or not BOSS_ABILITIES.has(id) or _abilities.has(id):
		return false
	_abilities[id] = true
	_ability_mastery[id] = 0
	if _active_abilities.size() < MAX_ABILITY_SLOTS:
		_active_abilities.append(id)
	return true


static func has_boss_ability(id: StringName) -> bool:
	return _abilities.has(id)


static func get_ability_mastery(id: StringName) -> int:
	return int(_ability_mastery.get(id, 0))


static func get_ability_mastery_required(id: StringName) -> int:
	return int(get_ability_def(id).get("mastery_required", 20))


static func has_ability_mastery(id: StringName) -> bool:
	return has_boss_ability(id) and get_ability_mastery(id) >= get_ability_mastery_required(id)


## Call where an ability does something. Mastery is use-based, never bought.
static func record_ability_use(id: StringName, amount: int = 1) -> void:
	if not has_boss_ability(id) or amount <= 0:
		return
	var required := get_ability_mastery_required(id)
	var before := get_ability_mastery(id)
	var after := mini(before + amount, required)
	_ability_mastery[id] = after
	if before < required and after >= required:
		Events.notification_requested.emit(
			"%s mastered" % String(get_ability_def(id).get("title", id))
		)


static func get_active_abilities() -> Array[StringName]:
	return _active_abilities.duplicate()


static func is_ability_active(id: StringName) -> bool:
	return _active_abilities.has(id)


## Passive skills are always on; only unique boss abilities occupy slots.
static func toggle_ability_slot(id: StringName) -> bool:
	if not has_boss_ability(id):
		return false
	var index := _active_abilities.find(id)
	if index >= 0:
		_active_abilities.remove_at(index)
		return true
	if _active_abilities.size() >= MAX_ABILITY_SLOTS:
		return false
	_active_abilities.append(id)
	return true


static func get_mastery_text(id: StringName) -> String:
	if not has_boss_ability(id):
		return "Not discovered"
	if has_ability_mastery(id):
		return "Mastered — %s" % String(get_ability_def(id).get("mastery_line", ""))
	return "Mastery %d/%d" % [
		get_ability_mastery(id), get_ability_mastery_required(id)
	]


# --- shop upgrades ---------------------------------------------------------


static func get_upgrade_level(id: StringName) -> int:
	return int(_upgrades.get(id, 0))


static func get_upgrade_def(id: StringName) -> Dictionary:
	return SHOP_DEFS.get(id, {})


static func get_upgrade_price(id: StringName) -> int:
	var def := get_upgrade_def(id)
	if def.is_empty():
		return 0
	var level := get_upgrade_level(id)
	return int(def.get("base_cost", 10)) + int(def.get("step", 5)) * level


static func can_buy_upgrade(id: StringName) -> bool:
	var def := get_upgrade_def(id)
	if def.is_empty():
		return false
	if get_upgrade_level(id) >= int(def.get("max_level", 1)):
		return false
	return _coins >= get_discounted_price(get_upgrade_price(id))


## Buys the next rank of a shop upgrade. Returns true on success.
static func buy_upgrade(id: StringName) -> bool:
	if not can_buy_upgrade(id):
		return false
	if not spend_coins(get_discounted_price(get_upgrade_price(id))):
		return false
	_upgrades[id] = get_upgrade_level(id) + 1
	return true


## Three upgrades offered this run. Randomized on a new game and after every
## purchase so two playthroughs see different shelves.
static func get_shop_offers() -> Array[StringName]:
	if _offers.is_empty():
		roll_shop_offers()
	return _offers.duplicate()


static func roll_shop_offers() -> void:
	var pool: Array[StringName] = []
	for id: Variant in SHOP_DEFS.keys():
		var key := StringName(id)
		var def := get_upgrade_def(key)
		if get_upgrade_level(key) < int(def.get("max_level", 1)):
			pool.append(key)

	pool.shuffle()
	_offers.clear()
	for i in mini(3, pool.size()):
		_offers.append(pool[i])

	# If everything is maxed out, fall back to the whole list so the panel still
	# has something to show.
	if _offers.is_empty():
		for id: Variant in SHOP_DEFS.keys():
			_offers.append(StringName(id))


# --- favor and discounts ---------------------------------------------------


static func get_favor(npc_id: StringName) -> int:
	return int(_favor.get(npc_id, 0))


## Increases a villager's favor. Returns the new value.
static func add_favor(npc_id: StringName, amount: int = 1) -> int:
	if npc_id == &"" or amount == 0:
		return get_favor(npc_id)
	var value := maxi(get_favor(npc_id) + amount, 0)
	_favor[npc_id] = value
	return value


## Discount offered by one villager: 5% per favor point, capped at 30%.
static func get_discount(npc_id: StringName) -> float:
	return minf(float(get_favor(npc_id)) * 0.05, 0.30)


## The market uses the best relationship the player has with any villager.
static func get_best_discount() -> float:
	var best := 0.0
	for value: Variant in _favor.values():
		best = maxf(best, minf(float(value) * 0.05, 0.30))
	return best


static func get_discounted_price(base_price: int) -> int:
	var price := float(base_price) * (1.0 - get_best_discount())
	return maxi(int(round(price)), 1)


# --- ledger ----------------------------------------------------------------


static func has_ledger() -> bool:
	return _ledger_found


static func set_ledger_found(found: bool = true) -> void:
	_ledger_found = found


static func add_ledger_page(id: StringName) -> bool:
	if id == &"" or _ledger_pages.has(id):
		return false
	_ledger_pages[id] = true
	return true


static func has_ledger_page(id: StringName) -> bool:
	return _ledger_pages.has(id)


static func get_ledger_pages() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: Variant in _ledger_pages.keys():
		ids.append(StringName(id))
	return ids


static func get_ledger_page_count() -> int:
	return _ledger_pages.size()


static func get_lore_title(id: StringName) -> String:
	var def: Dictionary = LORE_DEFS.get(id, {})
	return String(def.get("title", ""))


static func get_lore_body(id: StringName) -> String:
	var def: Dictionary = LORE_DEFS.get(id, {})
	return String(def.get("body", ""))


static func get_stock() -> Dictionary:
	return STOCK.duplicate()


static func get_stock_price(item_id: StringName) -> int:
	return get_discounted_price(int(STOCK.get(item_id, 0)))


# --- persistence -----------------------------------------------------------


static func save_data() -> Dictionary:
	return {
		"xp": _xp,
		"level": _level,
		"skill_points": _skill_points,
		"coins": _coins,
		"skills": _id_dict_to_strings(_skills),
		"upgrades": _id_dict_to_strings(_upgrades),
		"offers": _offers.duplicate(),
		"ledger_pages": _ledger_pages.keys(),
		"ledger_found": _ledger_found,
		"favor": _id_dict_to_strings(_favor),
		# Additive v3 keys. Older saves simply have no entry and load as empty.
		"practice": _id_dict_to_strings(_practice),
		"abilities": _id_dict_to_strings(_abilities),
		"ability_mastery": _id_dict_to_strings(_ability_mastery),
		"active_abilities": _active_abilities.duplicate(),
		"kill_counts": _id_dict_to_strings(_kill_counts),
		"kill_day": _kill_day,
	}


static func load_data(data: Dictionary) -> void:
	reset()

	_xp = maxi(int(data.get("xp", 0)), 0)
	_level = maxi(int(data.get("level", 1)), 1)
	_skill_points = maxi(int(data.get("skill_points", 0)), 0)
	_coins = maxi(int(data.get("coins", 0)), 0)
	_ledger_found = bool(data.get("ledger_found", false))

	for id: Variant in data.get("skills", {}).keys():
		_skills[StringName(id)] = int((data["skills"] as Dictionary)[id])
	for id: Variant in data.get("upgrades", {}).keys():
		_upgrades[StringName(id)] = int((data["upgrades"] as Dictionary)[id])
	for id: Variant in data.get("favor", {}).keys():
		_favor[StringName(id)] = int((data["favor"] as Dictionary)[id])
	for id: Variant in data.get("ledger_pages", []):
		_ledger_pages[StringName(id)] = true

	_offers.clear()
	for id: Variant in data.get("offers", []):
		_offers.append(StringName(id))
	if _offers.is_empty():
		roll_shop_offers()

	# Additive fields. A save written before this pass loads with no practice,
	# no boss abilities and no kill tally, which is the correct fresh state.
	for id: Variant in data.get("practice", {}).keys():
		_practice[StringName(id)] = int((data["practice"] as Dictionary)[id])
	for id: Variant in data.get("abilities", {}).keys():
		_abilities[StringName(id)] = true
	for id: Variant in data.get("ability_mastery", {}).keys():
		_ability_mastery[StringName(id)] = int(
			(data["ability_mastery"] as Dictionary)[id]
		)
	for id: Variant in data.get("kill_counts", {}).keys():
		_kill_counts[String(id)] = int((data["kill_counts"] as Dictionary)[id])
	_kill_day = int(data.get("kill_day", -1))

	_active_abilities.clear()
	for id: Variant in data.get("active_abilities", []):
		var key := StringName(id)
		if _abilities.has(key) and _active_abilities.size() < MAX_ABILITY_SLOTS:
			_active_abilities.append(key)
	# A slot was once filled by an ability the save no longer grants: refill from
	# owned abilities so the HUD never shows an empty slot next to a known power.
	if _active_abilities.is_empty():
		for id: Variant in _abilities.keys():
			if _active_abilities.size() >= MAX_ABILITY_SLOTS:
				break
			_active_abilities.append(StringName(id))


static func _id_dict_to_strings(source: Dictionary) -> Dictionary:
	var out := {}
	for id: Variant in source.keys():
		out[String(id)] = int(source[id])
	return out
