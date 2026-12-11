# The Hollow — Design Summary

This is a concise design reference for the existing game. It is not a claim that every listed system is finished or fully tested. For a fuller working game document, see the chat conversation where the user requested it; the current-world, phase, and controls summary is also in `README.md`.

## Identity

- **Project working title:** `rpg game`
- **World:** The Hollow, centered on Mycelgrove Hollow
- **Genre:** Single-player open-world 3D sandbox adventure RPG
- **Engine:** Godot 4.7.2
- **Player:** Rowan; Fern is an NPC, not the skill-bearing player character
- **View:** First or third person

## Player loop

Explore the connected village, wilderness, settlements, and interiors. Meet residents, take quests, follow clues, gather and craft, learn skills through use, and decide how to face creatures. Return to the village with resources, knowledge, and consequences that affect the world.

## Design pillars

1. The world should feel inhabited through daily routines, relationships, and reactions.
2. Players should have room to explore, fight, hide, and talk where the situation supports those approaches.
3. Discoveries, quests, relationships, boss outcomes, and world changes should persist.
4. Locations should connect through readable paths, transitions, and world cues.
5. Horror should grow from the setting's memory and identity themes, using anticipation, environmental clues, sound, pursuit, and occasional surprise rather than relying only on jump scares.

## Lore anchors

The Hollow is an uncanny village and surrounding landscape shaped by forgotten names, unreliable records, memory, and places that appear to remember what occupied them. Silk, teeth, honey, roots, and spores appear in the project's lore and systems. The Lavender Field and Project Lantern are a distinct boundary mystery. Keep new content consistent with existing scripts, notes, and worldbuilding documents.

## Current world content

Mycelgrove Hollow is surrounded by seven broad biome regions. Ashfall, Thornridge, the southern farm and Cider Mill, the Lavender Field, the Old Settlement, rivers, forests, ruins, cemetery, and caves extend the playable world. Existing caves and bosses include Spider Mother and the Myceliad Guardian.

The approved Lantern Moth is a side encounter revealed by catching the Pale Watcher. It reads Rowan's flashlight beam, pursues its last lit position, telegraphs a diving attack, and exposes its thorax after a missed dive. It is deliberately **spare-only** for now: the health floor prevents a kill and `BossRewards` records only `spared`. A headless smoke test covers the Hollow scene, exit, weak point, spare reward and Old Settlement gate; a manual playtest is still needed for lighting, telegraph and feel. The cave and moth model are first-pass code-built blockout art.

## Development direction

Finish and connect the current Phase 7 activities (fishing, baking, weaving, beekeeping, tracking, clockwork, music, gardening, and festival content). Then prioritize high-visibility art replacements, beginning with Rowan's third-person model and animations and continuing with frequently seen creatures and bosses. Preserve existing IDs, save behavior, and mechanics. See `README.md` and root `AGENTS.md` for current state and contributor rules.
