class_name CelestialBodies
extends RefCounted
## The lights and planets above Mycelgrove Hollow, and what the village says
## about them.
##
## A static service like `SkyDirector` (no autoload). The sky shader draws the
## bodies from `day` and `hour`; this service keeps the names and the written
## lore in one place so dialogue, Field Notes or a star chart can read them
## without copying the text. Nothing here is saved - the calendar already is.

const BODIES: Array[Dictionary] = [
	{
		"id": &"sun",
		"name": "The Sun",
		"kind": "star",
		"lore": (
			"Ordinary daylight. The Hollow counts its hours by the Sun, "
			+ "and the village's schedules follow it without question."
		),
	},
	{
		"id": &"moon",
		"name": "The Moon",
		"kind": "moon",
		"lore": (
			"The Moon is noticeably irregular - sometimes double, sometimes pale "
			+ "green, sometimes shadowed. It affects Bone-Silk and the memory-heavy "
			+ "honey rituals."
		),
	},
	{
		"id": &"vermis",
		"name": "Vermis",
		"kind": "planet",
		"lore": (
			"Red-orange, glowing with a slow heartbeat pulse. It appears closer "
			+ "than it should; some villagers swear they can feel its heat on their "
			+ "skin. The Threadkeepers whisper that Vermis is impatient, and that "
			+ "its position affects silk tightness."
		),
	},
	{
		"id": &"glissen",
		"name": "Glissen",
		"kind": "planet",
		"lore": (
			"Bright white-gold, often mistaken for a star. It reflects the Hollow's "
			+ "honey hives faintly, shimmering over rooftops. Children like Fern "
			+ "sometimes see tiny bees orbiting it."
		),
	},
	{
		"id": &"shroud",
		"name": "Shroud",
		"kind": "planet",
		"lore": (
			"Large, faintly blue-grey, ringed by thin spectral dust. It moves slowly, "
			+ "but a careful observer sees the rings shift each week. Elders say its "
			+ "moons echo minor debts left unpaid, and that it hums softly to the Ledger."
		),
	},
	{
		"id": &"ebonlight",
		"name": "Ebonlight",
		"kind": "planet",
		"lore": (
			"Dim, with erratic flashes along its rings, and often hidden behind the "
			+ "clouds or Wyrdwood fog. It marks the Imbalance Years, when honey or "
			+ "silk circulation falters."
		),
	},
	{
		"id": &"fallow_twin",
		"name": "Fallow Twin",
		"kind": "planet",
		"lore": (
			"A faint silver point near the horizon at dawn and dusk. Children "
			+ "sometimes mistake its reflection in puddles for a portal."
		),
	},
]

const SKY_NOTES: Array[Dictionary] = [
	{
		"id": &"unstable_stars",
		"text": (
			"Stars are less stable here. Constellations occasionally shift "
			+ "overnight, as if the forest nudged the cosmos."
		),
	},
	{
		"id": &"absence",
		"text": (
			"The Guest sometimes hides in starlight. When a planet is obscured "
			+ "by mist, villagers feel a sudden absence - a tiny echo of missing debts."
		),
	},
	{
		"id": &"lunar_influence",
		"text": (
			"The irregular Moon sways Bone-Silk and memory-heavy honey rituals."
		),
	},
]


static func get_bodies() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in BODIES:
		result.append(entry.duplicate(true))
	return result


static func get_body(id: StringName) -> Dictionary:
	for entry in BODIES:
		if entry.get("id", &"") == id:
			return entry.duplicate(true)
	return {}


static func get_notes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in SKY_NOTES:
		result.append(entry.duplicate(true))
	return result


## The Moon's visible oddity for a given day. Matches the sky shader's rule.
static func moon_variant(day: int) -> String:
	match posmod(day, 6):
		3:
			return "double"
		4:
			return "pale green"
		5:
			return "shadowed"
		_:
			return "ordinary"


static func constellations_shift(day: int) -> bool:
	return posmod(day, 3) == 0


static func is_imbalance_night(day: int) -> bool:
	return posmod(day, 11) == 0
