class_name PropertyLog
extends RefCounted
## The first property the sandbox lets Rowan own: the old storehouse by the
## market. Ownership is a `WorldState` fact, so it saves without a new block.
##
## Project-local rule: property is bought once with coins, never rented, and a
## storehouse is a place to leave goods, not an income source.

const STOREHOUSE_PRICE := 120
const STOREHOUSE_FACT := &"property.storehouse.owned"


static func is_owned() -> bool:
	return WorldState.get_fact(STOREHOUSE_FACT)


static func can_afford() -> bool:
	return Progression.get_coins() >= STOREHOUSE_PRICE


## Returns an empty string on success, or the sentence explaining the refusal.
static func buy_storehouse() -> String:
	if is_owned():
		return "The old storehouse is already yours."
	if not Progression.spend_coins(STOREHOUSE_PRICE):
		return "You need %d coins for the old storehouse." % STOREHOUSE_PRICE
	WorldState.set_fact(STOREHOUSE_FACT, true)
	WorldState.add_mood(1)
	return ""


static func reset() -> void:
	WorldState.set_fact(STOREHOUSE_FACT, false)
