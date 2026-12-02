class_name QuestNpc
extends Npc
## A villager who can also give and finish a quest.
##
## Everything about the look, schedule, and walking comes from `Npc`; this class
## only changes what happens when you talk. Progress lives in `QuestLog`, items
## live in the player's `InventoryComponent`, and this node is the bridge
## between them. See AGENTS.md sections 4.6 and 6.

@export_group("Quest")
## Quest offered on the first conversation. Empty for a plain villager.
@export var offers_quest: StringName = &""
## Optional item handed over when the quest starts (Rowan's ledger page).
@export var offer_gift_item: StringName = &""
@export var offer_gift_amount: int = 1
## Item the quest asks for. Empty means the quest is finished elsewhere, for
## example by reading something in the world.
@export var deliver_item: StringName = &""
@export var deliver_amount: int = 1
## Item handed over when the delivery is accepted.
@export var reward_item: StringName = &""
@export var reward_amount: int = 1
## Second item handed over at turn-in, for rewards that are not the quest's
## headline item (Auntie Bell's key). Granted once, with the main reward.
@export var extra_reward_item: StringName = &""
@export var extra_reward_amount: int = 1
## Extra rewards granted the first time the quest is completed. Favor raises
## this villager's market discount; XP raises the player's level.
@export var reward_favor: int = 0
@export var reward_xp: int = 0
@export var reward_coins: int = 0
## Lore discovery unlocked the first time the quest is completed. Empty means
## the quest reveals no discovery.
@export var unlock_discovery: StringName = &""

## Lines used when the quest is first offered (falls back to `greeting_lines`).
@export_multiline var offer_lines: PackedStringArray = PackedStringArray()
## Lines used while the quest is still waiting for its item.
@export_multiline var waiting_lines: PackedStringArray = PackedStringArray()
## Lines used at the moment the quest is turned in.
@export_multiline var turn_in_lines: PackedStringArray = PackedStringArray()

@export_group("Manner")
## What this villager says when they think well of you. Shown instead of the
## plain greeting once trust reaches `trust_high_at`, so a village that remembers
## help sounds different from one that does not. Empty means "keep the ordinary
## greeting", which is what every villager did before this existed.
@export_multiline var trust_high_lines: PackedStringArray = PackedStringArray()
## What they say when they do not. Shown at or below `trust_low_at`.
@export_multiline var trust_low_lines: PackedStringArray = PackedStringArray()
## Trust at which `trust_high_lines` takes over. Two kindnesses, by default.
@export var trust_high_at: int = 2
## Trust at which `trust_low_lines` takes over.
@export var trust_low_at: int = -1
## Trust earned when this villager's quest is turned in. Recorded in
## `WorldState` by the stable person id `npc.<name>`, the same id the market
## favor already uses.
@export var trust_on_complete: int = 1
## How much the whole town's mood moves when the quest is turned in. Kept small:
## one villager's errand should be felt, not swing the village.
@export var mood_on_complete: int = 1

@export_group("Refusal")
## Lets the player say no to this villager's quest. While the quest is in
## progress, looking at the villager offers a second verb on the `block` action
## (right mouse), so a refusal is a choice rather than a thing that happens by
## walking away. Empty means the errand can only be completed, exactly as before.
@export var allows_refusal: bool = false
## What they say when the errand is refused.
@export_multiline var refuse_lines: PackedStringArray = PackedStringArray()
## What they say on every later visit. Done errands keep their turn-in line;
## a refused one keeps its answer, so the villager does not ask again.
@export_multiline var refused_after_lines: PackedStringArray = PackedStringArray()
## Trust lost when the errand is refused. Negative, because being told no is not
## a favour. Recorded once, inside the refusal, so it can never be paid twice.
@export var trust_on_refuse: int = -2
## How much the whole town's mood moves when an errand is refused here.
@export var mood_on_refuse: int = -1

@export_group("One-time gift")
## Item handed over once, the first time a plain villager is spoken to. Set on
## villagers with no quest; quest-bearing villagers use `offer_gift_item`.
@export var gift_item: StringName = &""
@export var gift_amount: int = 1
## Save flag that remembers the gift was given. Leave empty to derive one from
## `npc_name`, which is stable for a placed villager.
@export var gift_flag: StringName = &""
## What the villager says as they hand the gift over.
@export_multiline var gift_lines: PackedStringArray = PackedStringArray()
## What they say on every later visit.
@export_multiline var gift_after_lines: PackedStringArray = PackedStringArray()


