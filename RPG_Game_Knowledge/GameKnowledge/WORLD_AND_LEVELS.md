# World and Levels

## Current world structure

- Main scene: `res://scenes/boot.tscn`; play routes to the main menu and then into Rowan's story.
- The playable exterior is `res://scenes/town.tscn`. Its `TownRealm` builds a continuous world around Mycelgrove Hollow; it is not a collection of seven separate overworld maps.
- Seven broad biome regions surround the hub. Ashfall lies in the northern bog; Thornridge is in the eastern rock hills.
- The expanded exterior includes a southern farmstead and Cider Mill, the Lavender Field and Project Lantern boundary office, the Old Settlement, forest, river, cemetery, ruins, and other lore landmarks.
- Enterable interiors use the project's area/interior gate and return-door patterns. Caves include the mine, wild caves, Spider Mother lair, Myceliad Hollow/Deep Network, The Web Below, and Bone Meadow.
- The new Lantern Hollow is a separate interior-style cave reached from the Old Settlement after catching the Pale Watcher. It has three blockout chambers and a return trigger.

## Worldbuilding guidance

The Hollow's strangeness is tied to lost memory, erased names, unreliable records, and places that seem to remember people. Use local environmental clues and readable travel routes. The Lavender Field's Project Lantern office is an existing lore location; keep it distinct from the Lantern Moth encounter and Lantern Hollow.

## When editing the world

Inspect `TownRealm`, the target scene, gate scripts, and `Game` travel methods first. Preserve player state across transitions, keep return paths clear, and avoid introducing a second world loader or changing main-scene routing for a local area.
