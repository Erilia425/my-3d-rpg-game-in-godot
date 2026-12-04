class_name WorldState
extends RefCounted
## The town's memory: what the player did, refused, and never came back for.
##
## A static service like `QuestLog`, `Ledger`, `BossRewards` and `WorldMap`: the
## project keeps its six approved autoloads, and there is exactly one world state
## per running game. `Game` and `SaveManager` carry it inside the save's `world`
## block under the key `state`, and `Game.new_game()` clears it.
##
## ## Why this exists
##
## The other services each remember one kind of thing: quests in progress
## (`QuestLog`), lore seen (`DiscoveryLog`), imbalance (`Ledger`), boss endings
## (`BossRewards`). None of them can answer "did the player *refuse*, or were they
## simply never asked?" That difference is the whole point of a town that
## reacts, so it gets one place of its own.
##
## ## The three memories
##
## 1. **Immediate** — an outcome recorded the moment it happens
##    (`record_outcome`). A door is unlocked, a villager stops trusting you.
## 2. **Quest** — the same record read later by a quest that asks "was she
##    spared?" or "was the bed planted?". Nothing has to be paid twice.
## 3. **World** — facts and counters that outlive every single quest
##    (`set_fact`, `add_counter`, `add_mood`), so the village can remember
##    something no quest ever mentioned.
##
## ## Record the outcome, derive the reaction
##
## This follows `BossRewards` deliberately. The *outcome* is the fact; the
## reward, the dialogue, the prop that appears and the recipe that unlocks are
## all read back from that fact. That makes "a reload cannot pay twice" true by
## construction rather than by careful bookkeeping, and it lets content be added
## later without editing the save format.
##
## ## What this service must never do
##
## It stores no scene references, emits no signals and pays nothing out. It is a
## notebook, not a director: gameplay code decides what a fact means, then asks
## this service whether it is already known. `record_outcome()` returns `true`
## only the first time, which is how a caller gates a one-time payout.

# --- quest outcomes --------------------------------------------------------

## The quest was finished the way it was asked for.
const OUTCOME_COMPLETED := &"completed"
## The quest was attempted and went wrong (a deadline passed, the thing broke).
const OUTCOME_FAILED := &"failed"
## The quest was accepted and then quietly not done. Not the same as failed:
## a failed quest is a story beat, an ignored one is an absence.
const OUTCOME_IGNORED := &"ignored"
## The player said no when they were asked. The village remembers being told.
const OUTCOME_REFUSED := &"refused"
## The player gave up on purpose and said so.
const OUTCOME_ABANDONED := &"abandoned"

const OUTCOMES: Dictionary = {
	OUTCOME_COMPLETED: "completed",
	OUTCOME_FAILED: "failed",
	OUTCOME_IGNORED: "ignored",
	OUTCOME_REFUSED: "refused",
	OUTCOME_ABANDONED: "abandoned",
	## Investigations can end in a specific recorded reading rather than a plain
	## completion. The First Child's reading deliberately leaves a question open.
	&"protocol_read": "protocol_read",
}

## Boss endings are their own small vocabulary, stored in the same record.
##
## A boss cannot be "ignored" or "abandoned"; it can be slain, spared, released
## or restored. Keeping the verbs separate means the five quest outcomes stay a
## story vocabulary rather than growing a sixth word that only one fight uses,
## while `BossRewards` still writes through this one record (save version 2).
const BOSS_OUTCOMES: Dictionary = {
	&"slain": "slain",
	&"spared": "spared",
	&"released": "released",
	&"restored": "restored",
}

# --- deeds -----------------------------------------------------------------
#
# A deed is the short verb a villager remembers. Keeping them as constants stops
# "helped" and "help" from becoming two different facts in two different scripts.

const DEED_HELPED := &"helped"
const DEED_REFUSED := &"refused"
const DEED_LIED := &"lied"
const DEED_STOLE := &"stole"
const DEED_NEGLECTED := &"neglected"
const DEED_RETURNED := &"returned"

# --- limits ----------------------------------------------------------------

## A villager's trust runs from distrust to deep trust. Whole numbers, because a
## player should feel a change of manner rather than read a hidden meter.
const TRUST_MIN := -5
const TRUST_MAX := 5
## The town's mood is a counter with a floor and a ceiling, so a hundred small
## kindnesses cannot make the HUD's word drift into nonsense.
const MOOD_MIN := -20
const MOOD_MAX := 20
## Counter id of the town-wide mood. Not a constant id anywhere else: helpers
## below are the supported way in and out.
const MOOD_COUNTER := &"town.mood"

# --- state -----------------------------------------------------------------

## Quest id -> outcome id. One outcome per quest, written once.
static var _outcomes: Dictionary = {}
## Fact id -> bool. An *absent* fact means "nobody has ever said", which is
## different from a stored `false` ("the player was told and said no").
static var _facts: Dictionary = {}
## Counter id -> whole number. Small tallies: how many times, how many days.
static var _counters: Dictionary = {}
## Person id -> `{"trust": int, "deed": StringName, "deeds": int}`.
static var _people: Dictionary = {}