func interact(interactor: Node) -> void:
	if interactor is Node3D:
		_face(interactor as Node3D)

	var inventory := _inventory_of(interactor)
	var lines := _respond(inventory)
	lines.append_array(CharacterKnowledge.take_lines(get_person_id()))
	if lines.is_empty():
		return

	Events.dialogue_requested.emit(npc_name, role, lines)


## Chooses the right conversation for the current quest state, applying item
## changes as a side effect. Order matters: turn-in, then waiting, then offer,
## then ordinary greeting.
func _respond(inventory: InventoryComponent) -> PackedStringArray:
	if offers_quest.is_empty():
		return _respond_without_quest(inventory)

	# 0. The player already said no. A refusal is remembered in `WorldState`, so
	# the errand is never offered a second time; only the manner changes.
	if WorldState.is_outcome(offers_quest, WorldState.OUTCOME_REFUSED):
		return _lines_or(refused_after_lines, _greeting_lines())

	# 1. The player brought what was asked for.
	if not deliver_item.is_empty() and QuestLog.is_active(offers_quest):
		if inventory != null and inventory.has_item(deliver_item, deliver_amount):
			inventory.remove_item(deliver_item, deliver_amount)

			if QuestLog.complete(offers_quest):
				_announce_complete()
				_give(inventory, reward_item, reward_amount)
				_give(inventory, extra_reward_item, extra_reward_amount)
				_award_bonus_rewards()
				_record_completion()
			return _lines_or(turn_in_lines, greeting_lines)

		# 2. Still waiting on the item.
		return _lines_or(waiting_lines, greeting_lines)

	# 3. First conversation: start the quest, and hand over any gift with it.
	if not QuestLog.is_active(offers_quest) and not QuestLog.is_completed(offers_quest):
		if not _give(inventory, offer_gift_item, offer_gift_amount):
			# No room for the gift, so the quest waits rather than losing it.
			return _lines_or(waiting_lines, greeting_lines)

		if QuestLog.start(offers_quest):
			Events.notification_requested.emit(
				"Quest started: %s" % QuestLog.get_title(offers_quest)
			)
			return _lines_or(offer_lines, greeting_lines)

	# 4. Nothing quest-shaped to say.
	return _greeting_lines()


## Conversation for a villager who never offers a quest. The only side effect is
## the optional one-time gift, which is remembered in `QuestLog` flags so it can
## never be collected twice, even across saves.
func _respond_without_quest(inventory: InventoryComponent) -> PackedStringArray:
	if gift_item.is_empty() or gift_amount <= 0:
		return _greeting_lines()

	var flag := _gift_flag()
	if QuestLog.has_flag(flag):
		return _lines_or(gift_after_lines, greeting_lines)

	if not _give(inventory, gift_item, gift_amount):
		# No room for the gift: do not mark it given, so it can be collected later.
		return _lines_or(gift_after_lines, greeting_lines)

	QuestLog.set_flag(flag)
	return _lines_or(gift_lines, greeting_lines)


func _gift_flag() -> StringName:
	if not gift_flag.is_empty():
		return gift_flag
	return StringName("gift.%s" % npc_name.to_snake_case())


# --- what the village remembers ---------------------------------------------


## Stable id this villager is remembered by. It is the same `npc.<name>` id the
## market's favor discount already uses, so trust and price describe one person.
func get_person_id() -> StringName:
	return StringName("npc.%s" % npc_name.to_snake_case())


## The ordinary greeting, coloured by what the town remembers. High trust first,
## then low, then the plain line, so a villager with no manner lines written
## behaves exactly as they did before `WorldState` existed.
func _greeting_lines() -> PackedStringArray:
	var trust := WorldState.get_trust(get_person_id())
	if trust >= trust_high_at and not trust_high_lines.is_empty():
		return trust_high_lines
	if trust <= trust_low_at and not trust_low_lines.is_empty():
		return trust_low_lines
	return greeting_lines


