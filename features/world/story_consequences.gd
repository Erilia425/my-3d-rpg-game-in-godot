class_name StoryConsequences
extends RefCounted
## Reputation and its authored consequences.
##
## A dialogue choice is recorded through `WorldState`, which already saves
## trust, mood and counters. This service adds only the *meaning*: who bakes
## the pie, when the village turns cold, and when a bad reputation brings
## something out of the mist. There is no separate save block and no signal of
## its own beyond the existing `town_state_changed`.

const GOOD_CHOICES := &"story.good_choices"
const BAD_CHOICES := &"story.bad_choices"

const MISHAP_LINE := (
	"Someone has been telling the mist your name. It was not a kind story."
)


## Applies one good or bad answer and returns the new trust with that person.
static func apply_choice(person: StringName, choice_id: StringName, good: bool) -> int:
	var deed: StringName = &"helped" if good else &"refused"
	var delta := 2 if good else -2
	var trust := WorldState.remember(person, deed, delta)
	WorldState.add_mood(1 if good else -1)
	WorldState.add_counter(GOOD_CHOICES if good else BAD_CHOICES, 1)
	if not choice_id.is_empty():
		WorldState.set_fact(StringName("choice.%s" % String(choice_id)), good)
	if good:
		Ledger.relieve_imbalance(3.0)
		WorldState.set_fact(&"story.pie.baker.fern", true)
	else:
		WorldState.set_fact(&"story.pie.baker.bell", true)
	Events.town_state_changed.emit()
	return trust


static func get_good() -> int:
	return WorldState.get_counter(GOOD_CHOICES)


static func get_bad() -> int:
	return WorldState.get_counter(BAD_CHOICES)


## Fern bakes while the village is still kind to her; Bell takes over when it
## is not. The note on the kitchen table explains the difference.
static func get_pie_baker() -> StringName:
	return &"bell" if get_bad() > get_good() else &"fern"


static func is_pie_safe() -> bool:
	return get_pie_baker() == &"fern"


## A delayed consequence, not an instant punishment: enough bad answers turn
## the mood sour and make something in the mist start paying attention.
static func mishap_due() -> bool:
	return get_bad() >= 2 and WorldState.get_mood() <= -2
