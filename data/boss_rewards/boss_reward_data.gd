class_name BossRewardData
extends Resource
## What one boss outcome gives the player.
##
## A definition, not runtime state: `BossRewards` records which outcome happened
## and grants the parts this resource names. Keeping the parts in data means a
## second boss is a new `.tres` plus one dictionary entry, not new reward code.
##
## The same rule as items applies (AGENTS.md 4.5): definitions live in `data/`,
## the player's progress lives in a static service and in the save.

## Namespaced ids, e.g. `spider_mother` and `spared`.
@export var boss_id: StringName = &""
@export var outcome_id: StringName = &""
## One line the player sees when the reward is paid.
@export var title: String = ""

@export_group("Gifts")
@export var items: Array[StringName] = []
@export var item_amounts: Array[int] = []
@export var xp: int = 0
@export var coins: int = 0

@export_group("Unlocks")
## Ability ids checked with `BossRewards.has_ability()`.
@export var abilities: Array[StringName] = []
## Recipe ids that stay hidden until this outcome is recorded.
@export var recipes: Array[StringName] = []
## Permanent facts other systems can ask about.
@export var world_flags: Array[StringName] = []
@export var discovery_id: StringName = &""

@export_group("Writing")
## One line that belongs to this ending alone, shown at the top of the reward
## card. It is what makes three spindles read as three different stories.
@export_multiline var outcome_line: String = ""
@export_multiline var summary: String = ""
