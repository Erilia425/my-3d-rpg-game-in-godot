class_name GunUpgrades
extends RefCounted
## Additive permanent upgrades for `item.gun`, stored in existing WorldState.

const SCOPE := &"scope"
const CROSSHAIR := &"crosshair"
const RANGE := &"range"
const STABILIZATION := &"stabilization"
const AMMO_SPACES := &"ammo_spaces"

const UPGRADES: Array[StringName] = [SCOPE, CROSSHAIR, RANGE, STABILIZATION, AMMO_SPACES]
const PRICES: Dictionary = {
	SCOPE: 30,
	CROSSHAIR: 20,
	RANGE: 30,
	STABILIZATION: 30,
	AMMO_SPACES: 25,
}

const RANGE_MULTIPLIER := 1.5
const STABILIZATION_ASSIST := 0.5
const AMMO_SPACE_BONUS := 4

static func has_upgrade(upgrade_id: StringName) -> bool:
	if not UPGRADES.has(upgrade_id):
		return false
	return WorldState.get_fact(_flag(upgrade_id))


static func price(upgrade_id: StringName) -> int:
	return int(PRICES.get(upgrade_id, 0))


static func purchase(upgrade_id: StringName) -> bool:
	if not UPGRADES.has(upgrade_id) or has_upgrade(upgrade_id):
		return false
	var cost := price(upgrade_id)
	if cost <= 0 or not Progression.spend_coins(cost):
		return false
	WorldState.set_fact(_flag(upgrade_id), true)
	Events.town_state_changed.emit()
	return true


static func extra_ammo_spaces() -> int:
	return AMMO_SPACE_BONUS if has_upgrade(AMMO_SPACES) else 0


static func _flag(upgrade_id: StringName) -> StringName:
	return StringName("gun.upgrades.%s" % upgrade_id)
