# Player System

## Current implementation

- Scene: `res://features/player/player.tscn`.
- Controller: `res://features/player/player_controller.gd`; the player is a `CharacterBody3D` in the `player` group.
- Camera supports first and third person; **V** switches views.
- Movement includes walking, double-tap running, crouching, jumping/hopping, gravity, and mouse look. **Q** is Quick Step once Rowan learns that skill.
- **F** toggles the flashlight. `PlayerController.is_flashlight_on()` is the read API used by encounters.
- Health and stamina live in `HealthComponent` and `StatsComponent`; inventory, equipment, combat, interaction, and ranged combat are separate child components.
- Player state participates in the save system. Do not add a second controller or replace the player scene to add a feature.

## Development notes

The player body is still one of the most visible placeholder models, especially in third person. A replacement should retain the existing collision and camera setup, work from front and rear views, and preserve the first-person view. Add art provenance to the project asset records when introducing an asset.

Before changing movement, camera, or inputs, inspect the scene and controller. Avoid changing project input mappings or collision-layer meanings without documenting why. After a change, give the player a clear in-game route to try it.
