class_name LoreEntry
extends Resource
## One discoverable piece of history. Definitions live in `data/lore/entries/`.
##
## This is a Resource, not a dictionary, so the Godot inspector can show a lore
## entry and the generator can emit plain JSON without depending on engine
## types. The original Obsidian documents stay untouched elsewhere; this is the
## playable copy.

## Stable id, e.g. `lore.first_child.ledger_fragment`.
@export var id: StringName = &""
## Which story/world this belongs to. Hollow entries ship first; other worlds
## can be added later without forcing them into the same timeline.
@export var world_id: StringName = &"hollow"
## Timeline this entry belongs to, e.g. `ancient`, `elsby`, `rowan`, `current`.
@export var timeline_id: StringName = &"current"
## Author-only status. Never shown to the player: see `reliability` for what
## the player is allowed to judge.
@export var status: StringName = &"canon"
## document, object, place, testimony, record, clue, mystery.
@export var kind: StringName = &"document"
@export var title: String = ""
@export var author: String = ""
## Approximate in-world period. No absolute year is stored: Q3 forbids it.
@export var period: String = ""
## Where the player found it, as a plain readable string.
@export var found_at: String = ""
## What the player can judge: certain, partial, disputed, contradictory, unknown.
@export var reliability: StringName = &"partial"
@export_multiline var text: String = ""
## Ids of other entries, mysteries, people and places this connects to.
@export var links: PackedStringArray = PackedStringArray()
## Mystery this entry is a clue for, empty when it is not part of an investigation.
@export var mystery_id: StringName = &""
## Set when this entry is discovered, so dialogue and world props can react.
@export var discovery_flag: StringName = &""
