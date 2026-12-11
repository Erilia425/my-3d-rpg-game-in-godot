class_name Whisperwings
extends RefCounted
## The named Whisperwing family from characters.txt. They are ledger-spirits
## and forest familiars that only children and False Children clearly see;
## adults usually take them for leaves or shadows. No new names are invented.

const FAMILY: Array[Dictionary] = [
	{
		"id": &"whisperwing.amberglint", "name": "Amberglint",
		"colour": Color(0.98, 0.72, 0.3, 1),
		"role": "Ledger Guidance",
		"note": "Warm amber with honeycomb veins. Leads a child back from an unbalanced exchange; leaves sweet memory-dust.",
	},
	{
		"id": &"whisperwing.moonveil", "name": "Moonveil",
		"colour": Color(0.78, 0.82, 0.88, 1),
		"role": "Memory Marking",
		"note": "Pearlescent grey with star-like specks. Marks forgotten debts; only fully visible in moonlight.",
	},
	{
		"id": &"whisperwing.violetthread", "name": "Violetthread",
		"colour": Color(0.52, 0.32, 0.66, 1),
		"role": "Warning and Camouflage",
		"note": "Deep violet with a web pattern. Summons spore-dust to hide a child from the Guest or forest predators.",
	},
	{
		"id": &"whisperwing.silverwhisper", "name": "Silverwhisper",
		"colour": Color(0.82, 0.86, 0.9, 1),
		"role": "Emotional Reflection",
		"note": "Silver with faint spirals. Its wings shimmer to show calm, imbalance or danger near.",
	},
	{
		"id": &"whisperwing.honeytrace", "name": "Honeytrace",
		"colour": Color(0.96, 0.82, 0.38, 1),
		"role": "Trail Marker",
		"note": "Golden with pollen motes. Leaves a faint luminescent trail to safe paths or hidden honey-silk stores.",
	},
	{
		"id": &"whisperwing.shadowthread", "name": "Shadowthread",
		"colour": Color(0.34, 0.3, 0.42, 1),
		"role": "Stealth and Misrecognition",
		"note": "Black and translucent with webbing. Lets the forest misrecognise a child in dangerous places.",
	},
	{
		"id": &"whisperwing.glimmerpin", "name": "Glimmerpin",
		"colour": Color(0.96, 0.6, 0.5, 1),
		"role": "Playful Ledger Checker",
		"note": "Pinkish-orange with a soft sheen. Tests a child's memory of the small rules with harmless tricks.",
	},
]


static func all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for member in FAMILY:
		out.append((member as Dictionary).duplicate())
	return out


static func count() -> int:
	return FAMILY.size()


static func get_member(index: int) -> Dictionary:
	if FAMILY.is_empty():
		return {}
	return (FAMILY[wrapi(index, 0, FAMILY.size())] as Dictionary).duplicate()
