class_name Enchantments
extends RefCounted
## Three per-instance enchantments that go beyond a flat smithing level.
##
## An enchantment is stored in the item instance's meta (`enchant`), so it
## travels with that one sword or outfit through equip, unequip and save. The
## scrolls are consumables; using one applies it to the matching equipped slot.
##
## Effects are deliberately small and readable: Hearth is damage, Ward is armour,
## Wind is movement. More can be added as data here without touching the UI.

const HEARTH := &"enchant.hearth"
const WARD := &"enchant.ward"
const WIND := &"enchant.wind"

const DEFS: Dictionary = {
	HEARTH: {
		"name": "Hearth",
		"damage": 3.0,
		"armor": 0.0,
		"move": 0.0,
		"line": "The blade keeps a coal's worth of heat. +3 damage.",
	},
	WARD: {
		"name": "Ward",
		"damage": 0.0,
		"armor": 2.0,
		"move": 0.0,
		"line": "The stitches tighten against a blow. +2 armour.",
	},
	WIND: {
		"name": "Wind",
		"damage": 0.0,
		"armor": 0.0,
		"move": 0.4,
		"line": "The cloth remembers being weather. +0.4 m/s.",
	},
}


static func get_def(id: StringName) -> Dictionary:
	return DEFS.get(id, {})


static func get_name(id: StringName) -> String:
	return String(get_def(id).get("name", ""))


static func get_line(id: StringName) -> String:
	return String(get_def(id).get("line", ""))


## Hearth belongs to a weapon; Ward and Wind to a worn outfit.
static func slot_for(id: StringName) -> int:
	if id == HEARTH:
		return ItemData.EquipSlot.MAIN_HAND
	return ItemData.EquipSlot.BODY


static func damage(id: StringName) -> float:
	return float(get_def(id).get("damage", 0.0))


static func armor(id: StringName) -> float:
	return float(get_def(id).get("armor", 0.0))


static func move(id: StringName) -> float:
	return float(get_def(id).get("move", 0.0))
