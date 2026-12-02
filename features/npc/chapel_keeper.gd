class_name ChapelKeeper
extends QuestNpc
## Sister Holloway, with the first story errand bolted on.
##
## She keeps her ordinary `QuestNpc` behaviour — greeting, manner, one-time gift
## — and only steps in while `quest.chapel_bell` is active. The errand starts at
## the notice board, not here, so talking to her before reading the board is
## exactly what it was before this quest existed.
##
## Completion is the one place that sets the three world facts: the bell rings,
## the undercroft door opens, and the silk-candle recipe is learned.

const QUEST := &"quest.chapel_bell"
const BELL_FACT := &"fact.chapel_bell.rings"
const CRYPT_FACT := &"fact.chapel_crypt.open"
const RECIPE_FACT := &"fact.silk_candle.recipe_known"
const THREAD := &"item.hearth_silk_thread"
const THREAD_AMOUNT := 2

const WAITING_LINES := [
	"The bell rope is cut. Two Hearth-Silk Thread would hold it.",
	"The chapel has been quiet since the old sexton died. I have not had the heart to splice it alone.",
]

const TURN_IN_LINES := [
	"Two threads. That is enough to hold a bell.",
	"Listen tonight, Rowan. It will ring for the futures that did arrive.",
]


func interact(interactor: Node) -> void:
	if interactor is Node3D:
		_face(interactor as Node3D)

	if QuestLog.is_active(QUEST):
		var inventory := _inventory_of(interactor)
		if inventory != null and inventory.has_item(THREAD, THREAD_AMOUNT):
			inventory.remove_item(THREAD, THREAD_AMOUNT)
			_complete()
			var turn_in := PackedStringArray(TURN_IN_LINES)
			turn_in.append_array(CharacterKnowledge.take_lines(get_person_id()))
			Events.dialogue_requested.emit(npc_name, role, turn_in)
			return
		var waiting := PackedStringArray(WAITING_LINES)
		waiting.append_array(CharacterKnowledge.take_lines(get_person_id()))
		Events.dialogue_requested.emit(npc_name, role, waiting)
		return

	super.interact(interactor)


## One completion, written once. `WorldState.record_outcome` refuses a second
## write, so a reload cannot pay the rewards again.
func _complete() -> void:
	if not QuestLog.complete(QUEST):
		return
	if not WorldState.record_outcome(QUEST, WorldState.OUTCOME_COMPLETED):
		return

	WorldState.remember(get_person_id(), WorldState.DEED_HELPED, 2)
	WorldState.add_mood(1)
	WorldState.set_fact(BELL_FACT)
	WorldState.set_fact(CRYPT_FACT)
	WorldState.set_fact(RECIPE_FACT)

	Progression.add_xp(20)
	Progression.add_coins(10)
	Events.town_state_changed.emit()
	Events.notification_requested.emit("Quest complete: The Bell Rope")
