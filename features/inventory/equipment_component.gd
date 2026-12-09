class_name EquipmentComponent
extends Node
## Owns what the actor has equipped, and derives combat values from it.
##
## Equipped items are owned here, not by the inventory: equipping moves one item
## out of `InventoryComponent` and unequipping moves it back.

signal equipment_changed()

@export var unarmed_damage: float = 6.0

var _inventory: InventoryComponent
## EquipSlot (int) -> ItemData
var _equipped: Dictionary = {}
## EquipSlot (int) -> {"uid": int, "level": int}; the instance worn in that slot.
var _meta: Dictionary = {}
## Set definitions and their 2-piece / 4-piece tiers live in `SetBonuses`; this
## component only counts worn pieces and applies the active set's totals.


## The owner wires this up in _ready(). Components never reach for siblings.
func setup(inventory: InventoryComponent) -> void:
	_inventory = inventory


## Moves one item from the inventory into its slot, swapping out anything there.
## The instance UID and smithing level travel with it.
func equip(id: StringName) -> bool:
	var data := ItemDatabase.get_item(id)
	if data == null or not data.is_equipment():
		return false
	if _inventory == null or not _inventory.has_item(id):
		return false

	var meta := _inventory.take_one(id)
	if meta.is_empty():
		return false

	var previous: ItemData = _equipped.get(data.equip_slot)
	var previous_meta: Dictionary = _meta.get(data.equip_slot, {})
	if previous != null:
		var returned := _inventory.add_item(
			previous, 1,
			int(previous_meta.get("uid", 0)),
			int(previous_meta.get("level", 0)),
			StringName(previous_meta.get("enchant", &""))
		)
		if returned == 0:
			# No room to return the old item: put the new one back and give up.
			_inventory.add_item(
				data, 1, int(meta.get("uid", 0)), int(meta.get("level", 0)),
				StringName(meta.get("enchant", &""))
			)
			return false

	_equipped[data.equip_slot] = data
	_meta[data.equip_slot] = {
		"uid": int(meta.get("uid", 0)),
		"level": int(meta.get("level", 0)),
		"enchant": StringName(meta.get("enchant", &"")),
	}
	equipment_changed.emit()
	return true


## Returns the equipped item of `slot` to the inventory.
func unequip(slot: int) -> bool:
	var data: ItemData = _equipped.get(slot)
	if data == null:
		return false
	var meta: Dictionary = _meta.get(slot, {})
	if _inventory != null:
		var returned := _inventory.add_item(
			data, 1,
			int(meta.get("uid", 0)),
			int(meta.get("level", 0)),
			StringName(meta.get("enchant", &""))
		)
		if returned == 0:
			return false

	_equipped.erase(slot)
	_meta.erase(slot)
	equipment_changed.emit()
	return true


func get_equipped(slot: int) -> ItemData:
	return _equipped.get(slot) as ItemData


## The slot holding `id`, or -1 when it is only in the bag. Used by the UI so a
## worn item offers "Unequip" instead of silently failing to equip itself.
func find_slot(id: StringName) -> int:
	for slot in _equipped:
		var data: ItemData = _equipped[slot]
		if data != null and data.id == id:
			return int(slot)
	return -1


func get_weapon() -> ItemData:
	return get_equipped(ItemData.EquipSlot.MAIN_HAND)


## The equipped bow, crossbow or staff. `null` when the ranged slot is empty.
func get_ranged_weapon() -> ItemData:
	return get_equipped(ItemData.EquipSlot.RANGED)


## The weapon the player can actually shoot with. A ranged weapon in the main
## hand works too, so a revolver held like a sword is not dead weight.
func get_active_ranged() -> ItemData:
	var ranged := get_equipped(ItemData.EquipSlot.RANGED)
	if ranged != null:
		return ranged
	var main := get_equipped(ItemData.EquipSlot.MAIN_HAND)
	if main != null and main.ranged_damage > 0.0:
		return main
	return null


## A copy of the instance data worn in `slot` (`uid`, `level`).
func get_equipped_meta(slot: int) -> Dictionary:
	return (_meta.get(slot, {}) as Dictionary).duplicate()


func get_equipped_uid(slot: int) -> int:
	var meta: Dictionary = _meta.get(slot, {})
	return int(meta.get("uid", 0))


func get_equipped_level(slot: int) -> int:
	var meta: Dictionary = _meta.get(slot, {})
	return int(meta.get("level", 0))


## Raises or lowers the worn instance's smithing level. The per-type legacy
## counter is separate and still applies.
func set_equipped_level(slot: int, level: int) -> void:
	var meta: Dictionary = _meta.get(slot, {})
	if meta.is_empty():
		return
	meta["level"] = clampi(level, 0, 3)
	_meta[slot] = meta
	equipment_changed.emit()


func get_equipped_enchant(slot: int) -> StringName:
	var meta: Dictionary = _meta.get(slot, {})
	return StringName(meta.get("enchant", &""))


func set_equipped_enchant(slot: int, enchant: StringName) -> void:
	var meta: Dictionary = _meta.get(slot, {})
	if meta.is_empty():
		return
	meta["enchant"] = enchant
	_meta[slot] = meta
	equipment_changed.emit()


func get_body_armor() -> ItemData:
	return get_equipped(ItemData.EquipSlot.BODY)


## How many equipped pieces carry `set_id`. Each slot counts once, so a set can
## reach four pieces by filling main hand, body, ranged and tool.
func get_set_piece_count(set_id: StringName) -> int:
	if set_id.is_empty():
		return 0
	var count := 0
	for slot in _equipped.keys():
		var item: ItemData = _equipped[slot]
		if item != null and item.set_id == set_id:
			count += 1
	return count


