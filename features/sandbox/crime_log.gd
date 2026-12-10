class_name CrimeLog
extends RefCounted
## The Keepers' account of what Rowan has done.
##
## A static service like `Ledger` and `WorldState` (no autoload, no save block of
## its own): the bounty is a `WorldState` counter and `crime.wanted` is a fact,
## so it persists through the existing `world.state` save without a version bump.
##
## Project-local rule for the sandbox: harming a villager is a crime, the bounty
## is paid in coins to a Keeper's fine box, and paying clears the record. No jail
## map, no guard patrol, no exile are added here.

const BOUNTY_COUNTER := &"crime.bounty"
const WANTED_FACT := &"crime.wanted"
const KILL_BOUNTY := 45
const KILL_MOOD := -3
const KILL_TRUST := -3


static func get_bounty() -> int:
	return maxi(WorldState.get_counter(BOUNTY_COUNTER), 0)


static func is_wanted() -> bool:
	return get_bounty() > 0 or WorldState.get_fact(WANTED_FACT)


## A villager was killed. The person remembers it, the town mood drops, and the
## Keepers put a price on the deed.
static func record_kill(person_id: StringName) -> void:
	WorldState.add_counter(BOUNTY_COUNTER, KILL_BOUNTY)
	WorldState.set_fact(WANTED_FACT, true)
	WorldState.add_mood(KILL_MOOD)
	if person_id != &"":
		WorldState.remember(person_id, &"killed", KILL_TRUST)


## Paying at the fine box. Returns an empty string on success, or the reason it
## was refused, so the station can say what happened without guessing.
static func pay_fine() -> String:
	var bounty := get_bounty()
	if bounty <= 0:
		WorldState.set_fact(WANTED_FACT, false)
		return "There is no bounty to pay."
	# Keepers who trust Rowan take a fifth off the price.
	var cost := maxi(int(round(float(bounty) * FactionLog.fine_multiplier())), 1)
	if not Progression.spend_coins(cost):
		return "You cannot pay %d coins." % cost
	WorldState.set_counter(BOUNTY_COUNTER, 0)
	WorldState.set_fact(WANTED_FACT, false)
	return ""


## Keeper labour: a second way out of the wanted state for a player with no
## coins. Two hours of work clears ten coins of bounty.
const WORK_OFF_BOUNTY := 10
const WORK_OFF_HOURS := 2.0


static func work_off() -> String:
	var bounty := get_bounty()
	if bounty <= 0:
		return "The Keepers have no work for you today."
	var reduced := mini(WORK_OFF_BOUNTY, bounty)
	WorldState.set_counter(BOUNTY_COUNTER, bounty - reduced)
	if bounty - reduced <= 0:
		WorldState.set_fact(WANTED_FACT, false)
	WorldClock.advance(WORK_OFF_HOURS)
	return "You work two hours for the Keepers. %d coins of the bounty are cleared." % reduced


static func reset() -> void:
	WorldState.set_counter(BOUNTY_COUNTER, 0)
	WorldState.set_fact(WANTED_FACT, false)
