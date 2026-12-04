# Structures

## Dark stone cottage 02 (current antler-house model)

`dark_stone_cottage_02.glb` and `dark_stone_cottage_02.tscn` came from the
OneDrive project's Blender assets (`Dark_Stone_Cottage_02.blend`). The copied
scene needed `parent="."` on its `Model` node and is scaled to 80%. This is now
the model used for every antler/dark-roof house, including Rowan's, Bee Cottage,
Beekeeper Cottage and Hive Tower.

## House 1 — baked thatch cottage

`house1_thatch_cottage.glb` was baked from
`Hollow_Woodland_Cottage_01_final.blend` in Blender 5.3: the procedural thatch,
stone, ivy and flower materials were baked into 16 image textures, then the GLB
was exported so it keeps the painted look. `house1_thatch_cottage.tscn` wraps it
with collision and a door anchor, scaled to 80%.

This replaces only the green-thatch PNG facade (`cottage_a_cut.png`, painted
cut 0) on cottage/longhouse buildings; the antler houses use Dark Stone Cottage
02 instead. Four extra copies stand outside the outlying village greens for
variety.

## Hollow woodland cottage (older, no longer used in town)

`hollow_woodland_cottage.glb` and `hollow_woodland_cottage.tscn` were copied from
`C:\Users\summe\OneDrive\Documents\the hollow rpg game\rpg game\` at the user's
request. The OneDrive copy was not edited.

The GLB is a Blender export. Its source scene had a missing `parent="."` on the
`Model` node, which Godot 4.7 rejects; that was fixed in **this** copy only.
The model is scaled to 70% so it fits the town, and its box colliders and
`DoorAnchor` were resized to match.

`scenes/town.tscn` now instances this scene as `Buildings/RowansHouse`, replacing
the old painted `TownBuilding`. The node name, position and the separate
`Gates/RowansHouseDoor` (targeting `rowans_house.tscn`) are preserved; the gate
was moved to `(25.38, 1.2, 7.6)` to sit at the new doorstep and the house is
turned so its door faces the square. The interior room was not changed.