## The set with the most worn pieces at or above the first tier. Ties keep the
## first set seen in slot order so the answer is stable between frames.
func get_active_set() -> StringName:
	var counts: Dictionary = {}
	for slot in _equipped.keys():
		var item: ItemData = _equipped[slot]
		if item == null or item.set_id.is_empty():
			continue
		counts[item.set_id] = int(counts.get(item.set_id, 0)) + 1

	var best := &""
	var best_count := 0
	for set_id in counts.keys():
		var count := int(counts[set_id])
		if count < 2 or count <= best_count:
			continue
		best = set_id
		best_count = count
	return best


## The active set's bonus dictionary (empty when no set reaches two pieces).
func get_set_bonuses() -> Dictionary:
	var set_id := get_active_set()
	if set_id.is_empty():
		return {}
	return SetBonuses.bonuses_for(set_id, get_set_piece_count(set_id))


func get_set_bonus(key: String) -> float:
	return float(get_set_bonuses().get(key, 0.0))


## True when any worn set reaches its first (two-piece) tier.
func has_set_bonus() -> bool:
	return not get_active_set().is_empty()


## Extra ranged damage from the active set.
func get_ranged_damage_bonus() -> float:
	return get_set_bonus("ranged_damage")


## The active set's four-piece proc id, or an empty name below four pieces.
func get_set_proc() -> StringName:
	var set_id := get_active_set()
	if set_id.is_empty():
		return &""
	if get_set_piece_count(set_id) < 4:
		return &""
	return SetBonuses.proc_id(set_id)


func has_set_proc(proc_id: StringName) -> bool:
	return not proc_id.is_empty() and get_set_proc() == proc_id


func get_attack_damage() -> float:
	var weapon := get_weapon()
	if weapon == null:
		return unarmed_damage
	# Legacy per-type quality plus this instance's own smithing level.
	var legacy := WorldState.get_counter(
		StringName("upgrade.%s" % weapon.id)
	)
	var level := legacy + get_equipped_level(ItemData.EquipSlot.MAIN_HAND)
	var enchant := get_equipped_enchant(ItemData.EquipSlot.MAIN_HAND)
	return (
		unarmed_damage + weapon.damage + float(level) * 2.0
		+ Enchantments.damage(enchant)
		+ get_set_bonus("damage")
	)


func get_armor_value() -> float:
	var armor := get_body_armor()
	if armor == null:
		return 0.0
	var legacy := WorldState.get_counter(
		StringName("upgrade.%s" % armor.id)
	)
	var level := legacy + get_equipped_level(ItemData.EquipSlot.BODY)
	var enchant := get_equipped_enchant(ItemData.EquipSlot.BODY)
	return (
		armor.armor + float(level) + Enchantments.armor(enchant)
		+ get_set_bonus("armor")
	)


## Weapon reach beyond the 2.4 m melee base. A spear reads as a spear.
func get_attack_reach() -> float:
	var weapon := get_weapon()
	var base := 0.0 if weapon == null else weapon.attack_reach
	return base + get_set_bonus("reach")


## Stamina multiplier for one swing. Clamped so a malformed item cannot make a
## swing free or impossible. The Bone set's four-piece tier shaves it further.
func get_stamina_multiplier() -> float:
	var weapon := get_weapon()
	if weapon == null:
		return 1.0
	var base := clampf(weapon.stamina_multiplier, 0.25, 3.0)
	return clampf(base - get_set_bonus("stamina"), 0.25, 3.0)


## Metres per second added by the worn outfit and set.
func get_move_speed_bonus() -> float:
	var armor := get_body_armor()
	if armor == null:
		return 0.0
	var enchant := get_equipped_enchant(ItemData.EquipSlot.BODY)
	return armor.move_speed_bonus + Enchantments.move(enchant) + get_set_bonus("move_speed")


## Fraction of spore damage ignored by the worn outfit and set.
func get_spore_resist() -> float:
	var armor := get_body_armor()
	if armor == null:
		return clampf(get_set_bonus("spore_resist"), 0.0, 0.9)
	return clampf(
		armor.spore_resist + get_set_bonus("spore_resist"), 0.0, 0.9
	)


# --- persistence -----------------------------------------------------------
#
# Equipped items are saved by id and slot; the definitions come back from
# `ItemDatabase`, so a renamed id is reported and skipped instead of crashing.


func save_data() -> Dictionary:
	var slots: Array = []
	for slot in _equipped.keys():
		var item: ItemData = _equipped[slot]
		if item == null:
			continue
		var meta: Dictionary = _meta.get(slot, {})
		slots.append({
			"slot": int(slot),
			"id": String(item.id),
			"uid": int(meta.get("uid", 0)),
			"level": int(meta.get("level", 0)),
			"enchant": String(meta.get("enchant", "")),
		})
	return {"slots": slots}


func load_data(data: Dictionary) -> void:
	_equipped.clear()
	_meta.clear()

	var slots: Array = data.get("slots", [])
	for entry in slots:
		if not entry is Dictionary:
			continue

		var id := StringName(str(entry.get("id", "")))
		var item := ItemDatabase.get_item(id)
		var slot := int(entry.get("slot", ItemData.EquipSlot.NONE))
		if item == null or not item.is_equipment():
			push_warning("EquipmentComponent: skipping unknown equipment '%s'" % id)
			continue

		_equipped[slot] = item
		_meta[slot] = {
			"uid": int(entry.get("uid", 0)),
			"level": int(entry.get("level", 0)),
			"enchant": StringName(entry.get("enchant", "")),
		}

	equipment_changed.emit()
