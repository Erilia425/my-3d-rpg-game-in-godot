class_name FactionLog
extends RefCounted
## Two existing Hollow powers, read as factions. No new faction is invented:
## the **Keepers** (chapel, records, the fine box) and the **Hive** (Thatch, the
## apiary and the bee bosses).
##
## Standing is derived from what the player already did, so it needs no save
## block of its own. It changes two things: the Keepers reduce the fine, and the
## Hive gives a second jar at the daily apiary harvest.

const KEEPERS := &"keepers"
const HIVE := &"hive"


static func keepers_rep() -> int:
	var rep := 0
	if WorldState.get_fact(&"fact.chapel_bell.rings"):
		rep += 3
	if WorldState.get_fact(&"fact.chapel_crypt.open"):
		rep += 2
	rep -= int(float(CrimeLog.get_bounty()) / float(CrimeLog.KILL_BOUNTY))
	return clampi(rep, -5, 5)


static func hive_rep() -> int:
	var rep := 0
	if QuestLog.is_completed(&"quest.thatch_bees"):
		rep += 3
	rep += int(float(WorldState.get_counter(&"activity.beekeeping.harvests")) / 5.0)
	return clampi(rep, 0, 5)


static func keepers_word() -> String:
	var rep := keepers_rep()
	if rep < 0:
		return "Unwelcome"
	if rep >= 3:
		return "Trusted"
	return "Watched"


static func hive_word() -> String:
	var rep := hive_rep()
	if rep >= 3:
		return "Welcomed"
	if rep >= 1:
		return "Known"
	return "Distant"


## Trusted Keepers take a fifth off a fine, never the work-off route.
static func fine_multiplier() -> float:
	return 0.8 if keepers_rep() >= 3 else 1.0


static func hive_harvest_bonus() -> int:
	return 1 if hive_rep() >= 3 else 0


static func summary() -> String:
	return "Keepers: %s (%d) · Hive: %s (%d)" % [
		keepers_word(), keepers_rep(), hive_word(), hive_rep()
	]
