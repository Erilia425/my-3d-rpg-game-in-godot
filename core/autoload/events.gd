extends Node
## Central event bus for facts that cross feature boundaries.
##
## Rules (see AGENTS.md section 6):
## - Signals are past tense.
## - Signals never return values.
## - Events announce facts; they are not requests for data.
## - Do not add an event until at least one producer and one consumer exist.
##
## This bus only *declares* signals. Every producer emits them through the
## autoload (`Events.thing.emit()`) from its own script, so Godot's
## "unused_signal" warning is expected here. Suppress it for this block instead
## of adding fake emit calls to a bus that must stay a declaration-only layer.

# warning_ignore_start("unused_signal")

signal game_state_changed(previous_state: int, current_state: int)
signal setting_changed(key: StringName, value: Variant)

## Producer: InteractionComponent. Consumer: HUD.
signal interaction_prompt_changed(text: String)

## Producer: interactable world objects. Consumer: HUD.
signal notification_requested(text: String)

## Producer: Npc.interact. Consumer: DialogueWindow.
signal dialogue_requested(speaker: String, role: String, lines: PackedStringArray)

## Producer: Game when the world clock crosses midnight. Consumer: regrowing
## gather nodes (stumps and ore seams come back while the player plays).
signal day_changed(day: int)

## Emitted by a bed after a deliberate rest. The doorstep story uses it to
## bring Fern back on the following nights.
signal rest_completed()

## Producer: player camera rig. Consumer: debug overlay (and later, HUD).
signal camera_mode_changed(is_first_person: bool)

## Producer: DialogueWindow.close. Consumer: anything waiting for a
## conversation to end (the Spider Mother's waking scene). No arguments: a
## listener only needs to know that the panel is gone.
signal dialogue_closed()

## Producer: anything that writes to `WorldState` (a villager's trust, a quest
## outcome, the town mood, a covered bounty). Consumers: `TownReactions` and the
## HUD's town line, which re-read the record when it changes. No arguments, no
## return value: the record itself is the facts, and an event that carried them
## would tempt a listener to trust the event instead of the record.
signal town_state_changed()

## Producer: SpiderMotherBoss. Consumer: BossBar.
signal boss_engaged(title: String, max_health: float)
signal boss_health_changed(current: float, maximum: float)
## The phase's name ("The Matriarch", "The Mother", "Lirael"), so the bar can
## tell the story of the fight instead of showing a faceless number.
signal boss_phase_changed(title: String)
signal boss_disengaged()

## Producer: BossRewards.complete. Consumer: the HUD's reward summary panel.
## Carries only the two ids; the panel reads the definition itself.
signal boss_rewarded(boss_id: StringName, outcome_id: StringName)

## Producer: PlayerCombat while a heavy strike is charging. Consumer: HUD's
## small charge bar. 0.0 hides the bar; 1.0 is a full charge.
signal charge_changed(fraction: float)

## Producer: PlayerCombat on every swing. Consumer: the first-person held-item
## view, which plays a short swing pose. No gameplay state rides on this event.
signal attack_started()

# warning_ignore_end("unused_signal")
