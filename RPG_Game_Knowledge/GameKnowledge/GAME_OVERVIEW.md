# The Hollow — Project Overview

## Verified project identity

- Working title in `project.godot` and README: **rpg game**; setting/game world: **The Hollow**, centered on **Mycelgrove Hollow**.
- Engine: **Godot 4.7.2**, GDScript, GL Compatibility renderer, Jolt physics.
- Genre: single-player, open-world 3D sandbox adventure RPG; first- and third-person cameras are available.
- Main entry: `res://scenes/boot.tscn`.
- Rowan is the player character. Fern is a separate NPC.

## Player experience

Explore the village, its continuous surrounding world, settlements, caves, and interiors. Talk with residents, investigate lore, follow quests, gather and craft, improve Rowan's skills, and choose how to approach hostile encounters. The setting mixes village life with unsettling themes of lost memories, missing names, and places that the forest seems to remember.

## Major systems present

Health, stamina, melee and ranged combat, equipment, inventory, item definitions, crafting, quests, dialogue, NPC schedules, world time and seasons, skills, boss abilities, maps, saving, trading, factions, trust, crime, and world facts are represented in the project. The README describes the current player-facing feature set; use live scripts and scenes as the source of truth for fine details.

## World overview

Mycelgrove Hollow is the hub. The continuous world contains seven broad biome regions, Ashfall, Thornridge, the farm and Cider Mill, Lavender Field and Project Lantern boundary office, the cemetery, ruins, rivers, forests, and several cave/adventure spaces. Many buildings have interiors.

## Horror and bosses

Current horror content includes hiding cabinets, the Loose Shadow, graveyard fog events, cave creatures, the Spider Mother and the Myceliad Guardian. The Pale Watcher moth discovery reveals an Old Settlement doorway to the Lantern Hollow blockout. Its Lantern Moth boss responds to Rowan's flashlight beam, marks a dive, and exposes its thorax when the dive misses. A headless smoke test now covers the Hollow, exit, weak point, spare reward and gate; see the project README for the manual test route, which is still needed for feel and lighting.

## Source-of-truth order

1. Current scenes, scripts, resources, and `project.godot`.
2. Root `README.md` for the player-facing overview and controls.
3. Root `AGENTS.md` for development rules and architecture.
4. This folder for a concise handoff summary.

Older notes that disagree with the project should be corrected, not repeated as fact. Label ideas and unverified behavior clearly.
