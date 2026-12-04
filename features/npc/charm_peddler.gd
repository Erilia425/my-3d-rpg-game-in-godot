class_name CharmPeddler
extends Npc
## Mistress Vell, the charm peddler. She quotes a price that improves with her
## trust, then opens the Charm Table. The negotiation is in the conversation, not
## a separate menu: high trust shaves coins off both applying and removing.
##
## The counter-offer is a **multi-round haggle**: each day she will hear one round
## of haggling per point of trust, up to three. A round knocks one coin off each
## price, and the agreed price survives the conversation because the table is
## re-quoted from the day's rounds every time she is spoken to.

@export var bench: NodePath = NodePath("../CharmTable")

const BASE_APPLY := 5
const BASE_REMOVE := 15
const MAX_ROUNDS := 3


func interact(interactor: Node) -> void:
	var table := get_node_or_null(bench) as EnchantBench
	if table == null:
		super.interact(interactor)
		return

	var table_ref := table
	_quote(table_ref)
	var line := (
		"Mistress Vell: %d coins to charm a piece, %d to take a charm off. "
		+ "The table is set."
	) % [table_ref.apply_cost, table_ref.remove_cost]
	var words := PackedStringArray([line])
	words.append_array(CharacterKnowledge.take_lines(get_person_id()))
	Events.dialogue_requested.emit(npc_name, role, words)

	if Events.has_signal(&"dialogue_closed"):
		await Events.dialogue_closed
	else:
		await get_tree().create_timer(0.6, false).timeout

	if is_instance_valid(table_ref):
		table_ref.interact(interactor)


## The counter-offer is the second verb: right-click her to haggle. Each round is
## one coin off, and she allows one round per trust point (maximum three a day).
func get_secondary_interaction_text() -> String:
	if WorldState.get_trust(_person()) < 1:
		return "Counter-offer her price"
	var left := _rounds_left()
	if left <= 0:
		return ""
	return "Counter-offer (%d left)" % left


func secondary_interact(_interactor: Node) -> bool:
	var table := get_node_or_null(bench) as EnchantBench
	if table == null:
		return false

	var trust := WorldState.get_trust(_person())
	if trust < 1:
		Events.dialogue_requested.emit(
			npc_name, role,
			PackedStringArray([
				"I do not haggle with strangers. Earn a little trust first."
			])
		)
		return true

	if _rounds_left() <= 0:
		Events.dialogue_requested.emit(
			npc_name, role,
			PackedStringArray([
				"That is every coin I will shave today. Come back tomorrow."
			])
		)
		return true

	var round := _rounds_done_today() + 1
	QuestLog.set_flag(_flag(round))
	_quote(table)

	var line := ""
	match round:
		1:
			line = "For you: %d to charm, %d to remove. A coin off, and not a word to the others."
		2:
			line = "Still here? Another coin, then: %d to charm, %d to remove. You are stubborn."
		_:
			line = "Last word: %d to charm, %d to remove. I will not be moved again today."
	Events.dialogue_requested.emit(
		npc_name, role,
		PackedStringArray([
			line % [table.apply_cost, table.remove_cost]
		])
	)
	return true


## Sets the table's prices from trust plus today's completed rounds, so a haggled
## price is still there when the table is opened again later the same day.
func _quote(table: EnchantBench) -> void:
	var trust := clampi(WorldState.get_trust(_person()), 0, MAX_ROUNDS)
	var rounds := _rounds_done_today()
	table.apply_cost = maxi(1, BASE_APPLY - trust - rounds)
	table.remove_cost = maxi(5, BASE_REMOVE - trust * 2 - rounds)
	table.welcome_text = "Mistress Vell: %d coins to charm, %d to remove." % [
		table.apply_cost, table.remove_cost
	]


func _rounds_left() -> int:
	var allowed := clampi(WorldState.get_trust(_person()), 0, MAX_ROUNDS)
	return maxi(0, allowed - _rounds_done_today())


func _rounds_done_today() -> int:
	var done := 0
	for round in range(1, MAX_ROUNDS + 1):
		if QuestLog.has_flag(_flag(round)):
			done += 1
	return done


func _flag(round: int) -> StringName:
	return StringName("haggle.vell.%d.%d" % [WorldClock.get_day(), round])


func _person() -> StringName:
	return StringName("npc.%s" % npc_name.to_snake_case())
