class_name CinderUpgrades
extends RefCounted
## World-level upgrades for the Cinder Wand, stored as WorldState counters so
## no save migration is needed. Three tracks, each 0-3:
##   fuel   — bigger coal pouch, more charges when fuel is found
##   flame  — the burst scorches physical spiders as it passes
##   reach  — the flame carries further

const ITEM_FUEL := &"item.wand_fuel_pouch"
const ITEM_FLAME := &"item.wand_ember_core"
const ITEM_REACH := &"item.wand_long_nozzle"
const MAX_LEVEL := 3

const TRACKS: Array[StringName] = [&"fuel", &"flame", &"reach"]
const LABELS := {
	&"fuel": "Coal Pouch", &"flame": "Ember Core", &"reach": "Long Nozzle"
}


static func counter_id(track: StringName) -> StringName:
	return StringName("cinder.%s" % track)


static func get_level(track: StringName) -> int:
	return clampi(WorldState.get_counter(counter_id(track)), 0, MAX_LEVEL)


static func item_for(track: StringName) -> StringName:
	match track:
		&"fuel":
			return ITEM_FUEL
		&"flame":
			return ITEM_FLAME
		&"reach":
			return ITEM_REACH
	return &""


static func can_upgrade(track: StringName, inventory: InventoryComponent) -> bool:
	if get_level(track) >= MAX_LEVEL or inventory == null:
		return false
	return inventory.has_item(item_for(track))


static func upgrade(track: StringName, inventory: InventoryComponent) -> bool:
	if not can_upgrade(track, inventory):
		return false
	inventory.remove_item(item_for(track), 1)
	WorldState.add_counter(counter_id(track), 1)
	if track == &"fuel":
		var fuel := ItemDatabase.get_item(&"item.cinder_fuel")
		if fuel != null:
			inventory.add_item(fuel, 2)
	return true


static func add_fuel_from_pickup(amount: int) -> int:
	return amount + get_level(&"fuel")


static func burn_range(base: float) -> float:
	return base + 1.2 * float(get_level(&"reach"))


static func flame_damage() -> float:
	return 3.0 * float(get_level(&"flame"))
