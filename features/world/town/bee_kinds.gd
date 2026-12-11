class_name BeeKinds
extends RefCounted
## The bee kinds named by the lore, as data.
##
## characters.txt calls the hive bees Echobees: "born in darkness, fed not by
## flowers but by memory, emotion, and sorrow" and their sting "transfers
## memory, disease, or revelation-not venom". stories.txt adds the Cosmic Bee,
## an ancient member of the same lineage that follows memory between worlds.
## Ordinary hive honey and the two bee bosses are existing game content.
## Nothing here invents a new species name.

const KINDS: Array[Dictionary] = [
	{
		"id": &"bee.echobee",
		"name": "Echobee",
		"colour": Color(0.62, 0.72, 0.86, 1),
		"stripe": Color(0.2, 0.28, 0.42, 1),
		"note": "Fed by memory and sorrow; its hum keeps the sleeping thing below from waking.",
	},
	{
		"id": &"bee.honeybee",
		"name": "Hollow Honeybee",
		"colour": Color(0.95, 0.72, 0.18, 1),
		"stripe": Color(0.12, 0.09, 0.06, 1),
		"note": "Carries pollen flower to hive and makes the honey the Ledger trades in.",
	},
	{
		"id": &"bee.cosmic",
		"name": "Cosmic Bee",
		"colour": Color(0.78, 0.62, 0.92, 1),
		"stripe": Color(0.32, 0.18, 0.46, 1),
		"note": "An ancient relative that follows the movement of memory between worlds.",
	},
]


static func all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kind in KINDS:
		out.append((kind as Dictionary).duplicate())
	return out


static func count() -> int:
	return KINDS.size()


static func get_kind(index: int) -> Dictionary:
	if KINDS.is_empty():
		return {}
	return (KINDS[positive_modulo(index, KINDS.size())] as Dictionary).duplicate()


static func find(id: StringName) -> Dictionary:
	for kind in KINDS:
		if StringName(kind["id"]) == id:
			return (kind as Dictionary).duplicate()
	return {}


static func positive_modulo(value: int, divisor: int) -> int:
	if divisor <= 0:
		return 0
	return wrapi(value, 0, divisor)
