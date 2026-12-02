class_name WorldLocations
extends RefCounted
## The planned geography of the wider world, as data.
##
## A static service like `QuestLog` (no autoload). This is a *map and story*
## registry, not 48 fake travel destinations. A marker becomes travelable only
## when it has a real scene in `travel_scene`; otherwise it appears in the map
## as lore and an unknown slot until the player discovers it.
##
## Categories are kept separate on purpose: the Hollow's chronology does not
## absorb other worlds, and moving thresholds are not ordinary roads.

enum Category {
	SETTLEMENT,
	WILDERNESS,
	LANDMARK,
	CROSSING,
	SPECIAL,
	VILLAGE,
}

const CATEGORY_TITLES: Dictionary = {
	Category.SETTLEMENT: "Settlements",
	Category.WILDERNESS: "Forests and wilderness",
	Category.LANDMARK: "Landmarks and special sites",
	Category.CROSSING: "Bridges, trails and wells",
	Category.SPECIAL: "Additional locations",
	Category.VILLAGE: "Mycelgrove Hollow",
}

## id, title, category, world_id, discovery fact or lore entry, travel scene (empty = lore only)
const LOCATIONS: Array[Dictionary] = [
	# --- 7 settlements ----------------------------------------------------
	{"id": &"loc.mycelgrove", "title": "Mycelgrove Hollow", "category": Category.SETTLEMENT, "world_id": &"hollow", "lore": &"", "scene": "res://scenes/town.tscn"},
	{"id": &"loc.ashfall", "title": "Ashfall", "category": Category.SETTLEMENT, "world_id": &"hollow", "lore": &"", "scene": "res://scenes/town.tscn"},
	{"id": &"loc.thornridge", "title": "Thornridge", "category": Category.SETTLEMENT, "world_id": &"hollow", "lore": &"", "scene": "res://scenes/town.tscn"},
	{"id": &"loc.briarwell", "title": "Briarwell", "category": Category.SETTLEMENT, "world_id": &"briarwell", "lore": &"lore.briarwell.kit", "scene": ""},
	{"id": &"loc.stonebridge", "title": "Stonebridge", "category": Category.SETTLEMENT, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.briarbank", "title": "Briarbank", "category": Category.SETTLEMENT, "world_id": &"briarbank", "lore": &"lore.briarbank.markets", "scene": ""},
	{"id": &"loc.redmere", "title": "Redmere", "category": Category.SETTLEMENT, "world_id": &"redmere", "lore": &"lore.redmere.burial", "scene": ""},

	# --- 9 wilderness regions ---------------------------------------------
	{"id": &"loc.whispering_forest", "title": "Whispering Forest", "category": Category.WILDERNESS, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.blue_forest", "title": "Blue Forest", "category": Category.WILDERNESS, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.silent_forest", "title": "Silent Forest", "category": Category.WILDERNESS, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.downward_growing_forest", "title": "Downward-Growing Forest", "category": Category.WILDERNESS, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.hungry_hills", "title": "Hungry Hills", "category": Category.WILDERNESS, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.hungry_meadow", "title": "Hungry Meadow", "category": Category.WILDERNESS, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.marrow_wood", "title": "Marrow Wood", "category": Category.WILDERNESS, "world_id": &"redmere", "lore": &"", "scene": ""},
	{"id": &"loc.blood_forest", "title": "Blood Forest", "category": Category.WILDERNESS, "world_id": &"redmere", "lore": &"", "scene": ""},
	{"id": &"loc.spare_forest", "title": "Spare Forest", "category": Category.WILDERNESS, "world_id": &"hollow", "lore": &"", "scene": ""},

	# --- 9 landmarks -------------------------------------------------------
	{"id": &"loc.brambled_river_valley", "title": "Brambled River Valley", "category": Category.LANDMARK, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.western_river", "title": "Western River", "category": Category.LANDMARK, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.farm", "title": "The Farm", "category": Category.LANDMARK, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.cider_mill", "title": "The Cider Mill", "category": Category.LANDMARK, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.lavender_field", "title": "The Lavender Field", "category": Category.LANDMARK, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.green_velvet_house", "title": "Green Velvet House", "category": Category.LANDMARK, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.night_market", "title": "Night Market", "category": Category.LANDMARK, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.laughing_man_cave", "title": "Cave of the Laughing Man", "category": Category.LANDMARK, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.whispering_ground", "title": "Whispering Ground", "category": Category.LANDMARK, "world_id": &"hollow", "lore": &"", "scene": ""},

	# --- 7 crossings -------------------------------------------------------
	{"id": &"loc.bramble_span", "title": "Bramble Span", "category": Category.CROSSING, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.split_rail", "title": "Split Rail Crossing", "category": Category.CROSSING, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.honeyed_way", "title": "The Honeyed Way", "category": Category.CROSSING, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.rootpath", "title": "The Rootpath", "category": Category.CROSSING, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.parish_well", "title": "The Parish Well", "category": Category.CROSSING, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.seamstress_well", "title": "The Seamstress's Well", "category": Category.CROSSING, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.orchard_sink", "title": "The Orchard Sink", "category": Category.CROSSING, "world_id": &"hollow", "lore": &"", "scene": ""},

	# --- 2 additional unique locations ------------------------------------
	{"id": &"loc.valley_of_returning", "title": "Valley of Returning", "category": Category.SPECIAL, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.mossed_well", "title": "Mossed Well", "category": Category.SPECIAL, "world_id": &"hollow", "lore": &"", "scene": ""},

	# --- 14 places inside Mycelgrove --------------------------------------
	{"id": &"loc.village_chapel", "title": "The Chapel", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_bell_tower", "title": "The Bell Tower", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_bakery", "title": "Auntie Bell's Bakery", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_bee_district", "title": "The Beekeeper District", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_threadkeeper", "title": "The Threadkeeper House", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_toothkeeper", "title": "The Toothkeeper House", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_market", "title": "Market Square", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_garden", "title": "The Communal Garden", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_home", "title": "Rowan's Home and Office", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_seamstress", "title": "The Seamstress's Yew Cottage", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_loom", "title": "Old Loom Tower", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_abandoned", "title": "The Abandoned Houses", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_children", "title": "The Children's Areas", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
	{"id": &"loc.village_street", "title": "The Village Street", "category": Category.VILLAGE, "world_id": &"hollow", "lore": &"", "scene": ""},
]

static var _discovered: Dictionary = {}


static func get_all() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in LOCATIONS:
		result.append((entry as Dictionary).duplicate())
	return result


static func find(id: StringName) -> Dictionary:
	for entry in LOCATIONS:
		if StringName(entry["id"]) == id:
			return entry
	return {}


static func get_by_category(category: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in LOCATIONS:
		if int(entry["category"]) == category:
			result.append((entry as Dictionary).duplicate())
	return result


## Called by LoreDatabase when a lore entry is found. Does not call back into
## LoreDatabase, so the two services cannot form a dependency cycle.
static func discover_by_lore(lore_id: StringName) -> void:
	for entry in LOCATIONS:
		if StringName(String(entry.get("lore", ""))) == lore_id:
			_discovered[StringName(entry["id"])] = true


static func discover(id: StringName) -> bool:
	if find(id).is_empty() or _discovered.has(id):
		return false
	_discovered[id] = true
	var entry := find(id)
	var lore := StringName(String(entry.get("lore", "")))
	if not lore.is_empty():
		LoreDatabase.discover(lore)
	Events.town_state_changed.emit()
	return true


static func is_discovered(id: StringName) -> bool:
	return _discovered.has(id)


static func get_discovered_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for id in _discovered:
		result.append(StringName(id))
	return result


static func has_travel_scene(id: StringName) -> bool:
	return not String(find(id).get("scene", "")).is_empty()


static func travel_scene(id: StringName) -> String:
	return String(find(id).get("scene", ""))


static func save_data() -> Dictionary:
	return {"discovered": _discovered.keys()}


static func load_data(data: Dictionary) -> void:
	_discovered.clear()
	for id in data.get("discovered", []):
		var key := StringName(String(id))
		if not find(key).is_empty():
			_discovered[key] = true


static func reset() -> void:
	_discovered.clear()