static func reset() -> void:
	_outcomes.clear()
	_facts.clear()
	_counters.clear()
	_people.clear()


# --- quest outcomes --------------------------------------------------------


## Records how a quest ended. Returns `true` only the first time, so a caller can
## gate a reward on the return value exactly like `BossRewards.complete()`.
##
## A second, different outcome for the same quest is refused rather than
## overwritten: a quest that has already been refused cannot later be "failed"
## by a script that runs on a timer, because the village already has its answer.
static func record_outcome(quest_id: StringName, outcome_id: StringName) -> bool:
	if quest_id == &"" or outcome_id == &"":
		return false
	if not is_known_outcome(outcome_id):
		push_warning("WorldState: unknown outcome %s for %s" % [outcome_id, quest_id])
		return false
	if _outcomes.has(quest_id):
		return false

	_outcomes[quest_id] = outcome_id
	return true


## True when this is a word the record accepts, from either vocabulary: a quest
## outcome or a boss ending. Content should still ask `OUTCOMES` when it means
## "how did a quest end", so a boss ending is never offered as a quest choice.
static func is_known_outcome(outcome_id: StringName) -> bool:
	return OUTCOMES.has(outcome_id) or BOSS_OUTCOMES.has(outcome_id)


static func has_outcome(quest_id: StringName) -> bool:
	return _outcomes.has(quest_id)


## Forgets one quest's outcome, returning it to "not ended yet". Used by
## `BossRewards.reset()` (so its existing tests keep their meaning) and by the
## F4 cheat console. Content should normally record an outcome, never erase one.
static func clear_outcome(quest_id: StringName) -> void:
	_outcomes.erase(quest_id)


## The recorded outcome, or `&""` when the quest has not ended yet.
static func get_outcome(quest_id: StringName) -> StringName:
	return StringName(_outcomes.get(quest_id, &""))


## Convenience for the common question: "did this quest end *this* way?"
static func is_outcome(quest_id: StringName, outcome_id: StringName) -> bool:
	return get_outcome(quest_id) == outcome_id


## Quest id -> outcome id, as a copy so a reader cannot edit the record.
static func get_outcomes() -> Dictionary:
	return _outcomes.duplicate()


## True when any quest of this id list ended with this outcome. Handy for
## "has the player ever ignored a request?" style writing without four `or`s.
static func any_outcome(quest_ids: Array, outcome_id: StringName) -> bool:
	for quest_id: Variant in quest_ids:
		if is_outcome(StringName(quest_id), outcome_id):
			return true
	return false


# --- facts -----------------------------------------------------------------


## Stores a fact. Unlike `QuestLog.set_flag()` this records `false` explicitly,
## so "told and refused" survives a save while "never asked" stays absent.
static func set_fact(fact_id: StringName, value: bool = true) -> void:
	if fact_id == &"":
		return
	_facts[fact_id] = value


## Reads a fact. `fallback` is returned when nobody has ever set it.
static func get_fact(fact_id: StringName, fallback: bool = false) -> bool:
	if not _facts.has(fact_id):
		return fallback
	return bool(_facts[fact_id])


static func has_fact(fact_id: StringName) -> bool:
	return _facts.has(fact_id)


## Forgets a fact entirely, returning it to "never asked". Used by tests and by
## a new game; content should normally set a fact rather than erase it.
static func clear_fact(fact_id: StringName) -> void:
	_facts.erase(fact_id)


# --- counters --------------------------------------------------------------


## Adds to a whole-number tally and returns the new total. Negative amounts are
## allowed, because a counter like `days_untended` counts down as well as up.
static func add_counter(counter_id: StringName, amount: int = 1) -> int:
	if counter_id == &"" or amount == 0:
		return get_counter(counter_id)
	var total := int(_counters.get(counter_id, 0)) + amount
	_counters[counter_id] = total
	return total


static func set_counter(counter_id: StringName, value: int) -> void:
	if counter_id == &"":
		return
	_counters[counter_id] = value


static func get_counter(counter_id: StringName) -> int:
	return int(_counters.get(counter_id, 0))


# --- people ----------------------------------------------------------------


## Remembers what one villager thinks happened and why. `delta` moves their
## trust (positive for kindness, negative for harm) and `deed` is the word they
## would use if asked. Returns the villager's new trust.
##
## Repeated calls accumulate, so nine small kindnesses do read differently from
## one. The trust is clamped, so the scale stays imaginable.
static func remember(person_id: StringName, deed: StringName, delta: int = 0) -> int:
	if person_id == &"":
		return 0

	var entry: Dictionary = _people.get(person_id, {})
	var trust := clampi(int(entry.get("trust", 0)) + delta, TRUST_MIN, TRUST_MAX)
	entry["trust"] = trust
	if not deed.is_empty():
		entry["deed"] = deed
	entry["deeds"] = int(entry.get("deeds", 0)) + 1
	_people[person_id] = entry
	return trust


static func get_trust(person_id: StringName) -> int:
	var entry: Dictionary = _people.get(person_id, {})
	return int(entry.get("trust", 0))


