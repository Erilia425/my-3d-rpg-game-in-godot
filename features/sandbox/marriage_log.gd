class_name MarriageLog
extends RefCounted
## Marriage, project-local and deliberately small: Rowan may propose to an
## existing named villager he already trusts, at the chapel altar, for a gift of
## coins. The spouse moves into the house and the shared home steadies him
## (+10 max stamina).
##
## The spouse is stored as a `QuestLog` flag per candidate, so no new save block
## is needed. Reset clears only those flags.

const TRUST_REQUIRED := 3
const GIFT_COINS := 50
const CANDIDATES: Array[Dictionary] = [
	{"id": &"npc.elowen_thistle", "name": "Elowen Thistle"},
	{"id": &"npc.corin_vale", "name": "Corin Vale"},
	{"id": &"npc.silas_graye", "name": "Silas Graye"},
	{"id": &"npc.sister_holloway", "name": "Sister Holloway"},
	{"id": &"npc.auntie_bell", "name": "Auntie Bell"},
	{"id": &"npc.thatch", "name": "Thatch"},
]


static func _flag(person_id: StringName) -> StringName:
	return StringName("marriage.spouse.%s" % String(person_id))


static func spouse_id() -> StringName:
	for entry in CANDIDATES:
		if QuestLog.has_flag(_flag(entry["id"])):
			return entry["id"]
	return &""


static func is_married() -> bool:
	return spouse_id() != &""


static func spouse_name() -> String:
	var id := spouse_id()
	for entry in CANDIDATES:
		if entry["id"] == id:
			return String(entry["name"])
	return ""


static func is_eligible(person_id: StringName) -> bool:
	return WorldState.get_trust(person_id) >= TRUST_REQUIRED and not CrimeLog.is_wanted()


## Candidates who would say yes today. Used by the altar and its tests.
static func eligible() -> Array[StringName]:
	var out: Array[StringName] = []
	for entry in CANDIDATES:
		if is_eligible(entry["id"]):
			out.append(entry["id"])
	return out


static func name_for(person_id: StringName) -> String:
	for entry in CANDIDATES:
		if entry["id"] == person_id:
			return String(entry["name"])
	return ""


## Empty string on success, otherwise the reason. The caller re-applies the
## player's progression so the stamina bonus lands immediately.
static func marry(person_id: StringName) -> String:
	if is_married():
		return "You are already married."
	if name_for(person_id).is_empty():
		return "That is not someone the chapel may join you to."
	if WorldState.get_trust(person_id) < TRUST_REQUIRED:
		return "They do not know you well enough to say yes."
	if CrimeLog.is_wanted():
		return "The Keepers will not bless a wanted name."
	if not Progression.spend_coins(GIFT_COINS):
		return "The gift needs %d coins." % GIFT_COINS
	QuestLog.set_flag(_flag(person_id))
	WorldState.add_mood(2)
	return ""


static func reset() -> void:
	for entry in CANDIDATES:
		QuestLog.clear_flag(_flag(entry["id"]))
