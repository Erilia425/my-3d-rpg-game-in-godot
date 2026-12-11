class_name Collectibles
extends RefCounted
## The "everything found" check behind the Field Notes completion marker.
##
## A place counts when ExplorationLog has recorded it; a secret counts when
## its readable note set the WorldState fact. Both are already persisted, so
## the marker survives save/load and needs no new save field.

const SECRET_FACTS: Array[StringName] = [
	&"discover.marrow_wood",
	&"discover.blood_forest",
	&"discover.root_crowned_mother",
	&"discover.night_market_threshold",
	&"discover.lavender_field",
	&"discover.western_river",
	&"discover.brambled_valley",
	&"discover.ashfall_road",
	&"discover.silent_forest",
	&"discover.stonebridge_road",
	&"discover.briarwell_road",
	&"discover.farm",
	&"lore.chapel.windows",
	&"lore.whisperwings",
]


static func all_found() -> bool:
	if not ExplorationLog.all_found():
		return false
	for fact in SECRET_FACTS:
		if not WorldState.get_fact(fact, false):
			return false
	return true


static func secret_count() -> int:
	var found := 0
	for fact in SECRET_FACTS:
		if WorldState.get_fact(fact, false):
			found += 1
	return found


static func secret_total() -> int:
	return SECRET_FACTS.size()