## Records that this villager's quest was finished: the outcome (so the town can
## later ask "was it done?"), trust in this villager, and a small lift in the
## town's mood. Called only from the branch that already proved
## `QuestLog.complete()` returned true, so nothing here can pay twice.
func _record_completion() -> void:
	if not offers_quest.is_empty():
		WorldState.record_outcome(offers_quest, WorldState.OUTCOME_COMPLETED)
	if trust_on_complete != 0:
		WorldState.remember(get_person_id(), WorldState.DEED_HELPED, trust_on_complete)
	if mood_on_complete != 0:
		WorldState.add_mood(mood_on_complete)
	Events.town_state_changed.emit()


# --- refusing an errand -----------------------------------------------------


## True while this villager has an errand to refuse: the quest exists, it was
## accepted, and it has not already ended. A refusal is offered only to a player
## who is actually carrying the request, never before it is made.
func can_refuse() -> bool:
	if not allows_refusal or offers_quest.is_empty():
		return false
	return QuestLog.is_active(offers_quest)


## The second verb shown beside "Talk". Empty when there is nothing to refuse,
## which is what keeps every other villager one-verb.
func get_secondary_interaction_text() -> String:
	if not can_refuse():
		return ""
	return "Refuse the errand"


## Called by `InteractionComponent` when the player presses the second verb
## (`block`, right mouse) while looking at this villager. Returns true when a
## refusal actually happened, so the caller can consume the input.
##
## The quest leaves the journal, the record keeps the word `refused`, and this
## villager remembers being told no. Nothing is paid or taken: a refusal is the
## absence of an errand, not a failed one.
func secondary_interact(interactor: Node) -> bool:
	if not can_refuse():
		return false
	if interactor is Node3D:
		_face(interactor as Node3D)

	if not QuestLog.abandon(offers_quest):
		return false

	WorldState.record_outcome(offers_quest, WorldState.OUTCOME_REFUSED)
	WorldState.remember(get_person_id(), WorldState.DEED_REFUSED, trust_on_refuse)
	if mood_on_refuse != 0:
		WorldState.add_mood(mood_on_refuse)
	Events.town_state_changed.emit()
	Events.notification_requested.emit(
		"Quest refused: %s" % QuestLog.get_title(offers_quest)
	)
	Events.dialogue_requested.emit(
		npc_name, role, _lines_or(refuse_lines, _greeting_lines())
	)
	return true


func _lines_or(lines: PackedStringArray, fallback: PackedStringArray) -> PackedStringArray:
	return lines if not lines.is_empty() else fallback


## Hands `amount` of `id` to the inventory. Returns false only when an item was
## requested but could not be added, so callers can avoid losing it.
func _give(inventory: InventoryComponent, id: StringName, amount: int) -> bool:
	if id == &"" or amount <= 0:
		return true
	if inventory == null:
		return false

	var data := ItemDatabase.get_item(id)
	if data == null:
		push_warning("QuestNpc '%s' refers to unknown item %s" % [npc_name, id])
		return true

	var granted := inventory.add_item(data, amount)
	if granted <= 0:
		Events.notification_requested.emit("Your inventory is full")
		return false

	Events.notification_requested.emit("%s acquired" % data.display_name)
	return true


## Grants the optional favor, XP, and coin rewards exactly once, at turn-in.
## Only called after `QuestLog.complete()` returns true, so a quest can never pay
## out twice.
func _award_bonus_rewards() -> void:
	if reward_favor > 0:
		Progression.add_favor(StringName("npc.%s" % npc_name.to_snake_case()), reward_favor)
	if reward_xp > 0:
		Progression.add_xp(reward_xp)
	if reward_coins > 0:
		Progression.add_coins(reward_coins)
		Events.notification_requested.emit("%d coins received" % reward_coins)


func _announce_complete() -> void:
	Events.notification_requested.emit(
		"Quest complete: %s" % QuestLog.get_title(offers_quest)
	)

	if unlock_discovery.is_empty():
		return
	if DiscoveryLog.unlock(unlock_discovery):
		Events.notification_requested.emit(
			"Discovery: %s" % DiscoveryLog.get_title(unlock_discovery)
		)


## The player owns the inventory; the villager never reaches into player nodes
## directly, it asks for the component through the player's public API.
func _inventory_of(interactor: Node) -> InventoryComponent:
	if interactor == null:
		return null
	if interactor.has_method("get_inventory_component"):
		return interactor.call("get_inventory_component") as InventoryComponent
	return interactor.get_node_or_null("InventoryComponent") as InventoryComponent
