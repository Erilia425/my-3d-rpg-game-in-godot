class_name SetBonuses
extends RefCounted
## Per-set equipment bonuses.
##
## A set is a tag (`ItemData.set_id`) shared by several pieces. The worn pieces
## are counted across every equipment slot, and two tiers unlock: **2 pieces**
## and **4 pieces**. The tiers are totals, not additions: wearing four pieces
## replaces the two-piece values rather than stacking on top of them, so a set
## never quietly doubles.
##
## This is a static service like `Enchantments`: no autoload, no saved state. The
## worn pieces already live in `EquipmentComponent`, and a save only has to store
## equipment, so the bonus is derived every time it is needed.

## `set_id -> {name, two, four, two_text, four_text}`.
## Each tier dictionary uses the same keys as `EquipmentComponent` getters:
## damage, armor, ranged_damage, move_speed, spore_resist, reach, stamina.
const SETS: Dictionary = {
	&"set.marrow": {
		"name": "Marrow",
		"two": {
			"damage": 2.0,
			"armor": 1.0,
			"ranged_damage": 2.0,
		},
		"four": {
			"damage": 2.0,
			"armor": 3.0,
			"ranged_damage": 4.0,
			"move_speed": 0.2,
		},
		"two_text": "+2 damage, +1 armour, +2 ranged damage",
		"four_text": "+2 damage, +3 armour, +4 ranged damage, +0.2 m/s",
		"proc_id": &"proc.marrow_memory",
		"proc_name": "Marrow Memory",
		"proc_text": "ranged hits reveal nearby memories",
	},
	&"set.myceliad": {
		"name": "Myceliad",
		"two": {
			"armor": 1.0,
			"spore_resist": 0.15,
			"ranged_damage": 2.0,
		},
		"four": {
			"armor": 3.0,
			"spore_resist": 0.25,
			"ranged_damage": 4.0,
			"move_speed": 0.1,
		},
		"two_text": "+1 armour, +15% spore resist, +2 ranged damage",
		"four_text": "+3 armour, +25% spore resist, +4 ranged damage, +0.1 m/s",
		"proc_id": &"proc.myceliad_burst",
		"proc_name": "Sporeburst",
		"proc_text": "spore shots burst on impact",
	},
	&"set.bone": {
		"name": "Bone",
		"two": {
			"damage": 2.0,
			"armor": 1.0,
		},
		"four": {
			"damage": 4.0,
			"armor": 2.0,
			"reach": 0.2,
			"stamina": 0.1,
		},
		"two_text": "+2 damage, +1 armour",
		"four_text": "+4 damage, +2 armour, +0.2 m reach, -10% swing cost",
		"proc_id": &"proc.bone_splinter",
		"proc_name": "Bone Splinter",
		"proc_text": "melee hits can splinter for bonus damage",
	},
}

## The count at which each tier unlocks, smallest first.
const TIERS: Array[int] = [2, 4]


## The definition for a set id, or an empty dictionary for an unknown tag.
static func get_set(set_id: StringName) -> Dictionary:
	return SETS.get(set_id, {})


## The tier a piece count reaches: 0, 2 or 4.
static func tier_for(set_id: StringName, count: int) -> int:
	if get_set(set_id).is_empty():
		return 0
	if count >= 4:
		return 4
	if count >= 2:
		return 2
	return 0


## The bonus dictionary for a set at `count` worn pieces. Empty when the set is
## unknown or below the first tier.
static func bonuses_for(set_id: StringName, count: int) -> Dictionary:
	var definition := get_set(set_id)
	var tier := tier_for(set_id, count)
	if definition.is_empty() or tier == 0:
		return {}
	return (definition.get("four" if tier == 4 else "two", {}) as Dictionary).duplicate()


## A human name for the set, falling back to the tag without its `set.` prefix.
static func name_of(set_id: StringName) -> String:
	var definition := get_set(set_id)
	if not definition.is_empty():
		return String(definition.get("name", "Set"))
	return String(set_id).replace("set.", "").capitalize()


## The effect text of one tier, e.g. "+2 damage, +1 armour".
static func tier_text(set_id: StringName, tier: int) -> String:
	var definition := get_set(set_id)
	if definition.is_empty() or tier <= 0:
		return ""
	return String(definition.get("four_text" if tier >= 4 else "two_text", ""))


## A shop/line description of the active tier and what the next tier adds.
static func describe(set_id: StringName, count: int) -> String:
	if get_set(set_id).is_empty():
		return ""
	var tier := tier_for(set_id, count)
	if tier == 0:
		return "%s set: wear 2 pieces for %s." % [
			name_of(set_id), tier_text(set_id, 2)
		]
	if tier == 2:
		return "%s set (2/4): %s. 4 pieces: %s, and %s." % [
			name_of(set_id), tier_text(set_id, 2), tier_text(set_id, 4),
			proc_text(set_id)
		]
	return "%s set (4/4): %s. %s: %s." % [
		name_of(set_id), tier_text(set_id, 4), proc_name(set_id),
		proc_text(set_id)
	]


## The four-piece proc id (`proc.marrow_memory`, etc.), or an empty name.
static func proc_id(set_id: StringName) -> StringName:
	return StringName(get_set(set_id).get("proc_id", &""))


static func proc_name(set_id: StringName) -> String:
	return String(get_set(set_id).get("proc_name", ""))


static func proc_text(set_id: StringName) -> String:
	return String(get_set(set_id).get("proc_text", ""))


## The word shown after a set bonus in the HUD or shop, e.g. "2/4".
static func progress_text(set_id: StringName, count: int) -> String:
	return "%d/4" % clampi(count, 0, 4)