## The last deed this villager remembers, or `&""` when they remember nothing.
static func get_last_deed(person_id: StringName) -> StringName:
	var entry: Dictionary = _people.get(person_id, {})
	return StringName(entry.get("deed", &""))


static func get_deed_count(person_id: StringName) -> int:
	var entry: Dictionary = _people.get(person_id, {})
	return int(entry.get("deeds", 0))


## True when this villager remembers this specific deed as their latest one.
static func remembers(person_id: StringName, deed: StringName) -> bool:
	return get_last_deed(person_id) == deed


## The word a villager's manner would use, so dialogue can pick a tone without
## inventing its own thresholds.
static func get_trust_word(person_id: StringName) -> String:
	var trust := get_trust(person_id)
	if trust >= 4:
		return "Devoted"
	if trust >= 2:
		return "Warm"
	if trust <= -4:
		return "Cold"
	if trust <= -2:
		return "Wary"
	return "Neutral"


## Every villager this town remembers, in the order they were first remembered.
## Each entry is `{"id": StringName, "trust": int, "deed": StringName,
## "deeds": int}`, and each is a fresh dictionary, so a reader (Field Notes, a
## debug panel) can print the record without being able to edit it.
static func get_people() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: Variant in _people.keys():
		var entry: Dictionary = _people[key]
		out.append({
			"id": StringName(key),
			"trust": int(entry.get("trust", 0)),
			"deed": StringName(entry.get("deed", &"")),
			"deeds": int(entry.get("deeds", 0)),
		})
	return out


## Villagers whose trust is at or above `minimum`, in insertion order. Useful
## for "who would still speak to you" checks.
static func get_people_trusting(minimum: int = 2) -> Array[StringName]:
	var ids: Array[StringName] = []
	for key: Variant in _people.keys():
		var person_id := StringName(key)
		if get_trust(person_id) >= minimum:
			ids.append(person_id)
	return ids


# --- town mood -------------------------------------------------------------


## Moves the whole town's mood. Separate from per-person trust: a villager can
## like you while the village as a whole is uneasy.
static func add_mood(delta: int) -> int:
	if delta == 0:
		return get_mood()
	var total := clampi(get_mood() + delta, MOOD_MIN, MOOD_MAX)
	set_counter(MOOD_COUNTER, total)
	return total


static func get_mood() -> int:
	return get_counter(MOOD_COUNTER)


## One word for the town's mood, for a HUD line or a debug overlay.
static func get_mood_word() -> String:
	var mood := get_mood()
	if mood >= 10:
		return "Flourishing"
	if mood >= 3:
		return "Easy"
	if mood <= -10:
		return "Grieving"
	if mood <= -3:
		return "Uneasy"
	return "Quiet"


# --- persistence -----------------------------------------------------------


## JSON turns `StringName` keys into strings, so every key is written as a
## `String` and rebuilt on load. Values keep their own type.
static func save_data() -> Dictionary:
	return {
		"outcomes": _string_keys(_outcomes),
		"facts": _string_keys(_facts),
		"counters": _string_keys(_counters),
		"people": _string_keys(_people),
	}


## Restores the record, ignoring unknown or malformed entries instead of
## failing, like every other save reader in the project.
static func load_data(data: Dictionary) -> void:
	reset()

	var outcomes: Variant = data.get("outcomes", {})
	if outcomes is Dictionary:
		for key: Variant in (outcomes as Dictionary).keys():
			var quest_id := StringName(key)
			var outcome_id := StringName((outcomes as Dictionary)[key])
			if quest_id.is_empty() or not is_known_outcome(outcome_id):
				continue
			_outcomes[quest_id] = outcome_id

	var facts: Variant = data.get("facts", {})
	if facts is Dictionary:
		for key: Variant in (facts as Dictionary).keys():
			var fact_id := StringName(key)
			if fact_id.is_empty():
				continue
			_facts[fact_id] = bool((facts as Dictionary)[key])

	var counters: Variant = data.get("counters", {})
	if counters is Dictionary:
		for key: Variant in (counters as Dictionary).keys():
			var counter_id := StringName(key)
			if counter_id.is_empty():
				continue
			_counters[counter_id] = int((counters as Dictionary)[key])

	var people: Variant = data.get("people", {})
	if people is Dictionary:
		for key: Variant in (people as Dictionary).keys():
			var person_id := StringName(key)
			var raw: Variant = (people as Dictionary)[key]
			if person_id.is_empty() or not (raw is Dictionary):
				continue
			var entry: Dictionary = raw
			var trust := clampi(int(entry.get("trust", 0)), TRUST_MIN, TRUST_MAX)
			_people[person_id] = {
				"trust": trust,
				"deed": StringName(entry.get("deed", &"")),
				"deeds": maxi(0, int(entry.get("deeds", 0))),
			}


## String-keyed copy of one stored dictionary, one level deep. Nested people
## entries are already plain `String` -> `Variant` dictionaries.
static func _string_keys(source: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in source.keys():
		var value: Variant = source[key]
		if value is Dictionary:
			out[String(key)] = _string_keys(value as Dictionary)
		else:
			out[String(key)] = value
	return out
