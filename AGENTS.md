# AGENTS.md

Operating manual for AI agents and contributors working on **rpg game**.

Read this file completely before inspecting, creating, editing, or deleting anything.
When a request conflicts with this file, stop and ask the user which rule wins.

---

## 1. Project summary

| Item | Value |
|---|---|
| Working title | **rpg game** |
| Engine | **Godot 4.7.2** (project format 4.7) |
| Genre | 3D open-world sandbox adventure RPG |
| Design reference | *The Elder Scrolls V: Skyrim* (systems and feel, not assets or lore) |
| Perspective | First-person and third-person, toggleable at runtime |
| Players | **Single-player only** |
| Renderer | GL Compatibility (desktop and Web; browsers require it) |
| Physics | Jolt Physics |
| Primary development platform | Windows PC (GL Compatibility; Web export available) |
| Language | GDScript, statically typed where practical |
| Target frame rate | 60 FPS on minimum-spec hardware (hardware TBD) |
| Current phase | **Phase 7 — Scale: activities** (fishing, baking, weaving, beekeeping, tracking, clockwork, music and gardening; performance baseline still open) |
| Project state | Phases 0-3 implemented. Phase 4 has villagers, day/night schedules, a dialogue window, two quests, a café, multi-room interiors, one continuous world built from a `TownRealm` node, the first magic slice (Recall and Anchor), four named magic teachers (the Blind Seamstress, Thatch, Corin Vale, Silas Graye) with their own curricula, the market vending machine (odd coin, sea glass, gemstones), dirt lanes from the atlas tileset, well lore, a notice board, a communal garden, a revealed minimap, river wading, a code-built workbench in three regional styles, hand-painted odd coin, Field Notes (places walked, rooms entered, stride records, lessons learned), named first-visit lines, synthesised ambience with regional beds and rain trimming, two original music loops, calendar-driven rain and mist, sound sliders in the pause menu, Auntie Bell's shop counter, and village lore for Ashfall and Thornridge; plus a reactive-town foundation (`WorldState`: outcomes, facts, counters, per-person trust and a town mood) with its first reactions — villagers whose greetings follow trust, market props that appear by mood and by whether errands were answered, notice-board errands that lapse after three days, a town-mood line on the HUD, boss outcomes folded into the record (save version 2) and an F4 cheat console for testing reactions. This pass adds the rest of the reactive-town small items: warm and cold manner lines for every named villager, a **refusal verb** (right mouse) on Thatch's flower errand so trust can fall in ordinary play, a communal garden that yields one mushroom fewer once the notice board's errands have lapsed, a **Remembered** list in Field Notes (last deed and trust word per villager), and a `day <n>` cheat that moves the calendar so the lapse can be seen in a playtest. The deferred Phase 4 leftovers were finished on 2026-11-23: eight advanced lessons, two more vendor counters, and a day/mood-driven market restock. |

### Design pillars

1. **A living sandbox.** NPCs, schedules, factions, and world state should continue to feel alive, not wait for the player.
2. **Freedom of approach.** Combat, stealth, dialogue, and exploration should be viable paths where practical.
3. **Persistent consequences.** Opened chests, defeated enemies, completed quests, and changed relationships must survive save/load.
4. **Seamless-feeling exploration.** The world may load behind the scenes, but the player should rarely see a hard stop.

### Original content only

Do not copy Skyrim assets, names, quest text, maps, music, or lore. Use the reference for mechanical inspiration and build original content.

---

## 2. Non-negotiable rules

1. **Inspect before editing.** Read the relevant files and check for existing work first.
2. **Never delete or overwrite existing files without explicit permission.** This includes scenes, scripts, resources, and assets.
3. **Do not skip ahead in the roadmap.** Implement only the current approved phase.
4. **Stop at phase gates.** When a phase is complete, report results and wait for approval before starting the next phase.
5. **Keep changes small and reviewable.** One feature or fix per change set.
6. **Do not add autoloads, addons, plugins, or third-party dependencies without approval.**
7. **Do not change the renderer, physics engine, project settings, input actions, or collision layer meanings without documenting the reason.**
8. **Never edit generated files or folders:** `.godot/`, `.import/`, export output, or engine caches.
9. **Use `res://` paths in code.** Never hard-code absolute filesystem paths.
10. **Ask when requirements are ambiguous.** Do not invent large design decisions.
11. **Leave the project runnable after every change.** Never commit or hand over a broken main scene.
12. **Report every file changed and how to test it.**

### Scope guards

- No multiplayer, networking, lobbies, or server code. This is single-player only.
- No C# or GDExtension without explicit approval.
- No copyrighted or ripped assets.
- No massive asset-pack imports without approval.
- No "while I was here" refactors that are unrelated to the task.
- No rewriting a working system wholesale when a targeted fix will do.

---

## 3. Current project state

Phase 0, Phase 1, and Phase 2 are implemented and validated with Godot 4.7.2:

- `res://scenes/boot.tscn` is the main scene.
- Six autoloads exist: `Events`, `Settings`, `SaveManager`, `SceneRouter`, `Game`, `Debug`.
- The main menu, test room, pause menu, settings, and F3 overlay work.
- Input actions and 3D collision layer names are configured.
- Audio buses exist: Master, Music, SFX, UI, Ambience, Voice.
- `icon.svg` exists and imports correctly.
- Git is initialized; `.godot/` is ignored.
- Smoke tests: `tests/phase0_smoke.tscn` and `tests/phase1_smoke.tscn`.

Phase 1 adds a playable walking skeleton:

- `features/player/player.tscn` — one `CharacterBody3D` for both perspectives.
  Walk, sprint, jump, gravity, mouse look, and **V** first/third-person toggle.
- The player body is a primitive humanoid placeholder under `Visual/Model`
  (torso, head, arms, legs) animated by an `AnimationPlayer` with `idle`,
  `walk`, `run`, and `jump` clips. A rigged model can replace `Visual/Model`
  later without touching movement, collision, or cameras.
- Third-person `SpringArm3D` with camera collision (`world` + `camera_blocker`).
- `features/interaction/interaction_component.gd` — ray from the head along the
  active camera, 3 m reach, emits prompts through `Events`.
- `features/interaction/door.tscn` — hinged door that opens and closes.
- `features/interaction/chest.tscn` — one-shot chest; grants its `loot_id` to the
  interactor's inventory and stays closed when the inventory is full.
- `features/ui/hud.tscn` — crosshair, `[E]` interaction prompt, item toast.
- `SceneRouter` fades to black and back around scene changes.

Phase 2 adds the core RPG loop:

- `data/items/item_data.gd` — one `ItemData` resource class describing every
  item (kind, stack size, value, equip slot, damage, armor, restore amounts).
  Definitions live in `data/items/*.tres`; runtime counts never do.
- `core/utils/item_database.gd` — static `ItemDatabase` mapping ids to preloaded
  definitions. No autoload; add new items to both the folder and this table.
- `features/inventory/inventory_component.gd` — stacks, capacity (slots), add,
  remove, query, and `inventory_changed` / `item_added` / `item_removed`.
- `features/inventory/equipment_component.gd` — main-hand and body slots; moves
  items out of the inventory and derives attack damage and armor.
- `features/stats/health_component.gd` — health pool with damage, heal, death,
  and revive. `features/stats/stats_component.gd` — stamina with regeneration.
  (Magicka is deferred until spells exist.)
- `features/combat/attack_component.gd` — sphere sweep in front of the active
  camera; damages the closest living enemy in reach.
- `features/combat/enemy.tscn` — placeholder enemy: idle, chase, melee attack,
  death. 40 health, 8 damage; flat armor reduction applies on the player side.
- `features/player/player_combat.gd` — attack input, stamina cost, swing
  animation, and a placeholder respawn on death.
- `features/ui/hud.tscn` / `hud.gd` — health and stamina bars, equipped-weapon
  readout, and an inventory panel (**I**) that equips or uses the selected item.
- `features/player/player.tscn` — one player scene now carries
  `HealthComponent`, `StatsComponent`, `InventoryComponent`,
  `EquipmentComponent`, `PlayerCombat`, and `AttackComponent`, plus an `attack`
  clip. Player collision mask became `world + enemy` (5) so bodies collide.

Phase 3 adds persistence, world time, and streaming:

- `core/autoload/save_manager.gd` — version-1 JSON saves at
  `user://saves/slot_<n>/save.json`, written atomically through a temp file.
  `build_save_dict()`, `write_save_dict()`, `read_slot()`, `apply_save()`, and
  `delete_slot()` are public so tests and tools can work without the disk.
  `collect_saveables()` and `get_saved_at()` are public too.
- `features/world/world_clock.gd` — `class_name WorldClock`, a static service
  (no autoload) holding `day` and `hour`. `Game` advances it while playing;
  `SaveManager` persists it under `world.time`.
- The **saveable contract**: a node joins the `saveable` group and implements
  `get_save_id() -> StringName`, `save_data() -> Dictionary`, and
  `load_data(data: Dictionary) -> void`.
  - `features/player/player_controller.gd` — aggregate saveable id `player`:
    position, yaw, pitch, camera mode, health, stamina, inventory, equipment.
  - `features/interaction/chest.gd` — id per instance, `{"open": bool}`.
  - `features/interaction/door.gd` — id per instance, `{"open": bool}`.
  - `features/combat/enemy.gd` — id per instance, position, yaw, health, `dead`.
- `core/autoload/game.gd` — advances the clock, resets it on new game, and
  `load_game()` reads the slot, reloads the recorded scene, then applies the
  save. Save/load UI lives in `features/ui/pause_menu.tscn`.
- `features/ui/hud.tscn` / `hud.gd` — `TimeLabel` plus a 0.5 s `ClockTimer`
  showing `WorldClock.get_time_string()`.
- `features/world/chunk_manager.gd` — `class_name ChunkManager`, streams
  `<chunk_directory>/chunk_<x>_<z>.tscn` within `load_radius` of a tracked node
  using threaded loads and a 0.25 s timer. `chunk_origin` is the world chunk
  coordinate of that folder's `chunk_0_0.tscn`, so several managers (one per
  biome) can tile the world. A missing chunk file is remembered and skipped.
- `features/world/area_gate.gd` — `class_name AreaGate`, an `Area3D` doorway
  that calls `Game.travel_to()`. It arms only after the player has been outside
  it, so arriving inside a gate never bounces the player straight back.
- **Save slots:** slot 0 is the manual/quicksave slot, slot 1 is the autosave
  slot. `Game.autosave()` can never overwrite a manual save. `Game.quick_save()`
  (**F5**) writes slot 0, `Game.quick_load()` (**F9**) loads the newest slot, and
  `Game.continue_game()` does the same from the main menu.
- **Autosave:** `Game` autosaves after every finished gameplay scene change
  (new game, load door). Autosave is suppressed while `load_game()` or
  `travel_to()` is mid-flight, then triggered explicitly after travel.
- `scenes/town.tscn` is the exterior. The separate overworld scene and its chunk
  content were removed: the town grows its own surroundings from a `Realm` node.
- `features/world/town/town_realm.gd` (`class_name TownRealm`) — builds a 520 m
  half-extent ground ring around the 212 m town square: seven biome floors
  (arctic north, deep forest north-east, desert east, ocean shelf south-east,
  marsh south, plains south-west and west), ten gradient seams between those
  floors, three roads, four river extensions, two lakes, the ocean, two outlying
  villages (**Ashfall** in the northern bog and **Thornridge** in the eastern
  rock hills), a dense forest belt plus roadside trees, and batched ground cover.
  Trees vary in size, tint, and kind (round, pine, fern, dead snag, stump,
  cactus) instead of repeating one mesh.
- Performance: forest trees, ground art (rocks, mushrooms, flowers, ferns,
  stumps), reeds, and dead trees are `MultiMeshInstance3D` batches, so a meadow
  of flowers costs one draw call. Only roadside and village trees carry
  colliders. `TownParts.merge_children()` merges each building and ribbon into
  one mesh per material.
- `features/world/chunk_manager.gd` — `class_name ChunkManager`, still present
  and covered by the Phase 3 fixtures, but the shipped world no longer streams
  chunks. `chunk_origin` still places a chunk set in world space.
- `scenes/test_room.tscn` — door, three chests, and the enemy carry stable save
  ids; the back door has a threshold pad and an `ExitGate` to the town.
- `tests/phase3_smoke.tscn` covers all of the above; `tests/fixtures/chunks/`
  holds two tiny fixture chunks used only by that test.

Phase 4 begins with the village:

- `scenes/town.tscn` — **Mycelgrove Hollow**, a blockout of the reference map:
  main street, chapel, bell tower, Auntie Bell's bakery, Rowan's house/office,
  the seamstress's yew cottage, market square, keepers' quarter, beekeeping
  district and Hive Tower, communal garden, cemetery, old settlement ruins, the
  river and its bridges, and 39 enterable interiors.
- `features/npc/npc.gd` + `npc.tscn` — one reusable villager. Primitive body
  with exported colours, floating name/role labels, optional apron, long skirt,
  blindfold, wide-brim hat or beekeeper veil, and optional waypoint wandering.
  Villagers are interactable and speak one-line barks through the HUD toast.
- The four named villagers follow a simple day/night schedule. Auntie Bell works
  behind her bakery counter from **08:00 to 18:00**; from **18:00 to 08:00** she
  is in her private back room. Rowan, the blind seamstress, and Thatch are
  outside their homes **08:00–18:00** and inside the house, yew cottage, and
  beekeeper cottage **18:00–08:00**. Each villager is authored twice — one home
  placement and one daytime placement — and `npc.gd` hides the inactive one from
  `WorldClock`, so nothing teleports between scenes. **Thatch** walks the Honeyed
  Way past the Hive Tower during the day. **Fern** has no home and wanders the
  main street at all hours.
- `features/npc/quest_npc.gd` — `QuestNpc extends Npc`, adding offer, waiting,
  and turn-in lines, a gift on quest start, and a deliver/reward item pair.
  Two quests ship: `quest.sporebread` (Bell: Sporebread → Hearth-Silk) and
  `quest.rowan_ledger` (Rowan: a ledger page, completed by picking the ledger up).
- `features/quests/quest_log.gd` — `class_name QuestLog`, a static quest service
  (no autoload, same pattern as `WorldClock`) holding quest state in the save's
  `world` block.
- `features/combat/guest.gd` + `guest.tscn` — the Guest enemy. A `CharacterBody3D`
  with a `HealthComponent`, an `AnimatedSprite3D` billboard, a tweened lunge, a
  red hit flash, a procedural smoke dissolve on death, one random mushroom or
  flower drop, and save/restore.
- `features/interaction/ledger_book.tscn` + `ledger_book.gd` — Rowan's ledger, a
  saveable interactable that grants the ledger item, finishes
  `quest.rowan_ledger`, and opens two lore pages.
- `features/world/interiors/interior_room.gd` — layouts are chosen by the
  `layout` export. New in this pass: `rowan_manor` (13 × 9.5 m; front hall,
  corridor, dining west, bedroom east-front, study east-back with the desk and
  ledger) and `cafe` (14 × 10 m; bar and oven north, four café tables, a lounge,
  and a private bedroom/store behind the counter), plus partition helpers
  (`_partition_z`, `_partition_x`) and `_sprite_prop()` for upright 2D furniture
  billboards. `hollow_house` is the imported 2D testing house. New in this pass:
  `forge` (hearth, anvil on a stump, quench barrel, slack tub, weapon rack, tool
  shelf, coal bin, bench) for Thornridge.
- `features/world/town/town_realm.gd` — the two outlying villages are data, not
  systems. `VILLAGES` holds each settlement's name, centre, house count, ground
  tints, flag palette and placement, emblem, map card text, interiors, and the
  people who wander it. Both are repainted patches of their region (Ashfall: ash
  grey and bog mud with pools, reeds, dead snags, cold violet lanterns; Thornridge:
  slate and rust with rock outcrops, thorn scrub, standing stones, and a low stone
  bridge over a dry gully on the EastRoad), so neither reads as a house cluster
  dropped on sand or snow.
- Six new interiors reached through runtime `AreaGate` nodes under `Realm` (the
  town's own `Gates` node is untouched): **Ashfall** house, bothy, shrine;
  **Thornridge** house, forge, inn. Each holds one villager and one saveable
  sprite chest. A pale sill pad marks the three doors in each village that open.
- Four unnamed villagers wander the two village greens on a 15 m ring using the
  existing `Npc` scene and primitive bodies: Ashfall's Sable (bog-watcher) and
  Pell (reed-cutter), Thornridge's Halvard (bridge-warden) and Orla (stonecutter).
- Village flags: a cloth banner on a pole at each green. The cloth is drawn into
  an `ImageTexture` at runtime, so the Ashfall flag (grey-white gradient over
  marsh green, three falling flakes above reeds, one flake almost moth-shaped) and
  the Thornridge flag (slate field, white stone bridge, rust peaks) are content in
  `town_realm.gd`, not new art files.
- `assets/maps/mycelgrove_hollow_map.png` — the storybook reference map, kept in
  the project so future town work is checked against it.
- `features/ui/map_screen.tscn` + `map_screen.gd` — the full-screen storybook
  map on **M** (Esc also closes). It is a child of the HUD, so every gameplay
  scene gets it; it blocks the player like the inventory and does not pause.
  In the town it draws a "You are here" tag from the player's world position.
  The two village cards are built at runtime from `TownRealm.VILLAGES` (name,
  mood, symbol, flag swatches), anchored north and east, and the nearest card
  highlights when the player stands near it. Outside the map's world bounds the
  tag hides and the footer names the nearest village instead of resetting to
  "Mycelgrove Hollow".
- `features/interaction/locked_door.gd` + `locked_door.tscn` — a hinged door that
  refuses to open without a key, prints a HUD hint, never consumes the key, and
  persists its `unlocked` state through the save `save_id`. The café's private
  back room uses it (`door.bakery_private`); the key `item.bakery_key` is granted
  by Auntie Bell at the Sporebread turn-in through `QuestNpc`'s
  `extra_reward_item` / `extra_reward_amount`.
- `features/dialogue/dialogue_window.tscn` + `dialogue_window.gd` — the
  storybook conversation panel. A villager emits
  `Events.dialogue_requested(speaker, role, lines)`; the HUD-owned window shows
  one line at a time, **E** or **Space** advances, and **Esc** closes. It blocks
  the player like the inventory, and the map and inventory stay closed while it
  is open.
- `features/ledger/ledger.gd` — `class_name Ledger`, a static service (no
  autoload) recording **imbalance** (0–100) and unpaid **debts**. The HUD word is
  `Balanced` (< 20), `Thin` (20–59) or `Watched` (≥ 60). It saves in the
  `world.ledger` block and is reset by `Game.new_game()`.
- `features/magic/spell_caster.gd` — `class_name SpellCaster`, a Player child.
  **R** casts the first spell, **Recall**: 20 memory charge and one
  `item.memory_honey` dose reveal a nearby `memory`-group target through the
  dialogue window. Silk does not pay the cost; when silk is below 20 the cast
  still works but leaks 10 imbalance into the Ledger. A refused cast never eats
  the dose.
- `features/magic/memory_stone.gd` + `memory_stone.tscn` — a stone that keeps a
  title and a paragraph. **E** on it asks the player's SpellCaster to Recall it,
  so the stone and **R** share one rule and one cost. The visual is built in
  code. `Realm/CaveMemoryStone` stands beside the Old Adit.
- `data/items/memory_honey.tres` — prepared honey (`restore_mana = 40`), made by
  `recipe.memory_honey` from 1 ordinary honey + 1 Hearth-Silk Thread. Ordinary
  honey stays food; only prepared honey is spell fuel.
- `StatsComponent` now also owns **silk** (`max_silk`, repaired, never
  regenerated) and **anchoring** (a tooth count, `max_anchoring`) beside the
  memory pool. `get_memory()` / `spend_memory()` / `restore_memory()` are
  aliases for the old mana API so saves and the bed keep working.
- `features/magic/magic_lessons.gd` — `class_name MagicLessons`, a static service
  (no autoload) holding every named teacher's curriculum. Four teachers: the
  Blind Seamstress (5 lessons — honey moves, silk holds, teeth anchor, the Ledger
  keeps the account, what she knows of Fern), Thatch (3 — the hive makes the
  fuel, honey must be prepared, what the swarm remembers), Corin Vale (3 — a
  tooth is a name, do not improvise, what is filed stays filed), and Silas Graye
  (3 — the Ledger records, debt is not evil, who keeps the account). Fourteen
  lessons in all. Progress is `QuestLog` flags under
  `teach.<teacher_id>.<n>`, so both placements of a person share one curriculum
  and a save remembers it. `get_taught_total()` / `get_total()` feed Field Notes.
- `features/npc/magic_teacher.gd` — `class_name MagicTeacher extends QuestNpc`.
  The conversation in front of a curriculum: quest lines first (so Thatch and the
  Seamstress keep their quests untouched), then one lesson per talk, then a
  repeat line once the curriculum is finished. The `curriculum` export picks the
  list and `teacher_id` is the save namespace (it falls back to the curriculum
  id). A lesson with a gift is **not** marked taught when the bag is full, so the
  gift is never lost. An unfinished teacher wears a floating `LessonMarker`
  counting the lessons left. The Seamstress's last lesson follows the
  `OPEN_QUESTIONS` decisions of 2026-11-13 and unlocks
  `discovery.what_she_knows`.
- Teacher placements: the Seamstress is on the street **08:00–18:00** and in
  `seamstress_cottage.tscn` at night; Thatch walks the Honeyed Way **08:00–18:00**
  and is in `beekeeper_cottage.tscn` at night; Corin Vale is in the square
  **08:00–18:00** and in `toothkeepers_house.tscn` at night; Silas Graye keeps
  the edge of the trees at all hours.
- `features/magic/spell_caster.gd` — the second spell, **Anchor** on **T**
  (`cast_anchor`). It spends one tooth and 10 memory and holds for
  `StatsComponent.anchor_guard_seconds` (60 s). While it holds, `can_contain()`
  returns true, so a Recall the silk cannot hold does not leak. The guard is
  transient and never written to a save; the HUD Anchors row reads
  `Anchors 2/3 (held)` while it lasts.
- Field Notes: the Stride column ends with **Lessons learned N of 14**, read from
  `MagicLessons`.
- Interior layouts `_seamstress` and `_office` now contain a usable bed
  (`_bed_body()`), so the Seamstress and the Toothkeeper have somewhere to sleep
  and the player can rest there. `_hive` stays a workplace.
- `features/world/town/town_building.gd` — building nameplates moved from the
  roof to a **door-level `DoorPlate`**. New `owner_name` and `is_home` exports
  produce two short lines: the building name, then `Home of <owner>`, or
  `Empty` for a home with no owner. A building with no label, no owner and
  `is_home = false` gets no plate, so background cottages stay quiet.
- HUD: `Vitals` shows **Memory** (label + bar) and one compact row —
  `Silk`, `Anchors`, `Ledger: …` — instead of a blue mana bar. The Ledger word
  refreshes with the 0.5 s clock timer.
- `features/interaction/vending_machine.gd` + `vending_machine.tscn` — the
  unlabelled machine in the market square (`Machine.market_square` id,
  `machine.market_square` save id). Six slots, all hidden until the odd coin
  goes in. After that it takes **sea glass** and **pale gemstones** (both mined
  in the Old Adit) and vends moss-covered rocks, small opals, mushrooms to
  plant, tiny sacks of dirt, faux ivory brooches, and a gnome statue. Payment is
  taken only after the goods fit in the bag; a refused vend costs nothing.
  The panel is code-built like the cart's, and the cabinet is code-built like
  the memory stone. Teeth are deliberately **not** currency here.
- `data/items/spider_coin.tres` — **The Odd Coin**, the machine's key. It waits
  in Rowan's own house (`features/world/interiors/rooms/rowans_house.tscn`,
  node `OddCoin`, save id `pickup.town.rowans_house.odd_coin`).
- `features/world/cave/mine_cave.gd` — new `GlassSeam0` seam
  (`gather.cave.glass_0`) drops sea glass, with a gemstone as its rare extra.
  `item.seaglass`, `item.moss_rock`, `item.small_opal`,
  `item.faux_ivory_brooch`, `item.planting_mushroom`, `item.dirt_sack` and
  `item.gnome_statue` are new definitions in `data/items/` with icons in
  `assets/icons/items/`.
- `scenes/town.tscn` — the machine stands at `(10.5, 0, 0.5)` facing the
  square, clear of the stalls and carts (checked with a physics overlap query,
  not by eye).

- `features/interaction/lore_well.gd` + `lore_well.tscn` — three town wells
  (`WellCounting`, `WellHoney`, `WellBell`) that speak through the dialogue
  window and pay once: 12 silk, a jar of honey, and a Hearth-Silk Thread. The
  reward is stored under a `QuestLog` flag, so a paid well only remembers. A low
  warm light makes each one findable at dusk.
- `features/quests/bounty_board.gd` + `bounty_board.tscn` — the market notice
  board. Four repeatable bounties (fieldstone, spruce, flowers, mushrooms) pay
  coins and experience through `Progression`; the board saves how many times
  each bounty was filled.
- `features/world/town/garden_plot.gd` + `garden_plot.tscn` — the communal
  garden bed. A planting mushroom plus a dirt sack plant a crop; after
  `grow_days` (2) it harvests three mushrooms and returns one seed. Moss rocks
  and the gnome statue can be placed in the bed.
- `features/world/world_map.gd` — `class_name WorldMap`, a static service like
  `QuestLog` (no autoload). It records `CELL_SIZE`-metre squares as the player
  walks (`REVEAL_RADIUS` 26 m) and saves them in `world.map`; a new game clears
  it. `Game.new_game()`, `Game._transient_save()` and `SaveManager` all carry it.
- `features/ui/minimap.gd` — the corner parchment map. It draws only revealed
  squares, tints the town and the two roads, turns an arrow with the player, and
  hides while the map, inventory, or dialogue owns the screen. It redraws on the
  HUD's 0.5 s clock tick, never per frame.
- `features/world/river_wade.gd` — `class_name RiverWade`, one area per river
  with a box per polyline segment. Inside it the player moves at `speed_scale`
  (0.55) and hears one line the first time; bridges stay the dry route. Wading
  is felt, never a wall, so falling in cannot soft-lock a run.
- `features/world/town/town_realm.gd` — `_paths()` lays nine atlas-cut dirt and
  cobble lanes from the market to the bakery, Rowan's house, the chapel, the
  keepers, the north and east gates, and the south and row lanes, with more
  house-to-house lanes stitched in. `_verge_flowers()` mixes three new flower
  cluster textures into every verge. `_river()` now spawns the wading area.
  `_hidden_memories()` places four reward-paying memory stones away from the
  roads (`HiddenMemoryMill/Ferry/Swarm/Names`).
- `assets/from_2d/materials/path_dirt.png`, `path_cobble.png` and
  `assets/from_2d/sprites/flower_cluster_a|b|c.png` — cut from
  `Fantasy Village Path Tileset Atlas.png`; the sprite flowers are keyed to
  transparency.
- `features/crafting/crafting_station.gd` — the station's shipped box `Mesh` is
  hidden and a code-built `Bench` takes its place, so the market bench reads as a
  workbench without an art import. The bench is dressed in planks with gaps,
  splayed legs, stretchers, a shelf, a basket/crate/bundle, a vice with a screw
  and handle, a tool rail with three hanging tools and a leaning saw, a lit
  lantern (with a warm `BenchLight`), a stool, sprigs, floor shavings, and a brass
  plaque. Helpers `_placed_box()` and `_cyl()` keep it readable.
- `assets/from_2d/sprites/odd_coin.png` / `assets/icons/items/spider_coin.svg` —
  The Odd Coin is drawn rather than fetched: a wobbling hand-cut silver rim, a
  gold face, a beaded ring, and an engraved spider, with pits, scratches, and a
  chipped edge. The sprite is 96 × 96 with a transparent edge and a soft shadow.
- `features/player/movement_stats.gd` — `class_name MovementStats`, a static
  service (no autoload) keeping four numbers: jumps taken, best jump height, best
  drop, highest point, and best airtime. `player_controller.gd` calls
  `record_jump()` on takeoff and `record_landing()` from `_track_air()`, so
  walking off a ledge counts as a drop. Saved as `world.movement`.
- `features/world/exploration_log.gd` — `class_name ExplorationLog`, a static
  service listing 14 named areas as ground circles (the Hollow's squares and
  districts, the Old Adit, then Ashfall and Thornridge). The HUD calls `check()`
  on its 0.5 s tick, so no new `Area3D` and no edits to the 39 interiors. A first
  visit announces itself once through the toast. Saved as `world.exploration`.
- `features/ui/field_notes.tscn` + `field_notes.gd` — the Field Notes panel on
  **C**: a parchment sheet with a ticked Places list and a Stride column (jumps,
  highest jump, longest drop, longest airtime, highest point). It is a HUD child,
  blocks the player like the inventory, and closes with **C** or **Esc**.
- `core/autoload/debug.gd` — the F3 overlay gained two lines: jumps/best/drop and
  places seen out of the total.
- `assets/audio/ambience/` — four original synthesised loops (wind, night drone
  with crickets, river flow, distant bell). Nothing is sampled from a recording.
- `features/world/ambient_audio.gd` — `class_name AmbientAudio`, a plain node in
  `scenes/town.tscn` (not a seventh autoload). Day plays the wind loop, night the
  drone plus occasional distant bells; `looped_wav()` sets the loop at runtime so
  import settings cannot break it. `make_river_loop()` builds one positional
  `AudioStreamPlayer3D` per river, owned by its `RiverWade` area.
- `features/world/town/town_realm.gd` — `_village_lore()` adds one well and two
  hidden memory stones to each outlying village: `AshfallWell` (pays 12 silk),
  `HiddenMemoryAshfallCount`, `HiddenMemoryAshfallLantern`,
  `ThornridgeWell` (pays three stone), `HiddenMemoryThornBridge`, and
  `HiddenMemoryThornQuarry`. Every reward pays once under a `QuestLog` flag.
- `data/items/small_opal.tres` / `faux_ivory_brooch.tres` — the two vended
  trinkets now do something: the opal repairs 18 silk, the brooch grants one
  anchor slot. `ItemData` gained `restore_silk` and `grant_anchoring`, applied by
  `PlayerController.use_item()`.
- `features/interaction/vendor_counter.gd` + `vendor_counter.tscn` — `class_name
  VendorCounter`, a standing counter where one villager sells their own goods.
  `TABLES[&"bell"]` is Auntie Bell's list: sporebread 6, honey 5, prepared
  (memory) honey 14, cabbage x2 for 3. Coins come from `Progression` and goods go
  into `InventoryComponent`, so the counter owns neither. `get_price()` applies
  the vendor's own favor discount (`Progression.get_discount`), every purchase
  adds one favor, and payment is taken only after the goods fit, so a full bag
  never eats the coins. It is deliberately separate from the market's
  `LedgerShopPanel`: that is a general store of upgrades, this is someone's
  counter with a face behind it. `BellCounter` stands in `bakery_interior.tscn`
  at `(1.6, 0, -1.45)`, on clear floor in front of the café bar.
- `features/crafting/crafting_station.gd` — `station_kind` (`market`, `forge`,
  `loom`) changes the working clutter while the frame stays the same, so a bench
  is recognisable anywhere. The market bench keeps the vice, tool rail, saw,
  basket, crate, stool, sprigs and shavings; the forge bench swaps in an anvil
  with a horn and hammer, tongs, a quench barrel, a coal heap and a low red forge
  fire; the loom bench builds an upright frame with warp threads, spools, a
  finished bolt and scissors. `_bench_lamp()` is shared, so each bench has its own
  light at its own colour and strength. `thornridge_forge.tscn` is `forge`; a new
  `LoomStation` in `old_loom_tower.tscn` is `loom` (thread and prepared honey).
- `features/world/weather.gd` — `class_name Weather`, one node in
  `scenes/town.tscn`. Weather is derived from the calendar, not stored:
  `kind_for_day(day)` uses `posmod(day, 7)` so days 0 and 4 rain, day 2 is misty
  and the rest are clear. That means an old save loads into the weather that day
  always had, and no save field is needed. Rain is one `CPUParticles3D` that
  follows the player twice a second. The node never touches the sun; it hands a
  calm-weather fog density to `FogSurge.set_base_density()`, so the two systems
  cannot fight over `environment.fog_density`.
- `features/world/fog_surge.gd` — gained `set_base_density()`, the one hook
  `Weather` uses. While a surge is running the new value is picked up on the next
  transition; while calm it applies at once.
- `assets/audio/music/` + `features/audio/music_player.gd` — `class_name
  MusicPlayer`, one looping bed per scene: `menu_theme.wav` on the main menu and
  `hollow_theme.wav` in the town. Deliberately a plain node, not an autoload, so
  the six approved services stay six and a track dies with its scene. The loop is
  set at runtime through `AmbientAudio.looped_wav()`, the volume rides the `Music`
  bus, and a fade-in keeps a scene change from starting with a click.
- `assets/audio/ambience/` — three more original loops: `marsh_insects.wav`,
  `snow_hush.wav`, `cave_drips.wav`. `AmbientAudio` gained a third player
  (`Region`, -25 dB) chosen by the player's position, using the same north/south/
  east bands as the realm's floors, plus `rain_trim_db` so the base loop drops
  6 dB while it rains. `get_region()` exists for tests.
- `features/world/exploration_log.gd` — gained rooms and a written line per
  place. Interiors are counted by **scene**, not position (`note_scene()` +
  `ROOM_PREFIX`, id `room.<file_basename>`), because every interior places the
  player near the origin and a distance test would tick the market. `ROOM_TITLES`
  names the rooms whose file name reads badly, with a camel-case prettify
  fallback. `LINES` holds one sentence per area; `get_line()` returns it. Rooms
  save under `world.exploration.rooms`.
- `features/ui/hud.gd` — `_note_places()` now branches: the town counts by
  position, any other scene calls `_note_room()`. A first visit speaks through
  `Events.dialogue_requested("Field Notes", title, [line])` instead of a bare
  toast, so the note arrives as a sentence; if a conversation is already open it
  falls back to the toast rather than stacking panels.
- `features/ui/field_notes.gd` — the Places scroll ends with a `Rooms entered (N)`
  section listing the interiors walked into.
- `core/autoload/settings.gd` — `audio/ambience_volume` (0.8) is a real setting
  and applies the `Ambience` bus. `features/ui/pause_menu.gd` builds the sound
  rows in code above **Resume** (`MusicRow`, `AmbienceRow`, `EffectsRow`), each
  with a slider that writes the setting, saves it and re-applies the buses. The
  shipped scene layout and every `%UniqueName` in it are untouched.

- `features/world/town/town_ribbon.gd` — a lane, river, or road is now **one
  welded strip**, not a chain of boxes with a square patch on every bend. The
  old geometry is what made a dirt lane read as a row of stamped tiles: each
  piece met the next at a seam, and the joint patches squared off every corner.
  `_build_strip()` walks the polyline once, mitres the shared edge so the width
  holds around a bend, and emits one `ArrayMesh`. Width tapers over the last 3 m
  at each end (to 55%) and wobbles ±7% along the length, so a path starts and
  stops in the grass instead of being cut off square. Water keeps an even width.
  The textures are unchanged and still triplanar-projected; only the geometry
  moved. Ripples are untouched.
- `features/npc/npc.gd` — `wander_radius`, `wander_center` and
  `wander_point_count` join the existing authored `wander_points`. When a radius
  is set and no points are authored, `_prepare_wander()` builds a ring at load
  time, seeded from `hash(npc_name)`, so the same villager takes the same route
  every load and a save never catches them mid-teleport. Nine town villagers now
  walk the market square on their own rings; the four outlying-village folk keep
  their authored 15 m rings around their own green.
- `features/world/fog_surge.gd` — a surge is now **dangerous**, not just
  atmospheric. While the fog holds (`_haunt()`, hold phase only) it drains memory
  charge (`memory_drain_per_second`, 3.0) and frays silk
  (`silk_drain_per_second`, 1.0), and every `summon_interval` (7 s) it sends a
  creature out of the mist, up to `max_summons` (3). A summon only appears on
  open ground: `_mist_spot()` raycasts the floor and rejects any spot already
  inside a collider, so nothing steps out of a wall. `force_surge()`,
  `is_dangerous()` and `get_summon_count()` exist for tests. Setting
  `dangerous = false` restores the old atmosphere-only behaviour.
- `features/world/cave/wild_caves.gd` (`class_name WildCaves`) — a cave that is a
  different cave every time it is entered. The Old Adit (`mine_cave.tscn`) is
  untouched and stays a fixed, saveable mine. This generator lays four to seven
  overlapping circles as chambers; a chamber's wall ring skips any arc that is
  already inside a neighbour, so two overlapping circles leave a passage instead
  of a wall. That one rule produces the whole cave, with no corridor authoring
  and no way to generate a sealed room. One floor and one ceiling span the
  bounds; walls are unrotated rock blocks so art and collision match exactly
  (`TownParts.collision()` is axis-aligned only). Boulders, stalagmites,
  stalactites and roof lumps break up each chamber; one Omni light per chamber
  plus glowing crystal clusters keep it dark. Seams, ghost spiders and the way
  out are added per visit, and **nothing inside is saveable**: a cave that
  changes shape should not remember what was mined in a shape that is gone.
  `get_cave_seed()`, `get_chamber_count()` and `get_wall_count()` exist for tests.
- `features/world/cave/wild_caves.tscn` — the wild cave as a playable scene:
  player, HUD, pause menu, and a `Music` node playing `cave_theme.wav`.
- `features/world/cave/spider_lair.tscn` — the Spider Mother's lair: the same
  generator with `fixed_seed = 20261114`, `is_lair = true`, three or four
  chambers, five ghost spiders, web strands, hanging cocoons, violet light and one
  seam. A lair should not move between visits, so its seed is fixed and its
  gate is stable.
- `features/npc/spider_mother.gd` (`class_name SpiderMother extends QuestNpc`) —
  her silhouette is the point: a woman's torso above a spider's abdomen, eight
  legs in four pairs, pale web markings down her back, a shawl of thread, and
  four small eyes instead of eight (the face is still a woman's). Only
  `_build_model()` is overridden, so her dialogue, gift, quest lines and save
  data are the same `QuestNpc` behaviour as every other villager.
- `features/npc/spider_mother_boss.gd` (`class_name SpiderMotherBoss`) — the
  fight, its trigger, phases, sac weakness and three endings. `CaveHunt` counts
  her dead children (saved as `world.hunt`); the boss reads the count when the
  player comes near. Her health is never saved: a reload restarts the fight, but
  the outcome, the kill count and the rewards are.
- **Boss rewards are data, not code.** `features/bosses/boss_rewards.gd`
  (`class_name BossRewards`, a static service like `QuestLog`, not an autoload)
  records `boss id -> outcome id` under `world.bosses` and pays the matching
  `data/boss_rewards/*.tres` definition (`class_name BossRewardData`). Abilities,
  recipes and world flags are *derived* from the recorded outcome, so a reload
  cannot pay twice and a quest can ask "was she spared?" later. The Spider
  Mother ships three: Broken Spindle (slain), Living Spindle (spared) and Open
  Spindle (released). All three grant **Thread Sight**; the differences are the
  item, the world flags and the reward payout.
- `features/bosses/thread_cache.gd` — a silk-bound memory in the lair, invisible
  and untouchable until Thread Sight is earned, then readable only with a
  **Memory Lantern**. Each carries a stable `save_id`, so "already read" persists.
  One also waits in the town beside the Names stone (`town.cache.names`,
  registered in `TownRealm._clear`), so the reward sends the player back through
  places they already walked.
- `features/bosses/underroot_seal.gd` — the Underroot Passage entrance: a stone
  arch Lirael sealed with silk, revealed by Thread Sight. Opening it sets
  `passage.underroot_open`, builds a lit recess and spawns the richest cache. It
  is the **entrance**, not yet a separate underground map.
- `data/items/broken_spindle.tres`, `living_spindle.tres`, `open_spindle.tres`,
  `marrow_silk.tres`, `memory_lantern.tres` — the item half of the chain;
  `data/recipes/memory_lantern.tres` (2 Marrow Silk + 1 Memory Honey + 1 Sea
  Glass) is gated by `RecipeData.required_ability = &"thread_sight"`, and
  `CraftingStation` hides a locked recipe instead of offering it.
- `features/npc/magic_teacher.gd` — the Blind Seamstress says one line about how
  the fight ended (slain / spared / released), once, stored as a `QuestLog`
  flag.
- **Second cache tier:** `features/world/interiors/interior_room.gd` adds a
  `ChapelSilkCache` to the chapel and a `CafeSilkCache` to Bell's private room
  (layout `cafe`), using the rich reward table. They are hidden until Thread
  Sight, so the Memory Lantern pays off in places the player already walked.
- `features/world/interiors/rooms/underroot_passage.tscn` + `.gd` — the real
  room behind Lirael's seal: a rock corridor, a worked niche, one silk memory
  and an exit that returns to the lair. `UnderrootSeal` now creates an
  `AreaGate` (`interior = true`) into it, so the entrance is not only scenery.
- **Boss 2 — the Myceliad Guardian.** `features/bosses/myceliad_guardian.gd`
  (`class_name MyceliadGuardian`) is a compact warden fight: passive until
  approached, a cased weak core that only opens during its swipe/pulse, two
  health phases, a kneeling stage, and **three endings** (slain / spared /
  restored). Restoring requires `BossRewards.has_ability(&"thread_sight")`, the
  first boss's sense, which is the first cross-boss gate in the project.
- `features/world/cave/myceliad_hollow.tscn` + `.gd` — the Guardian's authored
  cavern (fixed, unlike the wild caves), entered through `TownRealm`'s
  **Breathing Sink** at `(36, -70)` (`GuardianGate`, `interior = true`).
- `data/boss_rewards/myceliad_guardian_{slain,spared,restored}.tres` — the second
  boss proves the table generalises. All three grant **Root Listening**; the
  ending decides the Rootheart (damaged / living / strong) and the world flags
  (`unstable` / `reconnecting` / `deep_network_open`).
- `data/items/damaged_rootheart.tres`, `living_rootheart.tres`,
  `strong_rootheart.tres`, `heartspore.tres`, `living_mycelium.tres`,
  `guardians_cap.tres`, `rootwick_lantern.tres` — the Guardian's item half.
  `data/recipes/rootwick_lantern.tres` (2 Heartspores + 2 Living Mycelium + 1
  Sea Glass + 1 Memory Honey) is gated by `root_listening`.
- `features/bosses/root_vent.gd` — Root Listening's hidden content: a living
  vent revealed by the ability and read with the Rootwick Lantern. Two wait in
  the Myceliad Hollow. The pattern deliberately mirrors Thread Sight + Memory
  Lantern: perception first, craft second.
- **The Deep Network is a real descent.** `features/world/cave/deep_network.tscn`
  + `.gd` is one shell divided by three rib walls into **four rooms**: the
  listening chamber, the river chamber, the ancient chamber, and the fourth
  room behind the root door. It is reached through a sealed arch behind the
  Guardian in `myceliad_hollow.tscn`, which opens only for a **restored** Guardian
  (`world.myceliad.deep_network_open`); the seal is a solid body until then, so
  the promise is visible from the first visit. The fourth room's door opens only
  when all three `SporeBloom`s in the descent are calmed, so the room is the
  reward for settling the place, not for killing through it.
- `features/bosses/spore_bloom.gd` — a hostile bloom that pulses spores at
  anything within range and blocks a passage. Only an item tagged `rootheart`
  can settle it, which is the Rootheart's use **outside** root vents. Settling
  one also uncovers three buried `GatherNode`s (Heartspores and a mushroom) with
  stable save ids, so a calmed bloom is worth returning to. One bloom fills the
  second room's doorway; two more guard the ancient chamber.
- `features/bosses/fungal_lurker.gd` — the **sporeling**: a small hostile fungus
  on `world + enemy + interactable` (layers 1+4+16), so the same body can be
  fought with a blade or calmed with a Rootheart. Calming removes it from the
  `enemy` group, stops its attacks, and pays a spore and a thread. Two guard the
  descent; it is the Rootheart's use against a living thing.
- `features/ui/boss_reward_panel.gd` — the HUD's boss reward card, code-built
  like the boss bar. `BossRewards` emits `Events.boss_rewarded(boss_id,
  outcome_id)` and the panel reads the definition, so it names the title, the
  **ending's own line** (`BossRewardData.outcome_line`), the items carried, the
  new sense and the new recipe. It does not pause or block the player, and closes
  on E or Esc.
- `features/npc/magic_teacher.gd` — Thatch now reacts once to the Guardian's
  ending (slain / spared / restored), alongside the Seamstress's reaction to the
  Spider Mother.
- `scenes/town.tscn` — the `SpiderMother` node left `Villagers`. She now stands
  in `spider_lair.tscn`, and her old standing spot in the open grass south of the
  old cottages is the way down to her.
- `features/world/town/town_realm.gd` — `_spider_stair()` builds that way down at
  `LAIR_STAIR = (-12, -46)`: a stone mound, two pillars and a lintel framing a
  black opening, three shallow steps, violet lanterns, webbing across the lintel,
  a `The Webbed Stair` sign, and a `LairGate` (`AreaGate`, `interior = true`) into
  `spider_lair.tscn`. The town's ground is one solid slab, so the stair cannot be
  dug into it: the arch stands at ground level and the gate at its mouth carries
  the player into the part that is actually underground. The spot is registered
  as a keep-clear circle so no tree grows through it. `_wild_cave_mouth()` builds
  a second way down at `WILD_CAVE_MOUTH = (-56, -62)`: the `Breathing Cleft`, a
  split in a low outcrop with cold blue lanterns, and a `WildCaveGate` into
  `wild_caves.tscn`.
- `features/interaction/stuffed_rabbit.gd` (`class_name StuffedRabbit extends
  StaticBody3D`) — Mister Rabbit, stitched from grey cloth with one red button
  eye, a patched belly and an ear sewn back on. He breathes (a 1.4 cm vertical
  swell), he turns to face anyone within 3.5 m and keeps facing them, and looking
  at him offers three lines about a toy that is warmer than it should be. Nothing
  explains it. E on him opens the dialogue window.
- `features/world/interiors/rooms/garden_cottage.tscn` — `MisterRabbit` sits
  beside `LittleEli`.
- `assets/audio/music/cave_theme.wav` + `tools/make_cave_theme.py` — a 28-second
  original cave loop: a low drone, a brown-noise breath, scattered water drips and
  two far rumbles. Every sustained tone completes a whole number of cycles in
  28 s, so the loop has no click; the first and last 40 ms are tapered against
  any DC offset. Synthesised, not sampled.
- `tests/gathering_smoke.gd` — grew to **347 checks**. New checks: a lane is one
  welded `ArrayMesh`; each of the nine town villagers wanders with at least four
  points; at least four village folk wander their own green; the Spider Mother is
  gone from `Villagers` and a `LairGate` into `spider_lair.tscn` stands in her old
  spot; a `WildCaveGate` into `wild_caves.tscn` opens out past the old cottages;
  fog is dangerous, drains memory and silk, and summons a creature; the lair keeps
  its seed and holds the Mother with an abdomen, legs and a head; two wild cave
  visits produce different seeds; and Mister Rabbit is interactable, named when
  looked at, and built from more than one part.

- `features/world/world_state.gd` — **`class_name WorldState`**, the town's
  memory and the foundation of the reactive-world pass. A static service like
  `QuestLog`/`Ledger`/`BossRewards` (no autoload), saved as `world.state` and
  cleared by `Game.new_game()`. It holds four things:
  - **quest outcomes** — `record_outcome(quest_id, outcome)` writes one outcome
    per quest, once, and refuses a second one. Five outcomes ship:
    `completed`, `failed`, `ignored`, `refused`, `abandoned`. *Ignored* is
    deliberately distinct from *failed*: a failed quest is a story beat, an
    ignored one is an absence.
  - **facts** — `set_fact(id, true|false)` stores an explicit `false`, so "the
    player was told and said no" is different from "nobody ever asked" (an
    absent fact). `get_fact(id, fallback)` reads it.
  - **counters** — `add_counter`/`set_counter` for small tallies such as
    `days_untended`.
  - **people** — `remember(person_id, deed, delta)` adjusts that villager's
    trust (-5…5) and records the newest deed (`helped`, `refused`, `lied`,
    `stole`, `neglected`, `returned`), plus a town-wide **mood** (-20…20) with
    the words Quiet / Easy / Flourishing / Uneasy / Grieving.
  It follows `BossRewards`: **record the outcome, derive the reaction**, so a
  reload cannot pay a reward twice. It emits no signals and pays nothing out;
  gameplay code decides what a fact means. The F3 overlay gained a `Town:` line
  (mood word, mood number, recorded outcomes) so the record is visible in play.
- `tests/world_state_smoke.tscn` / `.gd` — **91 checks**: a fresh state, the
  outcome rules (once only, no overwrite, unknown ids refused), the three-state
  facts, counters, trust/word/deed behaviour with clamping, the mood words and
  clamps, a real JSON round trip, and `SaveManager.build_save_dict()` /
  `apply_save()` (including an older save without a `state` block clearing the
  record). Prints `WORLD_STATE_SMOKE_OK`.

**The reactive town, first reactions.** `WorldState` now has readers:

- `features/world/world_state.gd` — accepts **two vocabularies**. The five quest
  outcomes stay a story vocabulary; a boss ending is its own small list
  (`slain`, `spared`, `released`, `restored`) checked by `is_known_outcome()`.
  Both are stored in the one record, so a boss and a quest are asked the same
  question, but `OUTCOMES` never offers a boss ending as a quest choice.
- `features/npc/quest_npc.gd` — reads the record. New `Manner` exports:
  `trust_high_lines`, `trust_low_lines`, `trust_high_at`, `trust_low_at`,
  `trust_on_complete`, `mood_on_complete`. `get_person_id()` returns
  `npc.<name>` (the same id the market's favor discount uses, so trust and price
  describe one person). `_greeting_lines()` picks high / low / plain, so a
  villager with no manner lines behaves exactly as before. Turning in a quest
  runs `_record_completion()`: the outcome, one point of trust, a little mood,
  and `Events.town_state_changed`. Auntie Bell, the Blind Seamstress and Thatch
  carry warm and cold lines in **both** their placements, with
  `trust_high_at = 1` — one errand is heard.
- `features/interaction/ledger_book.gd` — picking up Rowan's ledger records
  `quest.rowan_ledger` as `completed`, so a quest finished by reading is
  remembered like one finished by talking.
- `features/world/town/town_reactions.gd` — **`class_name TownReactions`**, a
  plain node in `scenes/town.tscn` (`TownReactions`, beside the notice board).
  Four code-built props are shown or hidden by rule: `market.lanterns`
  (mood ≥ 3), `market.empty_crates` (mood ≤ −3), `board.goods`
  (`fact.bounty.filled`) and `board.torn_notice` (`fact.bounty.ignored`). It
  re-reads the record on `Events.town_state_changed` and `Events.day_changed`
  and never per frame. Nothing here is saved: the props are decided by facts
  that already are. Each anchor is checked against the `world` collision layer
  before a prop is placed, so a stall moved onto a spot is reported instead of
  swallowing a crate.
- `features/quests/bounty_board.gd` — errands can now **lapse**. Each bounty has
  a stable `id`; `note_reading()` remembers the day the board was first read
  (silence is not neglect until someone has asked) and `check_lapsed()` marks an
  errand `ignored` in `WorldState` — once, ever — after `IGNORE_DAYS` (3) days,
  lowering the mood by one and setting `fact.bounty.ignored`. A lapsed notice
  reads "(unanswered)" in the panel and is coloured dull. `is_lapsed()`,
  `paid_days` and `seen_day` are saved.
- `features/ui/hud.gd` / `hud.tscn` — one extra `Label` in the existing
  `Vitals/HollowSymbols` row: `%TownLabel` reads `Town: Quiet|Easy|Flourishing|
  Uneasy|Grieving`. It refreshes on the existing 0.5 s clock tick *and* at once
  when `Events.town_state_changed` fires, so a turn-in is heard immediately.
- `core/autoload/save_manager.gd` — **save version 3** (v2 retired `world.bosses`, v3 adds item instance UIDs/levels). Boss outcomes moved from
  their own `world.bosses` block into `world.state.outcomes`;
  `_migrate_bosses_into_state()` **moves** the pairs (never copies), because an
  outcome recorded twice is how a boss pays twice. Version 1 files still load,
  and `apply_save()` still imports a legacy `bosses` block after the state block.
- `features/bosses/boss_rewards.gd` — kept as the boss-shaped door onto the same
  record: `complete()`/`has_outcome()`/`get_outcome()`/`save_data()`/
  `load_data()` now delegate to `WorldState`, and `reset()` clears boss outcomes
  only, so every existing caller and test keeps its meaning.
- `core/autoload/debug.gd` — an **F4 cheat console** (debug builds only) for
  testing reactions without replaying three days: `fact <id> <0|1>`,
  `clearfact <id>`, `trust <person> <+/-n>`, `mood <+/-n>`,
  `outcome <quest> <word>`, `reset`. It writes to `WorldState` and nothing else,
  so it can never invent an item or a scene change, and it pauses the tree while
  open (only if the tree was not already paused). F4 is `debug_cheats` in the
  Input Map.
- `core/autoload/events.gd` — `signal town_state_changed()`, no arguments: the
  record is the facts, and an event carrying them would tempt a listener to
  trust the event instead of the record.
- `tests/reactive_town_smoke.tscn` / `.gd` — **107 checks** covering every
  behaviour built on the record: trust greetings and the fallbacks, a turn-in
  recording outcome / trust / mood exactly once, the **refusal** path (offered
  only with an errand in progress, leaving the journal without completing,
  recording `refused`, costing trust and mood once, never offered again, and
  never available on a villager without `allows_refusal`), the **neglected
  garden** (a tended bed yields three mushrooms and returns a seed; the same bed
  yields two once `fact.bounty.ignored` is set), the four market props following
  mood and facts, an errand lapsing once and never twice (and a restored board
  remembering it), the version-1 to version-3 migration and the boss-shaped
  round trip, every cheat command including the refusal to overwrite an outcome
  and the `day` jump, and the `WorldState.get_people()` view Field Notes reads.
  It runs entirely in memory and writes no save slot. Prints
  `REACTIVE_TOWN_SMOKE_OK`.
- `tests/gathering_smoke.gd` — grew to **416 checks**; it now also asserts the
  town carries a `TownReactions` node whose four props all found clear floor in
  the real market.
- `features/npc/quest_npc.gd` — the **refusal** half: `allows_refusal`,
  `refuse_lines`, `refused_after_lines`, `trust_on_refuse` (−2) and
  `mood_on_refuse` (−1). `can_refuse()` is true only while the errand is in
  progress, `get_secondary_interaction_text()` returns `Refuse the errand`, and
  `secondary_interact()` abandons the quest, records `refused`, remembers the
  deed and lowers trust and mood once. `_respond()` checks the recorded refusal
  first, so a refused errand is never offered a second time.
- `features/quests/quest_log.gd` — `abandon(id)` gives up on an active quest
  without marking it complete, so "the player said no" is stored as a refusal
  rather than as a failure.
- `features/interaction/interaction_component.gd` / `features/player/player_controller.gd`
  — the **second verb**. `secondary_interact()` calls the looked-at target's
  optional `secondary_interact()` and returns whether it was handled; the
  prompt appends `[Right Click] <verb>` with the key name read from the Input
  Map. `PlayerController` consumes the `block` press only when the interaction
  handled it, so a boss that reads `block` is unaffected.
- `features/world/town/garden_plot.gd` — `YIELD` (3), `NEGLECTED_YIELD` (2) and
  `NEGLECT_FACT` (`fact.bounty.ignored`); `is_neglected()` reads the fact. A
  neglected bed still returns the seed, so it is thinner rather than dead.
- `features/ui/field_notes.gd` — the **Remembered** section under the rooms,
  read from `WorldState.get_people()` and shown as `Auntie Bell  helped  (Warm)`.
  `_person_name()` turns `npc.auntie_bell` into a readable name and
  `_deed_text()` gives the empty deed the word `noticed`.
- `features/world/world_clock.gd` / `core/autoload/debug.gd` — `set_day()`
  (clamped to day 1) and the F4 `day <n>` cheat, so a three-day lapse can be
  watched in a playtest. It moves the calendar only; the board must be read
  again for `check_lapsed()` to run.
- `features/interaction/ledger_book.gd` — `owner_person_id` (`npc.fern`) and
  `completion_trust` (1), so a quest finished by reading still earns the person
  who asked a point of trust.
- `features/quests/bounty_board.gd` — the first **story notice**: Sister
  Holloway's `quest.chapel_bell` (The Bell Rope) sits under the four repeatable
  bounties. Reading the board starts it and records its own seen day;
  `IGNORE_DAYS` (3) lapses it once (Holloway trust −1, mood −1), and right-click
  refuses it (trust −2, mood −1) through the same second-verb grammar as an NPC
  errand. The panel names all four states instead of hiding the row.
- `features/npc/chapel_keeper.gd` — Sister Holloway keeps her ordinary
  `QuestNpc` greeting and one-time gift, and only steps in while the errand is
  active: two Hearth-Silk Thread complete it. Completion writes the `WorldState`
  outcome, trust +2, mood +1, and three facts (`fact.chapel_bell.rings`,
  `fact.chapel_crypt.open`, `fact.silk_candle.recipe_known`). It deliberately
  does **not** set `offers_quest`, so her flower gift and manner are preserved.
- `features/npc/recipe_broker.gd` — the Crow Collector sells the silk-candle
  recipe for 40 coins when the errand ended ignored or refused. Right-click
  buys it, so the recipe is more expensive rather than lost.
- `data/items/silk_candle.tres` + `data/recipes/silk_candle.tres` — a consumable
  that repairs 15 silk. `RecipeData.required_fact` and `CraftingStation` keep it
  hidden until `fact.silk_candle.recipe_known` is set.
- `features/world/interiors/rooms/chapel_crypt.tscn` + `.gd` — the undercroft:
  a chest of two silk candles and one memory stone. `crypt_door.gd` in the
  chapel shows a floor slab and opens a real `AreaGate` only when
  `fact.chapel_crypt.open` is set; `chapel_bell.gd` shows the cut rope and rings
  the repaired bell. Both poll the fact, because saves are applied after the
  scene loads.
- **Equipment roles, not a damage ladder.** `ItemData` gained `attack_reach`,
  `stamina_multiplier`, `move_speed_bonus` and `spore_resist`.
  `EquipmentComponent` exposes them; `PlayerCombat` applies reach and swing
  cost, `PlayerController` adds the outfit's speed (clamped at 1 m/s), and
  `SporeBloom` scales its damage by spore resistance. Iron Sword 12 damage;
  Iron Spear 9 with +1.2 m reach; Bone Daggers 7 at 0.65 stamina; Stonebreaker
  Hammer 20 at 1.8; the existing Iron Dagger now costs 0.7.
- **Armour is one whole outfit** (`BODY`), not five pieces. Mossweave: 2 armour,
  +0.8 m/s; Iron Plate: 9 armour, −0.8 m/s; Marrow Silk: 5, +0.2; Mycelium: 5,
  −0.1, 0.6 spore resistance; Boneguard: 7, −0.4.
- **Gems** — `item.amethyst`, `emerald`, `ruby`, `sapphire`, `heartstone` are
  item definitions with values and currency tags. The existing vending machine
  is unchanged; a gem-tier economy is still deferred.
- **Sources:** six recipes (`iron_spear`, `stonebreaker_hammer`,
  `iron_plate_armor`, `mossweave_outfit`, `marrow_silk_armor`,
  `mycelium_armor`) live in the default bench list, with the metal three at the
  forge and the silk two at the loom. `tests/equipment_lab.tscn` is a
  **developer-only** room (F6) with five kit crates, a crafting bench and a
  stationary practice dummy; `scenes/test_room.tscn` still starts a new game
  with only the base kit.
- **Still not added:** shields and fishing/alchemy/grapple/spade tools. Each
  needs a system the project does not have yet, and a dead item is worse than a
  missing one. Bone Daggers and Boneguard Armour now come from the rare machine;
  the Memory Bow's "reveals memories" behaviour is still deferred.
- **Ranged combat ships.** `ItemData.EquipSlot.RANGED` is a second weapon slot.
  Hold right-click or the **right trigger** to aim: a code-built `DrawPose`
  appears in the hands (bow with nocked arrow, crossbow with bolt, staff with
  glowing head), the camera narrows, and movement drops to `aim_speed_scale`; the
  **mouse wheel** or the controller's shoulder buttons step the zoom between
  `zoom_steps` (55/40/28). Release to fire. In first person the pose includes
  articulated upper arm/forearm/hand nodes (`DrawRig`) whose transforms are
  driven by an **AnimationPlayer clip** (`RigAnim`, "draw") rather than per-frame
  edits; `assets/models/first_person_bow.glb` is an original **skinned** bow + arm
  built by `tools/make_bow_glb.gd`: primitive parts merged into a skinned mesh,
  weighted to a five-bone chain (`Root`, `Bow`, `String`, `Hand`, `Forearm`), with
  a `draw` clip animating the string and hand bone tracks. It is blockout art,
  not a hand-sculpted model, but the skin and skeleton are real. When the file
  exists, `PlayerRanged` instantiates it instead of the node rig and plays its
  `draw` animation. Replace the `.glb` with another rigged/skinned model and no
  code changes are needed; `assets/models/README.md` states the contract. `PlayerController` reads the right
  stick through a `gamepad_look_curve` (slow centre, faster edge), so controller
  aim is not raw axis speed.
  Controller defaults: **A jump, X interact, Y inventory, Start pause, Back
  toggle camera**, right stick look, shoulders zoom, right trigger aim/fire.
  Prompts show the controller glyph **texture** in the HUD when a pad is
  connected (the key label is used otherwise), including a second glyph for the
  second verb (`block`). The pause menu, dialogue window, shop header and rebind
  screen show controller glyph hints through `features/ui/controller_hint.gd`.
  The rebind screen shows the
  SVG glyph textures (`assets/icons/controller/` via `ControllerGlyphs`) beside
  each action and a live `StickGauge` whose amber ring is the deadzone.
  The pause menu's **Controller** rows expose **stick deadzone** and **aim
  assist**; the deadzone is applied to the right stick and aim assist pulls a
  shot toward the nearest living enemy inside a 6° cone and 24 m by the chosen
  fraction. The **Controls** button opens a full-screen rebinding screen
  (`features/ui/rebind_screen.gd`): choose an action, press a key or pad button,
  and `Settings.save_binding()` writes it to `settings.cfg` and applies it
  immediately. `reset_bindings()` restores the captured defaults.
  `features/combat/projectile.gd` is a code-built Area3D shot (arrow, bolt,
  spore) that damages enemies and stops on the world, playing a layered impact
  sound where it lands.
  `features/player/player_ranged.gd` (a `PlayerRanged` child) fires along the
  crosshair on the existing **`block`** action;
  `InteractionComponent.has_secondary_action()` yields the press to NPC refusals
  and kneeling bosses. Each weapon owns damage, range, cooldown, speed,
  projectile look and ammunition. Hunting Bow 10, Crossbow 18, Spore Staff 8
  (eats Heartspores), Memory Bow 12. Arrows and bolts are stackable ammo.
  Draw/release sounds are layered synthesis by `tools/make_bow_sfx.py` into
  `assets/audio/sfx/`, with separate impact layers, and play on the `SFX` bus.
- **Melee and enemy audio is layered too.** `PlayerCombat` plays a swing on every
  attack and `CombatAudio.play_at()` puts a hit sound at the target.
  `enemy.gd`, `marrow_hound.gd` and `fungal_lurker.gd` play hurt and death
  layers. All are synthesised by `tools/make_bow_sfx.py`, not recorded.
  `assets/audio/recorded/` ships **generated placeholders** with the expected
  names, so the recorded-file path is exercised; replacing any of them with a
  real recording is the upgrade: `AudioLibrary.resolve(name, fallback)` loads
  `assets/audio/recorded/<name>.wav` first and falls back to the synthesised
  clip. `assets/audio/recorded/README.md` lists the expected names.
- **Ambience has layers, not just loops.** `tools/make_ambience_layers.py` adds
  `rain_layer.wav` (a swell bed that plays only while `Weather` rains, stopped by
  `refresh_weather()`) and `wind_gust.wav` (a randomized day-time one-shot in
  `AmbientAudio`). The existing day/night, regional, river and bell beds are
  unchanged.
- **The Memory Bow scouts.** A hit from it calls `MemoryReveal.pulse()`, which
  briefly reveals nearby `thread_memory` / `root_memory` nodes even without
  Thread Sight or Root Listening. It never reads one: the matching lantern is
  still required, so the bow is a scout, not a shortcut.
- **World sources are real now.** The Stonebreaker Hammer waits in the Old Adit
  (`room.mine.hammer_chest`), the Hunting Bow in the Forest Edge Cottage, the
  Crossbow in the Abandoned House, the Spore Staff in the Myceliad Hollow, and
  **Bone Shards** in the Bone Meadow behind a bone arch far east of town. The
  Iron Spear, hammer, plate, mossweave, marrow, mycelium, Bone Daggers and
  Boneguard recipes are craftable; every chest is saveable.
- **Gem economy, with tabs.** `VendingMachine` now has category tabs
  (Supplies / Trinkets / Weapons / Armour / Rare / **Exchange**) in the same
  panel. Gems drop from the caves (`WildCaves` seams and a new Old Adit amethyst
  seam), the Guardian rewards include Heartstones, and the machine spends
  Amethyst, Emerald, Ruby, Sapphire and Heartstone on arrows, bolts, weapons,
  outfits and the rare Memory Bow/Bone Daggers. The Exchange tab sells gems back
  for coins at rates deliberately below the buy price, with **Sell 1 / x5 / All**
  buttons; cards show item icons and the panel shows the coin balance. The UI is
  a **separate full-screen scene** (`features/ui/shop_screen.tscn` + `.gd`):
  category sidebar, a two-column card grid, and a side detail pane with
  description, price, stock, a **comparison line** ("Damage 12 → 9") and a Buy
  button. Cards carry item-description tooltips. The comparison covers damage,
  ranged damage, armour, reach, stamina cost, move bonus, spore resistance,
  ranged cooldown and ammunition, previews the worn copy's smith level and
  enchantment against the shop copy (+0, none), warns that the worn charm stays
  on the old piece, and adds **Utility** lines (heals, silk repair, anchors,
  enchant, memory shot, ammo) and a **Set** line. Sets live in
  `features/inventory/set_bonuses.gd`: each set has a **2-piece** and a
  **4-piece** tier of totals, and the worn pieces are counted across main hand,
  body, ranged and tool. Marrow, Myceliad and Bone each have four craftable
  pieces, so the top tier is reachable. `VendingMachine` keeps the
  logic and connects the screen's `buy_requested`, `sell_requested`,
  `unlock_requested` and `close_requested` signals.
- **Per-instance smith upgrades, with a legacy fallback.** `features/crafting/smithy_upgrade.gd`
  on the forge's `SmithyBench` upgrades the **worn instance** when it carries a
  UID, for 2 Iron Ore plus rising coins (max 3). `InventoryComponent` stores
  `{"uid", "level", "enchant"}` per unique stack, `EquipmentComponent` carries
  that instance through equip/unequip/save, and `HUD` shows `+N`. Old saves and
  UID-less gear keep the per-type `upgrade.<item.id>` counter as a base quality,
  so nothing breaks; E tempers weapons, right-click reinforces armour.
- **Per-instance enchantments.** `features/inventory/enchantments.gd` defines
  **Hearth** (+3 damage, weapon), **Ward** (+2 armour, outfit) and **Wind**
  (+0.4 m/s, outfit). `item.enchant_*` scrolls are consumables; using one applies
  it to the matching equipped slot (`PlayerController.use_item`), consumes the
  scroll, and stores the enchant in that instance's meta. It travels through
  equip/unequip/save and is sold in the machine's Rare tab and stocked in the
  lab. The **Charm Table** (`features/crafting/enchant_bench.gd`) in the old loom
  tower is the dedicated enchanter: it applies/replaces a scroll for 5 coins,
  returns the old scroll when there is room, and removes a charm for 15 coins
  (returning its scroll). **Mistress Vell**, the Charm Peddler, stands beside it
  and opens the table through her own dialogue: she quotes a price that improves
  with her trust (base 5/15, down to 2/9) and the table uses those negotiated
  prices. **Right-clicking her** is the counter-offer: each day she hears one
  haggle round per point of trust (up to three), each round shaving one coin off
  both prices, and the reduced price survives the conversation because she
  re-quotes from the day's rounds. At trust 0 she refuses in dialogue.
- **The Bone Warden** stands in the meadow (`BoneWarden` in
  `bone_meadow.tscn`) and offers `quest.bone_warden`: one Heartstone for the
  **Marrow Blade** (14 damage, 0.3 m reach, 0.9 stamina) and 30 coins. The
  Heartstone is in the meadow chest, so the follow-up is reachable in the same
  visit.
- **The Bone Meadow.** `features/world/cave/bone_meadow.tscn` + `.gd` is an
  authored pale field ringed by bone ridges, with four bone-shard gathering
  nodes, dead trees, a heartstone chest, two **Marrow Hounds** and an exit back
  through the gate. It is reached via `TownRealm._bone_meadow()` at `(150, 40)`
  and is the source for `item.bone_shard`, the Bone Daggers and Boneguard Armour
  recipes. `MarrowHound` (`features/world/cave/marrow_hound.gd`) is a simple
  four-legged melee enemy that drops shards and stays dead across saves.
  **Master Orrin** at the forge offers `quest.bone_forge`: six Bone Shards for
  a Boneguard Armour. **The Bone Warden** offers the follow-up Heartstone errand
  for the Marrow Blade.
- **Thatch's apiary.** `TownRealm._apiary()` builds a small bee yard beside the
  Hive Tower (`APIARY := Vector2(68.5, -42.5)`, east of the tower at `(61, 0,
  -38)`) and a short `PathToApiary` spur from the tower door to its gate. Inside
  the post-and-rail fence, left open on the approach side: four stacked
  `_bee_hive()` boxes facing the walkway, two straw skeps on stone plinths, a
  work table with a smoker, bellows, a spare frame and a bucket, a stone water
  trough, a `Thatch's Apiary` board outside the gate on the side the spur
  arrives, and `ApiaryBees` (one `CPUParticles3D`). It is **scenery with
  collision, not a harvest system**: honey is still traded at the Hive Tower,
  the market machine and Thatch's dialogue. The post stands behind the board
  and its 0.07 m is narrower than the board's face, so the post cannot show a
  strip through the painted name.
- **The meadow flowers are a palette, not one white sprite.** `FLOWER_TINTS`
  holds eight colours. `_flower_texture()` recolours the one painted bloom at
  load time — only pale petals and the yellow hue band are touched, so stem and
  leaf stay green — and `_flower_palette()` caches one texture per colour. All
  colour work runs on a **separate RNG stream** (`_flower_rng`, seeded
  `seed_value + 7919`), and the additions go through `_flower_billboard()`
  rather than `_rng`, so every generated tree, prop and rock stays exactly where
  it was. `_flower_patches()` grows 2–4 same-colour clumps in the meadow,
  `_verge_flowers()` mixes clumps into every lane verge, and the ground-art
  batcher groups by `texture.get_instance_id()` (not by `resource_path`, which
  is empty for a runtime image), so each colour is still one `MultiMesh`
  draw call.
- **A wicker basket of teeth** — `features/interaction/teeth_basket.gd`
  (`class_name TeethBasket extends StaticBody3D`, layer 17, group
  `interactable`) sits on the desk in `rowans_house.tscn` (`_rowan_manor()` →
  `_teeth_basket(Vector3(4.85, 0.78, -4.0))`). Sixteen teeth are spaced on a
  golden angle inside a lidless tapered bowl so their crowns stand above the
  rim, three lie loose on the desk, and they are four kinds (`incisor`,
  `canine`, `premolar`, `molar`) in seven crown colours with a browner shared
  root. Materials are shared per colour, so the whole basket is a handful of
  draw calls. **Flavour only:** it opens three lines through
  `Events.dialogue_requested` and saves nothing.
- **The crafting bench files its recipes on shelves.**
  `CraftingStation.CATEGORIES` (`Weapons`, `Ranged`, `Armour`, `Tools`,
  `Provisions`, `Wares`) drives a `ShelfTabs` row above a `RecipeScroll`, and a
  recipe's shelf is **derived from the item it makes** by `_category_of()` (kind
  plus equip slot), so a new `.tres` files itself with no second table. A shelf
  with nothing on it gets no tab, and the first non-empty shelf is opened
  automatically. Every row is built once and hidden or shown by
  `_apply_shelf()`, so `_list` still holds **all** rows (the potion suite reads
  them) and switching tabs costs no rebuild. `_refresh()` removes rows with
  `remove_child()` before `queue_free()`, because deferred deletion left stale
  disabled buttons in a list refreshed in the same frame.

**The progression system (2026-11-17)** now uses the user's two choices:
**points-and-use** skills and **unique** boss abilities. `Progression` keeps
XP → level → skill points as before, but its `SKILL_DEFS` now holds **36 skills
in five branches** (movement, survival, combat, stealth/awareness, Hollow
knowledge), each with a `practice` counter that must be filled by real play
before points can buy a rank; rank 2 asks for twice the practice, and two skills
have prerequisites. New practice counters (`world.progression.practice`) are
banked by the player controller (jumps, controlled falls, double-tap bursts,
metres walked, seconds moving quietly, wading, stamina), combat (melee hits,
every fourth swing, armoured/weakpoint/low-health/stagger hits), the health
component (surviving hits), potions, and gathering. Ordinary skills are
**passive and always on** once bought. Unique boss abilities are permanent,
never cost points, and occupy a **two-slot active loadout**; using a slotted
ability builds mastery, which the reward caches read. Every boss ending still
grants the same ability through `BossRewards`, so a spared or restored boss is
never punished. Killing the same creature type repeatedly now pays less XP
(20% less per kill down to a 10% floor) until the in-game day changes — bounties,
quests and boss rewards use plain `add_xp()` and are never scaled. All of this
is additive inside `world.progression`; older saves load with empty practice,
abilities and kill counts, so no save-version bump was needed. The Skills tab
of `LedgerShopPanel` shows the five branches, each row's status
(Practice X/Y / points / Requires / Known) and the slotted abilities. The F4
console gained `practice`, `ability`, `point` and `xp` cheats for testing.

Still deferred: the wider shop economy (one counter exists), the five magic
branches, and spells beyond Recall. Four named teachers exist (the Blind
Seamstress, Thatch, Corin Vale, Silas Graye) and the Anchor spell ships, but the
wider magic tree does not.

The reactive-world pass now has the **foundation and its first reactions**: the
record remembers, a villager's manner reads it, a turn-in and a lapsed errand
write to it, a refusal is a real ending, a neglected garden pays less, the market
changes by it, the HUD speaks it, and Field Notes lists it. Still to build, in
this order: the **notice board's multi-outcome story** (one completion path and
one neglect path that end differently; the board was chosen because it already
has stable ids, a lapse rule and world facts), the **unlock layer** (a place and
a recipe opened by an outcome), and the **spoken-word layer** (now unblocked:
everyone in the Hollow can say the words, and the voice layer must stay optional
beside a keyboard/controller equivalent; see section 16).

The project folder path contains a space (`rpg game`). This is harmless; do not
rename or move it without permission.

---

## 4. Architecture

### 4.1 Style

Use **feature-first folders**, **component composition**, **data-driven Resources**, and a **thin service layer**.

Do not build deep inheritance trees. Do not create one giant `player.gd` or `game.gd`.

```text
Player (CharacterBody3D)
├── CollisionShape3D
├── Visual (Node3D)
├── CameraRig (Node3D)
│   ├── FirstPersonCamera (Camera3D)
│   └── ThirdPersonArm (SpringArm3D)
│       └── ThirdPersonCamera (Camera3D)
├── HealthComponent
├── StatsComponent
├── InventoryComponent
├── InteractionComponent
├── StateMachine
└── AnimationTree
```

Each component:

- owns exactly one responsibility,
- exposes a small public API,
- announces changes with signals,
- never reaches into unrelated branches of the scene tree.

### 4.2 Layers

```text
┌──────────────────────────────────────────┐
│ UI / Input                               │
│ HUD, menus, prompts, keybinds            │
└──────────────────┬───────────────────────┘
                   │ commands (method calls)
┌──────────────────▼───────────────────────┐
│ Gameplay features                        │
│ player, combat, inventory, quests, AI    │
└──────────────────┬───────────────────────┘
                   │ facts (signals / events)
┌──────────────────▼───────────────────────┐
│ Core services                            │
│ Events, Game, SceneRouter, Save, Settings│
└──────────────────┬───────────────────────┘
                   │
┌──────────────────▼───────────────────────┐
│ Data definitions + world content         │
│ Items, quests, NPCs, regions, loot       │
└──────────────────────────────────────────┘
```

### 4.3 Folder structure

```text
res://
├── AGENTS.md
├── README.md
├── project.godot
├── .gitignore
├── assets/
│   ├── models/
│   ├── textures/
│   ├── audio/
│   ├── fonts/
│   └── animations/
├── core/
│   ├── autoload/          # events.gd, game.gd, scene_router.gd, ...
│   ├── state/             # game state machine
│   ├── save/              # saveable contract, migrations
│   └── utils/             # IDs, helpers, validation
├── features/
│   ├── player/
│   ├── interaction/
│   ├── stats/
│   ├── combat/
│   ├── inventory/
│   ├── ai/
│   ├── npc/
│   ├── dialogue/
│   ├── quests/
│   ├── world/             # chunks, spawners, time, saveables
│   └── ui/                # HUD, menus, screens
├── data/
│   ├── items/             # .tres item definitions
│   ├── quests/
│   ├── npcs/
│   ├── abilities/
│   └── loot/
├── scenes/
│   ├── boot.tscn
│   ├── main_menu.tscn
│   └── test_room.tscn
├── ui/
│   └── theme/
└── tests/
```

Each feature folder contains its own scenes, scripts, components, and resources. Put things where they belong, not in a generic `scripts/` dump.

### 4.4 Planned autoloads

Only these six are approved initially. Do not add more without discussion.

| Autoload | Responsibility | Must NOT do |
|---|---|---|
| `Events` | Typed signal declarations only | Hold state or gameplay logic |
| `Game` | Run state, new game, pause, quit to menu | Know specific level nodes |
| `SceneRouter` | Scene changes, fades, loading screen | Own gameplay |
| `SaveManager` | Save slots, serialization, migrations | Know about UI |
| `Settings` | Load/save/apply configuration | Make gameplay decisions |
| `Debug` | Overlay, console, cheats | Remain active in release builds |

Planned public contracts:

```gdscript
# Game
func new_game(slot: int = 0) -> void
func save_game(slot: int = 0) -> bool
func load_game(slot: int = 0) -> bool
func pause_game() -> void
func resume_game() -> void
func toggle_pause() -> void
func quit_to_menu() -> void

# SceneRouter
func goto_scene(path: String, fade: bool = true) -> void
func reload_current() -> void

# SaveManager
func save_slot(slot: int) -> bool
func load_slot(slot: int) -> bool
func has_slot(slot: int) -> bool
func delete_slot(slot: int) -> bool

# Settings
func get_setting(key: StringName, default: Variant = null) -> Variant
func set_setting(key: StringName, value: Variant) -> void
func apply_all() -> void
func save_settings() -> bool
```

Autoloads may call downward into services. They must not reach into a gameplay scene's children.

### 4.5 Data-driven content

Use `Resource` definitions (`.tres`) for content:

- `ItemData` — id, name, icon, model, stack size, value, tags
- `AbilityData` — cost, cooldown, animation, effect
- `QuestData` — objectives, prerequisites, rewards
- `NPCDefinition` — id, scene, schedule, dialogue
- `LootTable` — weighted drops

Keep **definitions** separate from **runtime state**:

- `ItemData` describes an iron sword.
- `InventoryComponent` stores how many the player owns.
- `QuestData` describes requirements.
- `QuestLog` stores progress.

Never hard-code item stats, quest text, or loot tables inside gameplay scripts.

### 4.6 State ownership

Every piece of mutable state has exactly one owner.

| State | Owner |
|---|---|
| Health | `HealthComponent` |
| Inventory | `InventoryComponent` |
| Equipment | `EquipmentComponent` |
| Player input | `PlayerController` |
| Quest progress | `QuestLog` |
| World time | `WorldClock` service |
| Opened containers | Container's persistent save state |
| Pause state | `Game` |
| Camera mode | Player camera rig |
| UI visibility | UI controller, driven by signals |

---

## 5. Naming conventions

| Kind | Convention | Example |
|---|---|---|
| Files and folders | `snake_case` | `health_component.gd`, `test_room.tscn` |
| Classes | `PascalCase` | `class_name HealthComponent` |
| Node names | `PascalCase` | `CameraRig`, `InteractionPrompt` |
| Functions and variables | `snake_case` | `take_damage()`, `move_speed` |
| Private members | leading underscore | `_current_target` |
| Constants | `SCREAMING_SNAKE_CASE` | `MAX_HEALTH` |
| Signals | past tense, `snake_case` | `health_changed`, `item_added` |
| Groups | lowercase, singular role | `player`, `enemy`, `interactable`, `saveable` |
| Content IDs | namespaced `snake_case` | `item.iron_sword`, `quest.smith_intro`, `npc.blacksmith` |
| Collision layers | named, never bare numbers in code | `world`, `player`, `enemy` |

Additional rules:

- Use `StringName` for IDs and action names.
- Use `%UniqueName` for scene-unique nodes instead of long `get_node()` paths.
- Cache node references with `@onready` or `@export`; do not search the tree every frame.
- Avoid abbreviations except widely understood ones (`ui`, `id`, `npc`, `fx`).
- Do not put spaces in new file names.

---

## 6. Communication rules

### 6.1 Decision table

| Situation | Use | Example |
|---|---|---|
| Child notifies parent | Signal | `HealthComponent.health_changed` |
| Owner commands child | Direct method call | `inventory.add_item(id, 1)` |
| Unrelated systems react | Event bus signal | `Events.item_collected` |
| UI displays state | Subscribe to signals | HUD listens to `stats_changed` |
| UI requests action | Command method | `game.toggle_pause()` |
| Save references object | Stable ID | `"chest.smith_01"` |
| Long operation | `await` / signal | Threaded scene load |

### 6.2 Rules

1. **Signals go up, calls go down.** A component notifies its owner; the owner commands its children.
2. **The event bus carries facts, not requests.** Events are past tense and have no return value.
3. **Never use the event bus to fetch state.** Read state from its owner through a command or query method.
4. **UI never owns the truth.** It displays and requests; gameplay decides.
5. **Save files use stable IDs, never `NodePath`s or scene paths.**
6. **Do not emit an event from a listener of that same event.**
7. **Do not add an event until at least one producer and one consumer exist.**
8. **Disconnect signals when the listener is freed.** Use `CONNECT_ONE_SHOT` where appropriate.
9. **Keep signal arguments small and typed.** More than three arguments usually means a data object is needed.
10. **Sibling systems communicate through their owner or the event bus**, not by reaching sideways with `get_parent()`.

### 6.3 Example flow: opening a chest

```text
Player presses Interact
  -> InteractionComponent finds the chest
  -> Chest.open() checks whether it is already open
  -> Chest calls InventoryComponent.add_item("item.iron_sword", 1)
  -> Inventory emits item_added
       -> HUD updates
       -> Events.item_collected is emitted
            -> QuestSystem updates an objective
            -> Audio plays a pickup sound
  -> Chest emits Events.container_opened("chest.smith_01")
  -> SaveManager marks that chest dirty for the next autosave
```

The UI never queries the chest. The quest system never reaches into the inventory. The save system does not walk the whole scene tree every frame.

### 6.4 Anti-patterns

- `get_node("../../Player")` from inside a component
- UI directly changing health or inventory
- Event bus request/response
- Saving `NodePath`s
- One giant `player.gd` or `game.gd`
- Vague signals with six arguments
- Per-frame event emissions
- Circular signal loops

---

## 7. Player and camera rules

- Use one `Player` scene for both perspectives. Do not create separate first-person and third-person player scenes.
- New games start in **first person**. Pressing **V** toggles to third person and back.
- The player is a `CharacterBody3D` with a capsule collision shape.
- Movement is camera-relative.
- **Third person:** `SpringArm3D` handles camera collision; the camera must not clip through walls.
- **First person:** camera sits at the head; hide the head/body meshes appropriately without changing collision.
- Toggling perspective must preserve position, yaw, and pitch. No teleporting and no snap to a different location.
- Mouse capture is enabled only during gameplay. Menus and pause release the cursor.
- Input action for toggling perspective: `toggle_camera`, bound to **V**.
- Locomotion: **Left Shift** crouches; running is a **double-tap of forward** (hold the second press to keep running). The `sprint` action still exists but has no key of its own, so tests and controllers can drive it directly.
- Holding **Space** keeps jumping (the next hop starts on landing) and each hop costs stamina, so hopping stops when stamina runs out.
- Crouching lowers the camera and movement speed only; the collision shape height is unchanged, so crouching cannot wedge the player in geometry.
- Support keyboard/mouse first; controller support is planned but not required in Phase 0 or 1.
- Do not hard-code keys in scripts. Use the Input Map.

### World structure

- Exteriors stream in chunks around the player. Do not build one giant open-world scene.
- Interiors are separate scenes entered through load doors.
- World time is global and continues across scene changes.
- Every persistent world object needs a stable save ID.
- Do not remove or rename a stable ID after content exists without a save migration.

---

## 8. Save system rules

### 8.1 Contract

Persistent objects join the `saveable` group and implement:

```gdscript
func get_save_id() -> StringName
func save_data() -> Dictionary
func load_data(data: Dictionary) -> void
```

`SaveManager` collects save data from saveable objects and writes it by ID.

### 8.2 Requirements

- Save format started at **version 1** and includes a `version` field; the
  current format is **version 3** (boss outcomes moved from `world.bosses` into
  `world.state.outcomes`, and version 1 files are migrated on read).
- Every format change requires a migration function and a round-trip test.
- Use JSON so saves are human-readable and debuggable.
- Write atomically: write to a temporary file, then rename.
- Save to `user://saves/slot_<n>/`.
- Save only persistent state. Do not save transient state such as current velocity, particle positions, or UI hover states.
- Never save `NodePath`s or scene file paths. Save stable IDs.
- Autosave on major transitions, rest/wait, and manual save. Never autosave every frame.
  *Phase 3 note:* only manual save from the pause menu exists so far. Autosave
  needs its own slot first so it cannot overwrite a manual save; it is deferred.
- Do not save from inside a physics callback. Defer to the next idle frame.
- Keep save work under 100 ms, or move it to a thread later.

### 8.3 What must eventually persist

- Player position, stats, inventory, equipment, and perks
- Quest states and objectives
- Opened containers and taken loot
- Defeated enemies and respawn timers
- NPC relationships, schedules, and current locations
- World time and weather
- Discovered locations and map markers
- Player-owned property and stored items

---

## 9. Input and collision conventions

### 9.1 Planned input actions

```text
move_forward, move_back, move_left, move_right
look_left, look_right, look_up, look_down   (or mouse motion)
jump, sprint, crouch
interact, attack, block, dodge
cast_spell, cast_anchor
toggle_camera
inventory, journal, map, pause
field_notes
quick_save, quick_load
debug_toggle
debug_cheats
heavy_attack
```

On 2026-11-17 the two actions the points-and-use tree needed were bound:
**`dodge`** (planned from the start) to **Q** / pad B, and **`heavy_attack`** to
**G** / pad right bumper. Reason: Quick Step and Heavy Strikes must be usable in
ordinary play, and holding a key is the only honest way to express a charged
strike. No existing binding was changed — F was already the flashlight, so G
was chosen. Both actions are read through the Input Map, never by raw keycode.

On 2026-11-22 the user explicitly approved four more actions for the quick bar:
**`quick_slot_1`–`quick_slot_4`**, bound to the number row **1/2/3/4**. Reason:
the four ToolBelt slots needed to be usable, and number keys are the natural
mapping. Slot 1 equips a weapon, 2 a tool, 3 armour and 4 uses the first
consumable — all from the bag, so nothing is spent when the bag has no match.
No pad binding was added in this pass (the user chose keyboard only), and no
existing binding changed. On 2026-11-23 those seven newer actions (dodge,
heavy attack, use tool and the four quick slots) were added to the Controls
screen's rebindable list, and the screen learned to capture mouse buttons and
to refuse a binding already used by another action. No binding itself changed.
On 2026-11-23 `debug_toggle` and `debug_cheats` joined that list as well, so a
laptop whose F-keys are brightness/media keys can move them to usable keys;
`Debug._input()` ignores debug keys outside `PLAYING` so rebinding one of them
does not fire the overlay or the cheat console at the same time.
This is the only Input Map addition since F4.

`debug_cheats` (**F4**) was added on 2026-11-15 and was the first action outside
the original list. Reason: a town that remembers what the player did **and did
not** do cannot be tested by hand without either replaying days of play or
editing a save file, and the console is small enough to be one `LineEdit`. It is
debug-build only, writes to `WorldState` and nothing else, and pauses the tree
while open.

`block` (**right mouse**) gained a second, non-combat job on 2026-11-15: it is
the **second verb** for whatever is being looked at. `InteractionComponent`
calls the target's optional `secondary_interact()` and only consumes the press
when something handled it. Today the only user is Thatch's errand, where
right-clicking him refuses the request, and the prompt says so (`[Right Click]
Refuse the errand`). A target with no second verb behaves exactly as before, and
a boss fight that reads `block` still receives it whenever no interaction
claimed the press. No new input action was needed.

Rules:

- All rebindable actions live in the Input Map.
- Use `Input.is_action_pressed()` / `Input.get_vector()`.
- Do not read raw keycodes in gameplay code.
- UI uses Godot's built-in `ui_*` actions.
- Default bindings are TBD; do not invent a final control scheme without approval.

### 9.2 Planned 3D collision layers

| Layer | Name | Purpose |
|---|---|---|
| 1 | `world` | Static level geometry |
| 2 | `player` | Player body |
| 3 | `enemy` | Hostile actors |
| 4 | `npc` | Friendly/neutral actors |
| 5 | `interactable` | Doors, chests, pickups |
| 6 | `projectile` | Arrows, spells |
| 7 | `trigger` | Scripted volumes |
| 8 | `water` | Water volumes |
| 9 | `camera_blocker` | Third-person camera collision |
| 10 | `debris` | Ragdolls, physics props |

Keep the layer meanings stable. Changing them later breaks scenes and masks.

---

## 10. Performance rules

### 10.1 Soft budgets

| Metric | Target |
|---|---|
| Frame time | 16.6 ms (60 FPS) |
| Gameplay logic | < 4 ms |
| Physics | < 4 ms |
| Rendering | < 8 ms |
| Draw calls | < 500 preferred, < 1000 hard |
| Active nodes per region | < 5000 soft cap |
| Shadow-casting lights nearby | 1–4 |
| AI repath interval | >= 0.25 s, staggered |

These are guidelines. Measure before optimizing.

### 10.2 Required habits

- No `get_node()`, `find_child()`, or group scans inside `_process` / `_physics_process`.
- Cache references with `@onready` or `@export`.
- Use `_process` only for continuous work. Use timers, signals, or a scheduler for everything else.
- Use `_physics_process` for movement and physics.
- Pool frequently spawned objects: projectiles, loot, VFX.
- Throttle AI and navigation updates; stagger agents across frames.
- Disable offscreen AI, animation, and audio with `VisibleOnScreenNotifier3D`.
- Use `visibility_range` for LOD and `MultiMeshInstance3D` for repeated props/foliage.
- Bake occlusion for interiors where appropriate.
- Load large scenes with `ResourceLoader.load_threaded_request()`, not blocking `load()`.
- Compress textures and enable mipmaps. Use appropriate import presets.
- Type your GDScript variables and function signatures.
- Use `StringName` for IDs and action names.
- Do not allocate dictionaries/arrays every frame in hot paths.
- Keep UI updates signal-driven; never rebuild UI every frame.
- Profile with **Debugger → Profiler** and **Monitors**. Use the F3 overlay during playtests.

### 10.3 Project-specific risks

- Forward+ is the most expensive renderer. Test the Mobile renderer early if low-end hardware matters.
- D3D12 is configured for Windows. Keep Vulkan as a fallback if driver issues appear.
- Jolt is fast, but thousands of static colliders still need simple shapes and spatial partitioning.
- `canvas_items` stretch scales UI, while 3D renders at native resolution. High-resolution displays cost more GPU.
- A large open world must stream. Never load all regions at once.

---

## 11. Testing and validation

The Godot CLI was not found on PATH during project setup. Use the editor's **F5**, or provide the executable path for headless checks.

### Manual smoke test

Before reporting a task complete:

1. Open the project in Godot 4.7.2.
2. Run the main scene with **F5**.
3. Check the **Output** panel for errors and warnings.
4. Check **Debugger → Monitors** for orphan nodes and rising memory.
5. Exercise the feature being changed.
6. Exercise the previous phase's core flow to catch regressions.
7. Save, quit, relaunch, and load if the change touches persistence.

### Phase 0 acceptance criteria

- Boot scene → main menu → test room works.
- New Game, Continue (disabled or functional), Settings, and Quit are present.
- Escape pauses and releases the mouse; resuming recaptures it.
- Settings persist after restart.
- F3 debug overlay shows FPS, position, and current game state.
- No errors or warnings in the Output panel.
- Git is initialized and `.godot/` is ignored.
- `icon.svg` exists or the reference is removed.

### Phase 1 acceptance criteria

- Walk, sprint, jump, and gravity feel stable.
- First/third-person toggle preserves position and look direction.
- Camera does not clip through walls in third person.
- Interaction prompt appears for a door and a chest.
- A door opens and a chest gives an item.
- Scene transition uses a fade/loading screen.
- Pause menu works during gameplay.

### Phase 2 acceptance criteria

- A chest puts its item into the player's inventory; the toast names the item.
- **I** opens an inventory that lists stacks; Equip/Use acts on the selection.
- Equipping the iron sword raises damage; equipping armor raises armor value.
- Left click swings, costs stamina, and damages an enemy in front of you.
- The enemy notices the player inside 6 m, chases, and hits in melee.
- Armor reduces incoming damage; the HUD bars follow health and stamina.
- Three swings with the equipped sword defeat the enemy.
- Drunk potions heal and are consumed.

### Phase 3 acceptance criteria

- Esc → **Save Game** writes a slot; **Load Game** restores the same moment.
- Reloading restores the player's position, health, stamina, inventory, and equipment.
- Opened chests, opened doors, and defeated enemies stay that way after loading.
- The HUD clock shows a day and time that matches the save.
- **Continue** on the main menu loads the newest save or autosave.
- A corrupt or future-version save is rejected without crashing.
- Chunks stream in and out of range without a hitch.
- **F5** quick saves and **F9** quick loads; an autosave never overwrites a
  manual save.
- Walking through the room's back door reaches the town exterior and the stone
  arch returns inside, keeping inventory and opened objects.
- The town's `Realm` node builds the surroundings in one scene: biome floors to
  the north, east, and south, roads, rivers, two lakes, the ocean, and the two
  outlying villages.
- Walking past the authored ground is survivable rather than fatal.

### Verification commands

```text
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/phase0_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/phase1_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/phase2_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/phase3_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/gathering_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/magic_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/world_state_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/reactive_town_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/progression_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/web_below_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/ui_pause_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/character_creation_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/ui_style_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/localization_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/phase4_leftovers_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/phase5_ux_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/boss_quests_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/lore_pass_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/modern_layer_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/story_opening_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/lore_batch2_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/story_batch3_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/story_batch4_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/lore_database_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/world_locations_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/guns_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/gun_upgrades_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/bee_cycle_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/graveyard_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/new_content_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/death_screen_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/seasons_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/crime_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/property_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/ui_layers_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/horse_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/factions_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/marriage_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/final_ending_smoke.tscn
Godot_v4.7.2-stable_win64_console.exe --headless --path . tests/performance_baseline.tscn
```

Each must print its own `PHASE0_SMOKE_OK` / `PHASE1_SMOKE_OK` / `PHASE2_SMOKE_OK` /
`PHASE3_SMOKE_OK`, and the content suites print `GATHERING_SMOKE_OK` /
`MAGIC_SMOKE_OK`, and the reactive-world suites print `WORLD_STATE_SMOKE_OK` /
`REACTIVE_TOWN_SMOKE_OK`. The reactive-town suite (107 checks) runs entirely in
memory and covers every behaviour built on the record: trust-based greetings and
their fallbacks, a turn-in recording outcome/trust/mood once, the refusal verb
(trust and mood falling, the errand leaving the journal without being
completed, and never being offered again), the neglected garden's smaller crop,
the market props following mood and facts, an errand lapsing once and never
twice, the version-1 to version-3 save migration, every F4 cheat command
(including the `day` jump), and the people view Field Notes reads. The
magic suite builds a bare scene from the real player, HUD
and memory-stone scenes: it checks the Ledger, memory/silk/anchoring, the
memory-honey recipe, the HUD symbols, a contained Recall, a leaking Recall, the
refusal paths, and the save round-trip. This pass added **Anchor** (a tooth spent
for a held guard, its refusals, the HUD's held mark, a thin-silk Recall that does
not leak while anchored, and the guard lapsing) and the **four curricula**: the
Seamstress's five lessons in order, each reward, the dialogue speaker, the lesson
marker counting down and disappearing, the discovery at the end, a full bag
refusing the gift without marking the lesson, the retry once there is room, the
repeat line, one lesson driven from Thatch, Corin Vale and Silas Graye each, the
shared totals, and the curriculum surviving a `QuestLog` round-trip.
The Phase 1 test loads the real test room and drives the player: camera toggle,
camera collision, walk, sprint, jump, gravity, door, chest, HUD, fade overlay,
and pause. The Phase 2 test loads the same room and covers item definitions, the
item database, stacking and capacity, equip/unequip, health, stamina, chest loot
reaching the inventory, the inventory panel, enemy aggro and damage, armor
reduction, sword swings killing the enemy, and drinking a potion. The Phase 3
test covers the world clock, the version-3 save format, the slot model,
`newest_slot()` selection, quicksave and autosave isolation (temporarily backing
up and restoring slots 0 and 1), the saveable contract, a write/read/apply round
trip, corrupt and future-version saves, chunk streaming from fixtures,
`chunk_origin` placement, the room's exit gate, the HUD clock, the pause-menu
save/load buttons, and the town scene itself (a `Realm` node now supplies the
surroundings instead of a separate overworld scene).
The gathering suite grew to 416 checks: the atlas path and flower textures, the
realm's lanes, the dressed bench and its lantern, the well/bounty/garden payouts,
the opal and brooch, hidden-memory and village-lore flags, wading speed, the
minimap and a `WorldMap` round-trip, the four ambience files, day/night loop
switching, the river loop, the painted coin's transparency, the `field_notes`
action, `ExplorationLog` and `MovementStats` round-trips, and Field Notes
opening and closing. An earlier pass added rooms counted by scene (including the
"counted once" rule, an unlisted room's prettified title and the save
round-trip), a written line per place, all three bench kinds dressed differently
with their own lamp and tools, the calendar's rain and mist days matched against
the town's live weather, both regional ambience beds, the town's and the main
menu's music beds riding the `Music` bus, the ambience volume setting, the three
pause-menu sound rows, and Bell's counter (full price for a stranger, coins
taken, favor earned, a cheaper regular price, an empty purse, and a full bag
costing nothing). This pass added the Field Notes **lessons row**, and the three
new teachers in the town and their night placements (Thatch's beekeeper cottage
and Corin Vale's tooth house), including that Thatch's flower quest survives.

New `class_name` scripts are registered from `.godot/global_script_class_cache.cfg`,
which only the editor writes. After adding one, open the project in the editor
once (or run `--headless --editor --quit`), otherwise a headless test fails with
`Identifier "<ClassName>" not declared in the current scope`.

### Future automation

- Add GUT or gdUnit4 only with approval.
- Priority tests: save/load round-trip, save migrations, inventory add/remove, quest objective progression.
- Do not add a test framework before Phase 5 unless requested.

---

## 12. Roadmap and phase gates

| Phase | Goal | Effort | Status |
|---|---|---|---|
| 0 | Foundations: repo, folders, boot flow, services, input, pause, settings, debug | S | **Implemented — accepted 2026-11-23** |
| 1 | Walking skeleton: player, both cameras, interaction, doors/chests, transitions | M | **Implemented — accepted 2026-11-23** |
| 2 | Core RPG loop: items, inventory, equipment, stats, combat, one enemy, HUD | L | **Implemented — accepted 2026-11-23** |
| 3 | Persistence and world: save/load, chunks, time, persistent objects | L | **Implemented — accepted 2026-11-23** |
| 4 | Sandbox life: NPC schedules, dialogue, quests, shops, crafting | XL | **Implemented — accepted 2026-11-23** (villagers, schedules, dialogue, quests, shops, crafting, magic, reactive town, boss content) |
| 5 | Content and UX: menus, character creation, keybinds, audio, localization | L | **Implemented — accepted 2026-11-23** (menus, style, character creation, menu pausing, keybinds, quick slots, UI sounds, localization pipeline) |
| 6 | Performance and release: profiling, LOD, pooling, export, QA | M | **In progress — baseline measurement** |
| 7 | Scale: more regions, quests, abilities, tests, tooling | Ongoing | **In progress — first activities slice** (fishing + Ledger investigation, 2026-11-27) |

**Phase gate rule:** do not start the next phase until the current phase's acceptance criteria pass and the user explicitly approves.

The first playable target is a **vertical slice**: one room, one NPC, one chest, one sword, one quest, save/load, and a pause menu. If that loop is solid, the world can scale.

---

## 13. Definition of done

Every task must satisfy:

- The project runs and the changed feature works.
- No new errors or warnings in the Output panel.
- No regressions in earlier phases.
- Naming and folder conventions are followed.
- No unrelated files were changed.
- New architecture decisions are recorded in this file.
- The final report lists changed files and exact test steps.

### Required report format

1. **What changed** — one short paragraph.
2. **Why** — the reason and any tradeoffs.
3. **Files changed** — exact paths.
4. **How to test** — numbered steps.
5. **Known limitations** — anything unfinished or risky.
6. **Next step** — what should happen next, without starting it.

---

## 14. Working with the user

The user is a beginner. Adapt explanations accordingly:

- Explain **what** and **why**, not just **how**.
- Define jargon the first time it appears.
- Prefer small, working milestones over large unfinished systems.
- Give numbered, reproducible test steps.
- Do not dump huge diffs or hundreds of lines without context.
- Warn before any change that touches many files or existing work.
- Ask before architectural changes, new dependencies, or scope expansion.
- Never pretend something was tested if it was not.

---

## 15. Decision log

| Date | Decision |
|---|---|
| 2026-10-31 | Project is 3D. |
| 2026-10-31 | Design reference is Skyrim-style open-world sandbox RPG. |
| 2026-10-31 | First-person and third-person cameras, toggleable at runtime. |
| 2026-10-31 | Single-player only. No networking. |
| 2026-10-31 | GDScript with static typing; no C# for now. |
| 2026-10-31 | Forward+ renderer and Jolt Physics retained. |
| 2026-10-31 | Feature-first architecture with component composition and data-driven Resources. |
| 2026-10-31 | Six initial autoloads approved: Events, Game, SceneRouter, SaveManager, Settings, Debug. |
| 2026-10-31 | `toggle_camera` is bound to **V** by default. |
| 2026-10-31 | New games start in **first person**; V toggles to third person and back. |
| 2026-10-31 | Phase 0 foundations implemented; smoke test added at `tests/phase0_smoke.tscn`. |
| 2026-10-31 | One `Player` scene serves both perspectives; third person uses a `SpringArm3D` with a sphere shape. |
| 2026-10-31 | Interaction ray starts at the player's head and follows the active camera; reach is 3 m. |
| 2026-10-31 | The crosshair is hidden in third person because the player's body blocks it; the `[E]` prompt still shows. |
| 2026-10-31 | Doors and chests sit on collision layers `world` + `interactable` (mask value 17). |
| 2026-10-31 | The Phase 1 chest is a placeholder: it notifies the HUD but does not yet grant inventory items. |
| 2026-10-31 | Phase 1 implemented; smoke test added at `tests/phase1_smoke.tscn`. |
| 2026-10-31 | `AGENTS.md` created. |
| 2026-11-01 | Player body is a primitive humanoid placeholder (torso, head, arms, legs) under `Visual/Model`, animated by an `AnimationPlayer` with `idle`/`walk`/`run`/`jump`. Clips live in `player.tscn` and are selected by `player_controller.gd` from speed and airborne state; the animation only drives `Visual`, never the `Head` camera pivot. |
| 2026-11-01 | Godot Editor MCP addon (v2026.10.20.1) installed at `addons/godot_mcp/` and enabled; server registered project-scoped in `opencode.json`. Tool-only, no runtime dependency, no game code references it. |
| 2026-11-01 | `project.godot` lost its explicit `[audio] buses/default_bus_layout` line when Godot saved after the plugin was enabled. Harmless: the engine default is the same `res://default_bus_layout.tres`; all six buses verified intact by the Phase 0 smoke test. |
| 2026-11-01 | The Phase 1 door prompt assertion was made deterministic: the door swings -100 deg into the room, so it leaves the 3 m interaction ray mid-swing and a fixed-frame wait raced it. The prompt is now read immediately after `interact()`. |
| 2026-11-01 | Phase 2 uses one `ItemData` resource with `Kind` and `EquipSlot` enums instead of a class per item type; inventory and UI stay generic. Splitting into subclasses is deferred until abilities need it. |
| 2026-11-01 | Items are looked up through a static `ItemDatabase` class of preloaded resources. No autoload was added (the six approved services are unchanged); add new items to `data/items/` and to the table. |
| 2026-11-01 | Phase 2 implements stamina only. Magicka is deferred until spells exist so the HUD does not show a dead resource. |
| 2026-11-01 | Armor is a flat damage reduction (`maxf(damage - armor, 1.0)`), not a percentage. Percentage mitigation waits for the full stat system. |
| 2026-11-01 | Melee swings use a sphere sweep (2.4 m reach, 0.8 m radius) instead of a ray: a swing should be forgiving to aim and a ray can slip past a thin capsule. |
| 2026-11-01 | The inventory panel does not pause the game. It calls `player.set_ui_blocked(true)` and releases the mouse, so it cannot conflict with the pause menu. |
| 2026-11-01 | `player_combat.gd` lives beside `player_controller.gd` rather than inside it, so the controller stays about movement and cameras. `PlayerController` gained a `class_name` so the HUD and combat script can be typed instead of using `CharacterBody3D`. |
| 2026-11-01 | The player collision mask changed from `world` (1) to `world + enemy` (5) so the player body and the enemy collide; the enemy body uses layer `enemy` and mask `world + player` (3). |
| 2026-11-01 | Chests resolve their `loot_id` through `ItemDatabase` and call the interactor's `add_item()`. If the inventory is full the chest stays closed, so loot is never lost silently. Chest `loot_name` was removed in favour of the definition's `display_name`. |
| 2026-11-01 | Phase 2 implemented; smoke test added at `tests/phase2_smoke.tscn` (129 checks). |
| 2026-11-02 | Phase 3 implemented. Saves are version-1 JSON at `user://saves/slot_<n>/save.json`, written to a temp file and renamed into place. |
| 2026-11-02 | `WorldClock` is a static `class_name` service, not a seventh autoload: one world per process, and `Game` owns the decision to advance it. |
| 2026-11-02 | The player root is the aggregate saveable (`player`); components expose `save_data`/`load_data` and never write files. Chests, doors, and enemies carry an exported `save_id` set in the scene. |
| 2026-11-02 | A save taken at the instant of death reloads at 1 HP rather than leaving the player permanently dead. |
| 2026-11-02 | `Game.load_game()` reads the slot, reloads the recorded scene, then applies. Callers must not `await` it from a scene that the load replaces; the coroutine lives on the `Game` autoload instead. |
| 2026-11-02 | Chunk streaming is `ChunkManager` (`chunk_<x>_<z>.tscn`, threaded loads, 0.25 s timer). A missing file is remembered, not retried, so an absent chunk costs one check and no repeated I/O. |
| 2026-11-02 | Two save slots are enough for now: slot 0 is manual/quicksave, slot 1 is autosave. A separate autosave slot is what makes "autosave after every scene change" safe, because it can never overwrite a deliberate save. More slots wait for a save-slot UI. |
| 2026-11-02 | **F5** quicksaves slot 0 and **F9** quick loads, because a save system nobody can reach mid-playtest is not verifiable. Quick load picks the newest of the two slots rather than always slot 0. |
| 2026-11-02 | Autosave runs after a finished gameplay scene change (and after travel), never mid-frame. It is suppressed while `load_game()` or `travel_to()` is in flight, otherwise the intermediate state would be written over the destination. |
| 2026-11-02 | `Game.travel_to()` erases the outgoing player position/yaw/pitch from `world_state` and then records the arrival point, so an immediate autosave or quicksave in the new scene stores the spawn, not the old room's coordinates. |
| 2026-11-02 | `AreaGate` arms only after the player has been outside it. Without that rule, arriving inside a gate volume would immediately bounce the player back to the scene they just left. |
| 2026-11-02 | The exterior is its own `scenes/overworld.tscn` reached through the room's back door, not chunks bolted onto the interior. Interiors and exteriors stay separate scenes so the streaming system never has to reason about indoor geometry. |
| 2026-11-02 | Chunk content is a generated 3×3 meadow (32 m chunks, ground/rocks/trees) in `features/world/chunks/`. Placeholder content is generated by a throwaway script and deleted afterwards rather than hand-authored, so the layout stays reproducible and reviewable. |
| 2026-11-02 | The Phase 3 suite asserts the overworld's *existence and gate wiring* instead of `load()`ing it. Instantiating a second player and HUD inside the test process left resources alive at exit; the scene itself is verified by the headless boot check. |
| 2026-11-02 | Phase 3 smoke test added at `tests/phase3_smoke.tscn` (149 checks), with fixture chunks in `tests/fixtures/chunks/`. |
| 2026-11-03 | The exterior got four biomes inside Phase 3 rather than a new phase: plains (the original set, at the world origin), ice, desert, and ocean. Content, not architecture, so the phase gate stays closed. |
| 2026-11-03 | Biomes are separate chunk folders streamed by separate `ChunkManager` nodes with a `chunk_origin` offset, not one manager that switches sets. Adding a biome is then a folder plus a node, and the streaming code keeps no biome knowledge. |
| 2026-11-03 | The plains set keeps global chunk names (`chunk_-1_-1` … `chunk_1_1`) and a zero origin, so the committed Phase 3 content and its test did not have to move. Only the new folders use local `0…2` names. |
| 2026-11-03 | The ocean is wading-depth water over a sand floor rather than real swimming. A seabed 0.35 m down plus a translucent water sheet gives the biome its look without a water volume, breath meter, or swim state. |
| 2026-11-03 | `overworld.gd` teleports the player back to the spawn pad below `fall_limit`. The four biome quadrants do not tile an infinite plane, so the empty edge has to be survivable before the world can grow. |
| 2026-11-03 | Biome chunk scenes are generated by a throwaway `tools/generate_biomes.gd` (seeded per chunk coordinate) and the script is deleted. Same reasoning as the first meadow: reproducible layout, no generator left in the project. |
| 2026-11-06 | Movement feel: **Left Shift** crouches (the old shift `sprint` key is cleared), running is a double-tap of forward held to keep running, and holding jump hops continuously at 12 stamina per hop. Crouching changes speed and camera height only, never the collision capsule, so it cannot trap the player. |
| 2026-11-06 | Phase 4 content starts with one reusable `Npc` scene rather than a system per character: exported colours and accessories make each villager distinct, and one waypoint list makes Fern a wanderer. Villagers are placed in the town outside their homes for now; moving them indoors and giving them schedules waits for the interior/schedule pass. |
| 2026-11-06 | Villager talk is a one-line bark through `Events.notification_requested` (the existing HUD toast), not a dialogue panel. This keeps the NPC slice small and avoids inventing dialogue UI before the writing exists. |
| 2026-11-06 | The reference map is copied to `assets/maps/mycelgrove_hollow_map.png`. The original in `tests/` is left untouched; the copy is the one future work should be checked against. |
| 2026-11-06 | The map screen is one child of the HUD, not a node repeated per scene, so every gameplay scene gets **M** for free. It blocks the player like the inventory instead of pausing, and it consumes Esc while open so Esc closes the map rather than stacking the pause menu underneath. |
| 2026-11-06 | The map's "You are here" tag reuses the town generator's map-to-world conversion (`x = (px - 656) * 0.14`, `z = (py - 600) * 0.14`) in reverse. It only shows in `town.tscn`; the room, overworld, and interiors do not share that map. |
| 2026-11-06 | The four named villagers moved inside their own interiors (bakery, Rowan's house, yew cottage, beekeeper cottage). |
| 2026-11-06 | Day/night schedule: each of those four villagers has a home placement active 18:00–08:00 and a daytime placement active 08:00–18:00. Inactive placements hide and clear their collision layer rather than being freed, so there is no teleporting or scene spawning. Crossing midnight is handled by the window wrapping. Thatch adds a daytime waypoint loop between the Honeyed Way and the Hive Tower. |
| 2026-11-06 | Dialogue is a HUD-owned window fed by `Events.dialogue_requested(speaker, role, lines)`; `Npc.interact` is the only producer and no longer emits a toast. One line shows at a time so the panel stays small and readable, with **E**/**Space** to advance and **Esc** to close. It blocks the player like the inventory and suppresses the map and inventory while open. |
| 2026-11-07 | The 2D character art lives in `assets/from_2d/` (sprites, `frames/*.tres`, materials, source sheets). `Npc.sprite_frames` draws a villager as a camera-facing `AnimatedSprite3D` billboard scaled to 1.9 m instead of the primitive body; `sprite_texture` is the static fallback and the primitive stays if neither is set. Auntie Bell, Rowan, the Blind Seamstress, and Fern use frames in the town and in their interiors. Thatch has no 2D art yet, so he keeps the primitive body. |
| 2026-11-07 | Rowan's and the seamstress's crops carried an opaque dark backdrop from the source sheet, so new `rowan_cut.png` and `seamstress_cut.png` copies are flood-filled to transparency and the frames point at those. The original `rowan.png` / `seamstress.png` stay untouched. |
| 2026-11-07 | The player's third-person body is the Fern billboard (`Visual/Portrait`); the primitive `Visual/Model` parts are hidden rather than deleted so the locomotion clips and a future rigged model still have their targets. `player_controller.gd` already hides `Visual` in first person, so the billboard never blocks the first-person camera. |
| 2026-11-09 | The separate overworld is gone. `scenes/overworld.tscn`, `features/world/overworld.gd`, and the ice/desert/ocean chunk folders were deleted, and `scenes/town.tscn` grew a `Realm` node (`TownRealm`). One continuous place beats two scenes joined by a gate: the player never hits a load door just to see the forest, and the town can keep its own roads, river, and sky. `ChunkManager` stays in the project because the Phase 3 fixtures still exercise it. |
| 2026-11-09 | The world around the town is generated at runtime by `TownRealm`, not by regenerating `tools/build_town.gd` output. Regenerating the town would have rewritten `town.tscn` (39 interiors, villagers, gates, save ids). Content that grows around existing content should be additive. |
| 2026-11-09 | Two outlying villages (Willowmere by the west lake, Thornwake in the deep forest) are placed as house clusters inside the realm, not as separate scenes. The user's request for "other towns" left the count open; two is enough to prove the world is inhabited without inventing quest content for a third. **Superseded later the same day:** both were renamed and relocated — see the Ashfall/Thornridge rows below. |
| 2026-11-09 | Draw-call cost is controlled with `MultiMeshInstance3D` batches: far forest, ground art (rocks, mushrooms, flowers, ferns, stumps), reeds, and dead trees are batched, so a meadow of flowers is one draw call. Only roadside and village trees are `TownProp` with colliders. `TownParts.merge_children()` now also merges `TownRibbon` strips. The town dropped from 4485 to 2648 nodes and the realm from 514 to 238 children. |
| 2026-11-09 | The imported 2D testing house became the `hollow_house` layout, with upright billboard furniture and a chest that opts into the new sprite skin (`use_sprite`). The town's 39 doors already had interiors, so `hollow_house.tscn` currently has no door pointing at it; it is kept as the reference for the layout and the Guest encounter. |
| 2026-11-09 | Rowan's house is `rowan_manor` (13 × 9.5 m) and Auntie Bell's is `cafe` (14 × 10 m). Partitions are built from absolute door-gap coordinates (`_partition_z`/`_partition_x`) so a doorway can be lined up with a piece of furniture by reading one number. |
| 2026-11-09 | Bell's schedule moved: she is behind the café counter **08:00–18:00** and in the private back room at night, instead of the old reverse window. A shopkeeper should be present while the shop is open. Two scheduled customers (`mossy_villager` 08–13, `little_eli` 12–18) demonstrate "customers come and go" with the existing schedule system rather than a new crowd system. |
| 2026-11-09 | The café's private room is kept out of reach by architecture, not a lock: its only door is off the service aisle behind the counter. Locked doors need a key/lock system that does not exist yet. **Superseded later the same day:** the room now has a `LockedDoor` and the key is a quest reward — see below. |
| 2026-11-09 | `mossy_villager.png` carried an opaque dark backdrop. A corner flood-fill produced `mossy_villager_cut.png` and the frames resource points at it, matching the earlier Rowan/seamstress cut-outs. The original PNG is untouched. |
| 2026-11-09 | The two outlying villages were renamed and relocated: **Ashfall** at `(20, -300)` in the northern bog, and **Thornridge** at `(330, 30)` in the eastern rock hills (the spelling "Thornridge" was chosen over "Thorneidge"). The west lake stays as a plain lake named `WestLake`. Content is still built at runtime by `TownRealm`, not by regenerating the town. |
| 2026-11-09 | Villages are repainted patches of the region they sit in, not new biomes: Ashfall uses an ash-grey/bog-mud green over the arctic floor with pools, reeds, dead snags, and violet lanterns; Thornridge uses slate and rust over the desert floor with rock, thorn scrub, standing stones, and a dry gully with a low stone bridge on the EastRoad. Repainting keeps the world continuous and avoids a seventh and eighth biome floor. |
| 2026-11-09 | Ten `GradientTexture2D` cross-fade quads blend the region floors at their borders (one per border) instead of a shader. The gradient holds the source colour across the border and fades it out over the second half of the band. Cheap, visible in the editor, and it needs no material plumbing. |
| 2026-11-09 | Each village got three enterable interiors, reached through `AreaGate` nodes created at runtime under `Realm`. The town's authored `Gates` node is left alone, so `town.tscn` and its 39 interiors stay byte-identical. Only the first three houses per village get a gate and a pale stone sill; the rest stay scenery. |
| 2026-11-09 | Village villagers use the existing `Npc` scene with primitive bodies and no 2D frames: two per village on a 15 m wander ring. New art for four minor characters was not worth the pipeline cost, and the primitive body already reads at village distance. |
| 2026-11-09 | Village flags are drawn into an `ImageTexture` at runtime (`_banner_mesh` / `_banner_material` / `_ash_emblem` / `_thorn_emblem`) rather than shipped as PNGs. Symbol and palette live next to the village data, and no new import step is needed. The cloth faces the green and is merged only when a second mesh shares its material. |
| 2026-11-09 | The café's private back room now has a real `LockedDoor` at the service aisle. The key, `item.bakery_key`, is granted by Auntie Bell at the Sporebread turn-in through `QuestNpc.extra_reward_item`, is never consumed, and the door saves its `unlocked` state. A lock that needs a key is a better gate than furniture placement, and it teaches one item/reward/save loop without a new system. |
| 2026-11-09 | The storybook map grows village cards at runtime from `TownRealm.VILLAGES` instead of drawing them into the PNG. The map art stays the town plan; the roads-out-of-town cards carry name, mood, symbol, and flag swatches. Outside the map's world bounds the "You are here" tag hides and the footer names the nearest village. |
| 2026-11-09 | Village ground layers are stacked by explicit height: region floor `0.022`, rim rings `0.023-0.027`, village green top `0.030`, paths `0.048`, lane `0.052`, gully `0.042`, door sills `0.070`. The gully was invisible at first because it sat exactly at the green's top surface, so any new village ground must be placed against this stack. |
| 2026-11-11 | **Mana is the outsiders' word** for the Hollow's capacity for supernatural exchange, not a substance. Magic is borrowed (prepared honey = memory), contained (silk), anchored (teeth), and accounted for (the Ledger). Ordinary honey stays food; only prepared honey is spell fuel. |
| 2026-11-11 | The first magic slice is **Recall only**. Memory charge reuses the existing mana pool (`max_mana`, `mana_changed`, the save key `"mana"`) so old saves and the bed keep working; `get_memory()` / `spend_memory()` are the readable aliases. Silk and anchoring are new state beside it on `StatsComponent`. |
| 2026-11-11 | Silk is a **containment cap**, not a second mana pool: it is not spent by Recall and does not regenerate. A cast below 20 silk still succeeds but leaks 10 imbalance. A refused cast never consumes the honey dose. |
| 2026-11-11 | Teeth are **anchors**, not currency: `anchoring` is a small slot count (`max_anchoring = 3`) and a tooth is never the ordinary cost of a spell. Recall costs none. |
| 2026-11-11 | The **Ledger** is a static service (`class_name Ledger`, no autoload) saved in `world.ledger` with imbalance 0–100 and a debt dictionary. The HUD shows one word (Balanced / Thin / Watched), not a fourth bar. |
| 2026-11-11 | The memory stone's **E** interaction and the **R** key share one `SpellCaster.try_recall()` path, so there is one cost and one rule. The stone holds a title and a paragraph, is repeatable, and builds its visual in code. |
| 2026-11-11 | **R** is `cast_spell` in the Input Map. No existing action used physical key 82. |
| 2026-11-11 | Magic smoke test added at `tests/magic_smoke.tscn` (78 checks); `tests/gathering_smoke.gd` also asserts `Realm/CaveMemoryStone` and the player's SpellCaster. |
| 2026-11-11 | Building nameplates moved from the roof to a door-level `DoorPlate`. `owner_name` and `is_home` are exported on `TownBuilding`; an unowned home reads `Empty`. The player is **Rowan**; **Fern is an NPC**. The game stays single-player. |
| 2026-11-11 | The market vending machine is built from the `zones.txt` note: a dark cabinet with unlabelled selections, woken by **one** odd coin (a one-time key, consumed). It takes **sea glass and pale gemstones**, both mined in the Old Adit, and sells moss-covered rocks, small opals, mushrooms to plant, tiny sacks of dirt, faux ivory brooches and a gnome statue. **Teeth stay out**: they are anchors for magic, not pocket change. Payment is taken only after the goods fit in the bag, so a full inventory never eats sea glass. |
| 2026-11-11 | The odd coin sits in Rowan's own house rather than being handed out by an NPC, so the machine's key is discovered by looking around your own home (lore: "the strange one that's been in your family for years"). `QuestNpc` gift behaviour is untouched. |
| 2026-11-12 | Dirt and cobble lanes are cut from `Fantasy Village Path Tileset Atlas.png` into `path_dirt.png` / `path_cobble.png`. Lanes are **additive to the authored town**: `TownRealm._paths()` draws ribbons on the realm ground rather than regenerating `town.tscn`, so the 39 interiors, villagers, gates, and save ids stay byte-identical. |
| 2026-11-12 | Flower variety comes from three atlas path-edge clusters keyed to transparency, mixed with the original single flower in `_verge_flowers()`. Variety is a texture choice, not a new scatter system. |
| 2026-11-12 | The `WorldMap` is a static service (`class_name WorldMap`, no autoload), matching `WorldClock`/`QuestLog`. Fog is a dictionary of 16 m squares persisted in `world.map`; the minimap is one HUD child that redraws on the existing 0.5 s clock tick so it costs no per-frame draw. |
| 2026-11-12 | Rivers are **wading**, not walls (`RiverWade`, `speed_scale` 0.55). The river sheets have always been walkable, and blocking them would soft-lock anyone who fell in; slowing the player keeps bridges meaningful without that risk. Bridges may read as slightly heavy while wading, which is acceptable for a feel pass. |
| 2026-11-12 | Wells (`LoreWell`) and hidden memory stones pay **once** under a `QuestLog` flag, and refuse to burn the flag when nothing fits in the bag. Exploration rewards are lore first, loot second. |
| 2026-11-12 | The notice board's four bounties are **repeatable** and scale a small coin bonus every five completions, so foraging keeps a use after the quests end. |
| 2026-11-12 | The two vended trinkets became real consumables (`restore_silk`, `grant_anchoring`) instead of flavour items, so every vending-machine trade has a use. The opal mends torn silk; the faux ivory brooch grants one anchor slot — a lie the Hollow accepts. |
| 2026-11-12 | The crafting bench is dressed in code (a `Bench` node under the existing station) rather than imported as a model. The shipped box mesh is hidden, not deleted, so a future asset can replace the bench without touching the interaction code. |
| 2026-11-12 | `gathering_smoke` grew to 176 checks: path/flower textures, realm lanes, the bench, well payout, bounty payout, garden growth and harvest, opal/brooch use, hidden-memory flags, wading speed, the minimap node, and a `WorldMap` save round-trip. |
| 2026-11-12 | The workbench is dressed further rather than modelled: planks with gaps, splayed legs, a vice with a turning handle, a tool rail, a leaning saw, a lit lantern with one small `OmniLight3D`, and a stool. Still no art import, and the shipped box stays hidden so a real model can replace it later. |
| 2026-11-12 | The Odd Coin is drawn with Pillow (96 × 96, zig-zag silver rim, gold face, engraved spider, wear and a soft shadow) and the SVG icon was redrawn to match. The coin is the machine's identity, so it should not look like a generic token. |
| 2026-11-12 | `MovementStats` and `ExplorationLog` are static services (no autoload), saved as `world.movement` and `world.exploration`, matching `WorldClock`/`QuestLog`/`Ledger`/`WorldMap`. Field Notes only reads them. |
| 2026-11-12 | The exploration checklist uses **ground circles checked on the HUD's 0.5 s tick**, not `Area3D` triggers, and runs only in `res://scenes/town.tscn`. Interiors place the player near the origin, so counting there would falsely tick the market; named interiors wait for a separate design. |
| 2026-11-12 | Field Notes is bound to **C** (`field_notes`). Key 67 was unused by every other action. It blocks the player and releases the mouse like the inventory, hides the minimap, and closes on **Esc**. |
| 2026-11-12 | Ambience is **original synthesis**, not recordings: `wind_soft`, `night_hum`, `river_flow`, and `bell_distant` are generated from filtered noise and sine partials, so there is no licensing question and no imitation of an artist. Day is wind, night is a drone with crickets and an occasional bell. |
| 2026-11-12 | `AmbientAudio` is a plain node in `scenes/town.tscn`, not a seventh autoload. `looped_wav()` duplicates the stream and sets `loop_mode`/`loop_end` at runtime, so WAV import settings cannot break looping. River loops are one positional player per `RiverWade`, at the polyline centre with `max_distance` 85 m. |
| 2026-11-12 | The outlying villages got their own lore rather than being scenery: one well and two hidden memory stones each, all paying once under `QuestLog` flags. Ashfall's well pays silk and its memories pay silk and honey; Thornridge's pays stone and its memories pay a gemstone and silk. Leaving the Hollow is now worth the walk. |
| 2026-11-12 | `gathering_smoke` grew to 212 checks, adding village wells/memories, the four ambience files, day/night switching, the river loop, bench parts and light, coin transparency, the `field_notes` action, both new services' round-trips, and Field Notes open/close. |
| 2026-11-13 | Interiors join Field Notes **by scene path, not by position**. Every interior spawns the player near the origin, so a circle test would tick the market square on every entry; the room id is `room.<file_basename>`, which is stable, saveable, and needs no node in any of the 39 interiors. Titles come from a small `ROOM_TITLES` table with a camel-case prettify fallback, so a new interior works before anyone names it. |
| 2026-11-13 | A first visit speaks its written line through the existing dialogue window as the speaker **"Field Notes"**, falling back to the toast when a conversation is already open. One line per place, written down once: a checklist tick alone reads like a chore counter, and the Hollow's voice is the reward. |
| 2026-11-13 | Music is a **plain `MusicPlayer` node in each scene**, not an autoload. An autoload would survive scene changes and need cross-fade logic it does not have yet; a per-scene node dies with its scene, which is exactly right for a menu theme and a town theme, and it keeps the six approved services at six. Both loops are original synthesis. |
| 2026-11-13 | Weather is **derived from the calendar** (`Weather.kind_for_day(day)`, `posmod(day, 7)`), not stored in the save. An old save therefore loads into the weather that day always had, and no format version change was needed. Rain is atmosphere only: it never slows or damages the player. |
| 2026-11-13 | `Weather` never touches the sun. It hands a calm fog density to `FogSurge.set_base_density()` and lets the surge own the light and the fog fade, because two systems writing `fog_density` and `light_energy` behind each other's back is how a clear day turns black. |
| 2026-11-13 | Regional ambience is **one extra player inside `AmbientAudio`**, chosen by the player's position against the same north/south/east bands as the realm's floors, not a system per biome. The base day/night loop keeps running underneath, so a region only tints the place rather than replacing it. Rain trims the base loop by 6 dB so weather is heard through the wind. |
| 2026-11-13 | Bell's counter is `VendorCounter`, deliberately **separate from `LedgerShopPanel`**. The market panel sells randomised upgrades to anyone; a counter belongs to a person, has a fixed list, and bends its prices with that person's favor. Coins stay in `Progression` and goods stay in the inventory, so the counter owns no state and needs no save id. |
| 2026-11-13 | Benches share one frame and differ only in **`station_kind`** (`market`/`forge`/`loom`), so a player recognises a workbench anywhere while Ashfall's forge and the loom tower stop reading as copies. `_bench_lamp()` is shared and parameterised, so each bench has its own light. The loom is a working station (thread, prepared honey), not a prop. |
| 2026-11-13 | Sound sliders live in the **pause menu**, built in code above Resume, rather than a new settings screen. Pausing is where a player already is, and turning ambience down is the likeliest reason to open settings in a game this quiet. Building the rows in code leaves the shipped scene layout and every `%UniqueName` in it untouched. |
| 2026-11-13 | The world audit became a throwaway tool (run, then deleted) rather than a shipped test. It proved: 0 gates pointing at a missing scene, 0 buried props, 0 crammed building pairs (footprint overlap > 25% of 45 authored buildings), and 0 buildings standing in a river measured against the real `RiverWade` segment boxes. The 16 "floating" hits were all deliberate (buildings on plinths, pickups hovering at 0.36 m, a character's shoulders), so nothing was moved: an audit that invents fixes is worse than no audit. |
| 2026-11-13 | `gathering_smoke` grew to 279 checks, adding rooms and written lines, three bench kinds, the weather calendar, regional ambience, both music beds, the ambience volume and pause-menu sound rows, and Bell's counter. |
| 2026-11-13 | **Q1–Q5 answered** (recorded in `Shared_Lore/OPEN_QUESTIONS.md`). Fern is a **false child grown stable**, with the **First Child as the deeper origin**; Fern is not literally the breach, and whether they are the same being stays **deliberately unanswered**. The ancient Delay Protocol (`DESIGNATION ASSIGNED: FERN`) is the deeper layer. The Spider Mother may know, the Ledger holds fragments, Elsby suspected, nobody has the complete answer, and "whether the First Child was ever just one child" stays open. The 1890s fog and the 1974 Fog Surge are **two separate events**. Rowan is **27**; the game's year stays unset so no scene names a year. All of Fern's names (Thimble, Fern, Thistlewind, Between, Patch) are canon. Thimble and Fern are **one child**, and Thimble came first with Elsby, before Rowan and the current villagers. |
| 2026-11-13 | The first named teacher is the **Blind Seamstress**, not a new character. Canon already gives her the teacher's actions — she stirs honey clockwise to stabilise memory, adds a Threadkeeper's silk thread before use, and sometimes asks for a tooth deposit — so inventing a new sage would have contradicted the established cast. She is `MagicTeacher extends QuestNpc`, placed on the street by day and in her cottage at night; the subclass keeps her existing `quest.seamstress_thread` and its rewards untouched. |
| 2026-11-13 | Teaching is **one lesson per conversation**, stored as `QuestLog` flags (`teach.<teacher_id>.<n>`), so the curriculum is remembered across saves and both placements of the Seamstress share it. A lesson with a gift is **not** marked taught when the bag is full, matching the chest/quest rule that loot is never silently lost. Lessons reward the rule they teach (two memory-honey doses, 30 silk, one tooth anchor, 10 imbalance relief), so the teacher is a working introduction to the existing systems, not a lore-only panel. |
| 2026-11-13 | The teacher's last lesson states only what she **knows and does not know**: Fern is a false child grown stable, the First Child may be the deeper origin, the names are all filed under one open account, and "I know what Fern is not. I do not know what they are." Elsby is called **"a scout"** and never gendered, because Q6 is still open. No year is spoken; the 1890s fog and the 1974 Surge are named as two different hungers. |
| 2026-11-13 | `magic_smoke` grew from 78 to **102 checks** with the teacher: the five lessons in order, each reward, the dialogue speaker, the save flag, a full bag refusing the gift without marking the lesson, the retry, and the curriculum's `QuestLog` round-trip. `gathering_smoke` grew from 279 to **284** by asserting that the street Seamstress is a `MagicTeacher`, that her thread quest survived, that the whole curriculum is present, and that the cottage placement carries the same script. |
| 2026-11-13 | Every curriculum now lives in `features/magic/magic_lessons.gd` (`class_name MagicLessons`, a static service, no autoload). Lessons are content constants; progress stays in `QuestLog` flags. `curriculum` picks the lesson list and `teacher_id` namespaces the save flags, so a scene can reuse a list under a different id. Adding a teacher is one dictionary entry plus a script override. |
| 2026-11-13 | The three further teachers are **existing villagers**, not new characters: Thatch already keeps the hive (memory fuel), Corin Vale is the Toothkeeper (a tooth is a name), and Silas Graye is the Debt Enforcer (the Ledger records). Each curriculum is three lessons and rewards what it teaches (memory, prepared honey, silk, anchors, Ledger relief). Thatch and the Seamstress keep their quests because `MagicTeacher` extends `QuestNpc` and runs the quest conversation first. |
| 2026-11-13 | **Anchor** is the second spell and the first one that spends a tooth: one anchor plus 10 memory buys `anchor_guard_seconds` (60 s) in which `StatsComponent.can_contain()` is true, so a thin-silk Recall cannot leak. The guard is **transient and never saved** — a tooth buys a moment, not a permanent stat — and the HUD Anchors row reads `(held)` while it lasts. A second cast while one holds is refused so two teeth cannot be wasted. |
| 2026-11-13 | An unfinished teacher wears a floating `LessonMarker` ("3 lessons") and a finished teacher repeats one line instead of falling silent, so a player can tell who still has something to teach. Completing the Seamstress's five lessons unlocks `discovery.what_she_knows`, which states only what she knows and does not know. |
| 2026-11-13 | The `_seamstress` and `_office` layouts gained a usable bed through `_bed_body()`; the Seamstress and Corin Vale now sleep in their own rooms and the player can rest there. `_hive` stays a workplace, because Thatch sleeps in the beekeeper cottage. |
| 2026-11-13 | `magic_smoke` grew from 102 to **143 checks** (Anchor and its refusals, the held mark, a leak-free anchored Recall, the guard lapsing, the marker, the discovery, the repeat line, and one lesson from each new teacher) and `gathering_smoke` from 284 to **299** (the Field Notes lessons row, the three town teachers, and the two night placements). |
| 2026-11-14 | **The Ledger escalates.** `Ledger.get_escalation()` is a whole-number tier (0 balanced, 1 thin, 2 watched, 3 full) and `get_escalation_scale()` adds 25% per tier. A `Guest` reads it **once on arrival**, so its health, damage and detection harden, and a Guest marked `answers_the_ledger = false` is a fixed encounter that cannot drift. The HUD speaks one line per **rising** tier; relief is silent. This is the first mechanical consequence of imbalance; forest intrusion and debt-driven change are still later. |
| 2026-11-14 | **Lore decisions recorded** in `Shared_Lore/OPEN_QUESTIONS.md`: the Seamstress's royal arc is fully canon (Q7); the 2D sprite is the true Guest and the 3D lunging enemy is **not** it, with its own name still open (Q8); Fern's Whisperwings are **bonded, occasionally separated, never entirely lost** (Q9); **Mossy is the Little-Made**, a constructed friend, not a villager — the café's "Mossy Villager" is a naming collision to rename before Mossy is built (Q11); **Thornridge** is the game spelling (Q10); the **Hollow Oak** stands in the village centre with a pavilion, not on the map yet (Q29); the two projects are one world and 2D content is to be **moved into this project with nothing deleted** (Q30); the lore copies stay (Q31). Q6 (Elsby's pronoun) and Q12 (Briarwell's Kit) remain open. |
| 2026-11-14 | **Fog surges are dangerous** (user decision: both effects). `FogSurge._haunt()` runs in the hold phase only: it drains memory charge and frays silk, and sends one `guest.tscn` creature out of the mist every 7 s up to three. A summon is only placed on open ground — `_mist_spot()` raycasts the floor and rejects spots already inside a collider — so nothing ever steps out of a wall and stands there. `dangerous = false` restores the old atmosphere-only behaviour, because a setting that can only be changed by deleting code is not a setting. |
| 2026-11-14 | **Caves are procedural, but the Old Adit is not.** `mine_cave.tscn` keeps its fixed seams, its `gather.cave.*` save ids and its tests, because those are content people have already saved against. The new `wild_caves.tscn` is a different cave on every entry: nothing inside it is saveable, since a cave that changes shape must not remember what was mined in a shape that no longer exists. `spider_lair.tscn` reuses the generator with a **fixed** seed, because a character's home should not move between visits. |
| 2026-11-14 | The cave generator is **overlapping circles, not corridors**. Each chamber's wall ring skips arcs that fall inside a neighbour, so two overlapping circles leave a passage instead of a wall. One rule, no corridor authoring, and it is impossible to generate a sealed room or a hole into empty space. Wall blocks are left unrotated because `TownParts.collision()` only makes axis-aligned shapes; matching art and collision matters more than a jagged outline. |
| 2026-11-14 | **Cave enemies are Ghost Spiders; surface mist creatures stay the Guest.** The two silhouettes say different things (creeping thing vs. lunging thing), and the lore already separates them (Q8). Both caves use `ghost_spider.tscn`; the fog uses `guest.tscn`. |
| 2026-11-14 | The Spider Mother is **drawn as a half-spider** rather than given a second dialogue system: `SpiderMother extends QuestNpc` and overrides only `_build_model()`. Her dialogue, gift, quest lines, schedule and save data are ordinary `QuestNpc` behaviour. A subclass that changes the drawing cannot break the conversation. |
| 2026-11-14 | The Spider Mother **moved into a lair under the old houses**. Her `Villagers/SpiderMother` node was removed from `town.tscn` and she now stands in `spider_lair.tscn`; a `_spider_stair()` arch at `(-12, -46)` marks where she used to wait and holds the `AreaGate`. The town's ground is one solid slab, so the stair is an arch at ground level rather than a literal shaft: the gate at its mouth does the descending. |
| 2026-11-14 | **Ground lanes are one welded strip.** The old chain of boxes plus a square joint patch at every bend is what read as stamped tiles; `TownRibbon._build_strip()` now emits a single `ArrayMesh` with a mitred shared edge, a 3 m end taper and a ±7% width wobble. The user asked for **no asset change**, so the textures, triplanar projection and colour constants are untouched — only geometry. Ripples and water keep their old behaviour, with water at an even width. |
| 2026-11-14 | **Town villagers wander on generated rings.** `Npc.wander_radius` / `wander_center` / `wander_point_count` build a ring at load time, seeded from `hash(npc_name)`, so routes are stable across loads without ten hand-authored waypoint lists that would drift whenever a stall moved. Nine townsfolk walk the square; the four village folk keep authored rings around their own greens, because a villager from Ashfall must not wander into Thornridge. Fern and the scheduled indoor placements are unchanged. |
| 2026-11-14 | **Q27 answered: Mister Rabbit is alive in some way.** A stitched toy that breathes, is warm to the touch, and always ends up facing whoever is near. Nothing in the game explains it and Eli is never surprised, so the ambiguity Q27 asked for survives; only the "is it a prop" question is closed. Built as `StuffedRabbit extends StaticBody3D` (the root must be the collider, because the interaction ray checks the hit body for the `interactable` group) and placed beside Little Eli in the Garden Cottage. |
| 2026-11-14 | The cave bed is **synthesised**, like every other loop in the project: a low drone, a brown-noise breath, water drips and two far rumbles, 28 seconds long, with every sustained tone completing a whole number of cycles so the seam cannot click. `tools/make_cave_theme.py` is kept beside the WAV, matching `cut_generated_sprites.py`. |
| 2026-12-04 | Added a Web export preset and `.github/workflows/deploy-web.yml` to publish a playable build to GitHub Pages on pushes to `main`. The project already uses `gl_compatibility`, which browsers require; the preset disables threads for wider browser support. No renderer, physics, input, scene, or gameplay setting was changed. |
| 2026-11-14 | **The Spider Mother's fight is wired end to end, and her third ending is a lore gate.** The lair stages her in an arena (the chamber furthest from the entrance), a silk curtain tightens when she wakes, and the `Boss` node now exists under her. Cave spiders carry `counts_for_hunt`, so each kill writes into `CaveHunt` (saved under `world.hunt`), and the lair ships **five** children so one visit can reach the four-kill threshold. At the kneeling stage **E** spares her; **right-click** (the `block` action, which no system used yet) **releases her memories**, offered only after `discovery.what_she_knows` (the Blind Seamstress's five lessons). Releasing writes `CaveHunt.OUTCOME_RELEASED` and unlocks `discovery.mothers_memories`: her children are pieces of her own memory, not spiders. This reuses the existing Input Map, adds no autoload, and keeps every ending written once. The F3 overlay gained a `Hunt:` line. |
| 2026-11-14 | **Boss rewards are one data-driven service, not a new autoload.** `BossRewards` is a static `class_name` (the `QuestLog`/`CaveHunt` pattern) and records only `boss id -> outcome id` under `world.bosses`. Definitions live in `data/boss_rewards/spider_mother_{slain,spared,released}.tres` (`BossRewardData`). Abilities, recipes and world flags are derived from the recorded outcome, which makes "save the outcome, not the reward" true by construction: a reload cannot pay twice. The proposed `Systems/BossRewardManager.gd` autoload was **not** added, and the proposed `Systems/`, `Data/`, `Bosses/` folders were mapped onto the existing feature-first layout (`features/bosses/`, `data/boss_rewards/`, `data/recipes/`). The Spider Mother is the first demonstration: all three endings grant **Thread Sight**, but only the spared/released endings grant the living/open spindle and their world flags. **Thread Sight is passive** (no new input action): it reveals `ThreadCache` nodes and the `UnderrootSeal`, which poll the ability four times a second. The reward chain is spindle → Thread Sight → Memory Lantern recipe (2 Marrow Silk + 1 Memory Honey + 1 Sea Glass) → reading silk memories → the Underroot entrance. `RecipeData.required_ability` and `BossRewards.can_use_recipe()` are the generic gate, so later bosses add a `.tres` rather than code. The Seamstress reacts once per outcome. |
| 2026-11-14 | **The second boss proves the table, and the Underroot becomes a room.** The Myceliad Guardian is a compact `CharacterBody3D` fight (`features/bosses/myceliad_guardian.gd`), not a generalised refactor of `SpiderMotherBoss`: the two bosses share the *contract* (`BossRewards`, the boss bar signals, the kneeling stage, the weak point) but not a base class, because a premature abstraction would have touched the working fight. Its **restore** ending is gated on the first boss's `thread_sight`, which is the project's first cross-boss dependency. The **Rootheart** grants **Root Listening**, and the reward chain mirrors the first boss: ability → Rootwick Lantern recipe (2 Heartspores + 2 Living Mycelium + 1 Sea Glass + 1 Memory Honey) → `RootVent` memories. **Root Listening is passive**, like Thread Sight, and reveals `RootVent` nodes. The Guardian's chamber (`myceliad_hollow.tscn`) is authored, not generated, and entered through the town's **Breathing Sink** at `(36, -70)`. **The Deep Network is deferred**: the restored ending records `world.myceliad.deep_network_open` and unlocks `discovery.deep_network`, but there is no separate Deep Network map yet; the Hollow chamber is its first room. The Underroot seal now opens a **real scene** (`underroot_passage.tscn`), and the second cache tier lives in the chapel and Bell's private room, so both lanterns pay off outside the lair. The Guardian's health is not saved; `BossRewards` is. |
| 2026-11-15 | **The reactive town starts with one memory service, not seven managers.** The brief named `WorldState`, `QuestManager`, `QuestData`, `UnlockManager`, `DialogueManager`, `VoiceManager` and `WorldEventManager`, and proposed autoloads. Only the first was built this pass, as `class_name WorldState` — a static service, because the project's six autoloads are fixed and every other world record already lives this way (`QuestLog`, `Ledger`, `WorldMap`, `CaveHunt`, `BossRewards`). The rest are **not separate services yet**: quest progress stays in `QuestLog`, unlocks are read from facts/outcomes, dialogue selection belongs to the NPC that speaks, and the spoken-word layer is deliberately last. A manager that exists before a second caller does is a folder with a save block. |
| 2026-11-15 | **Quests get outcomes, not a boolean.** `WorldState.record_outcome()` stores exactly one outcome per quest and refuses a second, with five outcomes (`completed`, `failed`, `ignored`, `refused`, `abandoned`). *Ignored* is its own word because "you never came back" is the reaction the brief actually wanted, and it cannot be inferred from "not completed" without also catching quests that were never offered. Following `BossRewards`, the outcome is the fact and the reaction is derived, so a reload cannot pay a villager twice. |
| 2026-11-15 | **Facts are three-state.** `set_fact(id, false)` is stored, while an absent fact means "nobody ever asked". `QuestLog.set_flag` is one-shot bookkeeping and could not tell a refusal from silence, which is why the new service did not just reuse it (and why `QuestLog` is left untouched). |
| 2026-11-15 | **Trust is a small clamped number (-5…5) with a remembered deed, and the town has one mood (-20…20).** Per-villager memory answers "who thinks what", the mood answers "what kind of week has the Hollow had". Both are qualitative words in the HUD/debug (`Neutral`/`Warm`/`Devoted`, `Quiet`/`Easy`/`Flourishing`/`Uneasy`/`Grieving`) so the player reads a manner rather than a meter. |
| 2026-11-15 | `WorldState` **pays nothing and emits nothing**. It is a notebook; gameplay code decides what a fact means. No `Events` signal was added because no consumer exists yet, which is the project's standing rule. The first consumer is the **F3 overlay's `Town:` line**, so the record is visible during play without a HUD redesign. |
| 2026-11-15 | `tests/world_state_smoke.tscn` added (**91 checks**) including a real JSON round trip and a `SaveManager.build_save_dict()` → `apply_save()` round trip, because the likeliest way for a memory service to fail silently is `StringName` keys vanishing in JSON. An older save with no `state` block now clears the record instead of inheriting whatever the previous session had in memory. Phase 0, Phase 3, gathering and the new suite all pass; save format stays **version 1** because the block is additive and every reader tolerates a missing key. |
| 2026-11-15 | **The first readers of `WorldState`, one at a time.** Six small changes rather than one reactive-world system: a villager's greeting reads trust, a turn-in writes outcome/trust/mood, the market shows or hides four props by mood and facts, an errand can lapse, the HUD speaks the town's mood, and a debug console can set any of it. Each is a few dozen lines on top of the record; none of them adds an autoload or a manager. |
| 2026-11-15 | **Manner is content, not a meter.** `QuestNpc` gained `trust_high_lines`/`trust_low_lines` and the two thresholds, so a villager with nothing written behaves exactly as before (`_greeting_lines()` falls back to `greeting_lines`). Trust is still never shown as a number; the colour of the greeting is the display. Auntie Bell, the Blind Seamstress and Thatch carry warm and cold lines in **both** placements (street by day, home by night), because a person who is warmer in the square and colder indoors is not a person. `trust_high_at = 1` on those three: one errand is heard in a village this size. |
| 2026-11-15 | **A turn-in is the only thing that earns trust, and it is recorded once.** `QuestNpc._record_completion()` runs inside the branch that already proved `QuestLog.complete()` returned true, so a reload or a second conversation cannot pay trust or mood twice. Rowan's ledger records its `completed` outcome from `ledger_book.gd` too, because a quest finished by reading is still a quest that ended. |
| 2026-11-15 | **Boss endings are a second vocabulary in the same record.** `WorldState` validates outcomes with `is_known_outcome()`: the five quest outcomes plus a small boss list (`slain`, `spared`, `released`, `restored`). Boss endings are stored once, like quest outcomes, but are never offered as a quest choice — `OUTCOMES` stays a story vocabulary instead of growing a sixth word one fight uses. This was found by the new suite, which proved `BossRewards.complete()` returned true while nothing was actually stored. |
| 2026-11-15 | **Save version 2, and the boss block is retired.** `world.bosses` is gone; boss outcomes live in `world.state.outcomes`. `_migrate_bosses_into_state()` **moves** the pairs instead of copying them, because an outcome recorded twice is how a boss pays twice. `BossRewards` survives as the boss-shaped door onto the record (`complete`, `has_outcome`, `get_outcome`, `save_data`, `load_data`, `reset`), so every existing caller, recipe gate and test kept its meaning; its `reset()` clears boss outcomes only. This supersedes the "save format stays version 1" note above. |
| 2026-11-15 | **The market reacts through props, not through a system.** `TownReactions` is a plain node in `town.tscn` with four code-built props and one rule each (`mood ≥ 3`, `mood ≤ −3`, `fact.bounty.filled`, `fact.bounty.ignored`). It re-reads the record only on `town_state_changed`/`day_changed` and **saves nothing**, because the facts it obeys are already saved. Each anchor is checked against the `world` collision layer with one shape query before placement, so a stall moved onto a spot is reported (`get_blocked_ids()`) instead of a crate disappearing into a wall; `gathering_smoke` proves all four anchors are clear in the real market. |
| 2026-11-15 | **An errand lapses only after it has been seen.** `BountyBoard.note_reading()` remembers the day the board was first read and `check_lapsed()` marks an errand `ignored` in `WorldState` after `IGNORE_DAYS` (3) days. Silence is not neglect until someone has asked, so a player who never opened the board has ignored nothing. The marker is written **once, ever** (a `WorldState` outcome), so a second check cannot lower the mood again, and a paid `paid_days` entry postpones the clock per errand. The mood cost is one point, not one per errand. |
| 2026-11-15 | **One more word on the HUD, no layout redesign.** `%TownLabel` is a fourth `Label` in the existing `Vitals/HollowSymbols` row (`Town: Quiet|Easy|Flourishing|Uneasy|Grieving`). It redraws on the 0.5 s clock tick *and* immediately on `Events.town_state_changed`, so a turn-in is heard at once without a per-frame read. A number was rejected: mood is a manner, like the Ledger's word. |
| 2026-11-15 | **F4 cheat console, debug-build only.** A reactive town cannot be hand-tested without replaying days, so `Debug` grew `run_cheat()` — `fact`, `clearfact`, `trust`, `mood`, `outcome`, `reset` — bound to a new Input Map action `debug_cheats` (**F4**), the only input action added since the original list. It writes to `WorldState` and nothing else (no items, no scene changes), prints what it did, and pauses the tree while open **only if the tree was not already paused**, so it cannot un-pause a pause menu. |
| 2026-11-15 | `tests/reactive_town_smoke.tscn` added (**70 checks**) for the six behaviours, running entirely in memory so a failing run cannot damage a save; `gathering_smoke` grew to **416 checks** with the town's `TownReactions` node and its four clear anchors. All suites pass: phase0/1/2/3, gathering, magic, world_state, reactive_town. |
| 2026-11-15 | **A second verb, not a new input action.** `InteractionComponent.secondary_interact()` calls the target's optional `secondary_interact()` on the existing `block` action (**right mouse**) and consumes the press only when something handled it. The prompt names the key read from the Input Map (`[Right Click] Refuse the errand`), so a rebind is described correctly. A target without the method behaves exactly as before and a boss that reads `block` still gets it. Chosen over a dialogue-choice UI because the window shows one line at a time and has no cursor; the verb is also visible before you press it. |
| 2026-11-15 | **Refusing an errand is a real ending.** `QuestNpc.allows_refusal` exposes the verb while the quest is *active*; `secondary_interact()` abandons it in `QuestLog` (a new `abandon()` that does **not** mark it complete), records `refused` in `WorldState`, remembers the deed `refused`, lowers trust and mood, and emits one notification. `_respond()` checks the recorded refusal before anything else, so a refused errand is never offered twice. Thatch's *Flowers for the Hive* is the first refusal (`trust_on_refuse = -2`, `mood_on_refuse = -1`): trust could previously only rise, so a village that remembers help had no way to remember being told no. |
| 2026-11-15 | **Every named villager has a manner.** Warm and cold lines were written for Fern, the Mossy Villager, Silas Graye, Corin Vale, Elowen Thistle, Sister Holloway, the Crow Collector, the Baker's Girl, Glass-Eyed June and the Moth Dancer, joining Auntie Bell, the Seamstress and Thatch. `trust_high_at = 1` where a quest exists, because one errand is heard in a village this size. Fern's ledger quest now earns Fern one point of trust from `ledger_book.gd` (`owner_person_id`/`completion_trust`), since it is finished by reading rather than by talking. Limitation: a villager with no quest can only move trust through the F4 cheat until later content calls `WorldState.remember()`. |
| 2026-11-15 | **Neglect is paid where it is felt.** `GardenPlot` yields `YIELD` (3) mushrooms and returns the seed; once `fact.bounty.ignored` is set — the same fact `TownReactions` already reads — it yields `NEGLECTED_YIELD` (2) and says so. The bed still gives a seed, so a neglected garden is thinner, never dead. The garden was chosen over the wells because a well's payment is one-shot lore while a bed is tended again and again. |
| 2026-11-15 | **Field Notes lists the record.** `WorldState.get_people()` returns one copy per remembered villager (`id`, `trust`, `deed`, `deeds`); Field Notes renders a **Remembered** section under the rooms as `Auntie Bell  helped  (Warm)`. Ids are turned into names by `npc.auntie_bell` → `Auntie Bell`, so no name table is needed and a new villager works before anyone lists it. Copies only: editing the returned dictionary cannot change a villager's trust. This is the first place the record is read as a list rather than as a manner. |
| 2026-11-15 | **`day <n>` cheat.** The notice board only lapses after three days, which made the rule untestable by hand, so `WorldClock.set_day()` (clamped to day 1) was added and `Debug.run_cheat()` gained `day`. It moves the calendar only: the player still has to read the board again for `check_lapsed()` to run, which keeps the "silence is not neglect until someone has asked" rule intact. `Game` still emits `day_changed` on its own tick, so regrowing nodes and `TownReactions` follow normally. |
| 2026-11-15 | **Q32 and the first story are answered and recorded.** Spoken words are ordinary Hollow grammar (everyone can say them; magic is what a speaker can contain and pay for) and the voice layer stays optional with a keyboard/controller equivalent and an approved phrase list. The first multi-outcome quest grows out of the **notice board**, because it already has stable ids, a lapse rule and world facts. Both are written into `Shared_Lore/OPEN_QUESTIONS.md`; the reactive-town suite grew to **107 checks** and `gathering_smoke` stays at 416 because it already covered the parts it touches. All suites pass. |
| 2026-11-15 | **The Deep Network is no longer deferred, and the Rootheart is a key, not just a sense.** `deep_network.tscn` is one authored shell split by two rib walls into three rooms (listening chamber, river chamber, ancient chamber). The arch behind the Guardian is solid and visible from the first visit; it opens only when `world.myceliad.deep_network_open` is present, which is the **restored** ending, so the reward's difference is spatial rather than a line of text. `SporeBloom` gives the Rootheart a use away from root vents: only an item tagged `rootheart` settles a bloom, one bloom physically fills the second room's doorway, and a settled bloom stops damaging and stops blocking. The **boss reward panel** is a code-built HUD card fed by `Events.boss_rewarded(boss_id, outcome_id)`; it reads `BossRewards` rather than a copy, does not pause the game, and names the ending, the items, the new sense and the new recipe. **Thatch** reacts once to each Guardian ending, matching the Seamstress's Spider Mother reaction. `gathering_smoke` grew from 413 to **433** checks. |
| 2026-11-15 | **The fourth room is built, and the Rootheart now has three uses.** The descent gained a fourth chamber behind a root door that opens only when all three `SporeBloom`s are calmed, so the fourth room rewards settling the place rather than killing through it. A calmed bloom also uncovers three buried `GatherNode`s (Heartspores + a mushroom) with bloom-derived save ids, so the Rootheart changes the ground, not just the lore. The new `FungalLurker` (sporeling) sits on layers 1+4+16 so one body can be hit by the melee probe, reached by the interaction ray, and walked into; a Rootheart removes it from the `enemy` group and stops it fighting, which is the Rootheart's use against a living thing. `BossRewardData.outcome_line` is per outcome, so the reward card now reads differently for every ending. `gathering_smoke` grew from 433 to **443** checks. |
| 2026-11-15 | **The first story notice is one quest with three remembered endings, and it uses the systems that already exist.** `quest.chapel_bell` (The Bell Rope) is pinned under the repeatable bounties: reading the board is the only "accept", `IGNORE_DAYS` lapses it once, and right-click on the board refuses it through QuestNpc's second-verb grammar. It keeps its own seen-day counter (`WorldState` `chapel_bell.seen_day`) instead of reusing the board's `_seen_day`, because the bounty guard must not make a story notice un-lapsable. Sister Holloway is a `QuestNpc` subclass (`ChapelKeeper`) that only steps in while the quest is active, so her one-time flower gift and manner greeting are untouched; completion writes the outcome, trust +2, mood +1 and three facts. Completion unlocks **two things**: a real chapel undercroft (`chapel_crypt.tscn`, entered from `crypt_door.gd` only when the fact is set) and the **silk-candle** recipe, gated by `RecipeData.required_fact`. Ignore and refusal are not dead ends: the **Crow Collector** (`RecipeBroker`) sells the recipe for 40 coins with the second verb, and the crypt stays a completed-only reward. No new autoload, input action, or lore; the bell rope and undercroft are architecture, not world history. `reactive_town_smoke` gained 23 checks. |
| 2026-11-15 | **Armour is one whole outfit, and equipment roles replace the damage ladder.** The user chose the outfit model over five separate slots: it keeps the existing `BODY` slot and save format, avoids a new equipment UI, and suits the primitive/billboard art pass. `ItemData` gained `attack_reach`, `stamina_multiplier`, `move_speed_bonus` and `spore_resist`, so the roster is differentiated by behaviour: spear = reach, daggers = cheap swings, hammer = expensive heavy hits, mossweave/plate = speed trade-off, mycelium = spore resistance. Ranged weapons, shields, and fishing/alchemy/grapple/spade tools are **deliberately not added** because their systems do not exist; a dead item is worse than a missing one. The full roster lives in a **developer-only** `tests/equipment_lab.tscn` (five kit crates, a bench, a stationary dummy); `scenes/test_room.tscn` still starts a new game with the base kit, so the story start is unchanged. Six recipes make the metal/silk outfits and two weapons craftable; gems are content-only until a gem-tier economy pass. No new autoload, slot, input action, or save migration. `phase2_smoke` gained ~30 checks. |
| 2026-11-15 | **Ranged, aiming, memory scouting, per-item smithing, gem tabs and the Bone Meadow land without new input or autoloads.** `EquipSlot.RANGED` is the second weapon slot; `PlayerRanged` holds `block` to aim (camera FOV narrows, movement slows) and fires on release, with `InteractionComponent.has_secondary_action()` yielding right-click to NPC refusals and kneeling bosses. The Memory Bow's impact calls `MemoryReveal.pulse()`, which reveals `thread_memory`/`root_memory` nodes for 20 s **without reading them**; the lantern is still required. World sources are real chests (hammer in the Old Adit, bow in the Forest Edge Cottage, crossbow in the Abandoned House, spore staff in the Myceliad Hollow) plus the Bone Meadow for `item.bone_shard`. The machine gained category tabs and gem prices, and gems now drop from cave seams and Guardian rewards. Smith upgrades are **per item type** (`upgrade.<item.id>`), so tempering a sword does not improve a spear; no per-instance state or save migration was needed. `gathering_smoke`'s machine assertions were relaxed from a fixed six slots and a fixed brooch index to "at least six" and an item-id lookup. |
| 2026-11-15 | **Draw pose, wheel zoom, sounds, instance UIDs, gem exchange and a bone quest.** Aiming now shows a code-built `DrawPose` (bow/bolt/staff) and steps zoom with the mouse wheel; draw/release sounds are synthesised by `tools/make_bow_sfx.py` into `assets/audio/sfx/` on the `SFX` bus. **Save version 3** adds per-instance item identity: unique inventory stacks carry `{"uid", "level"}`, `EquipmentComponent` moves that meta through equip/unequip/save, and the smithy upgrades the worn instance when it has a UID, falling back to the old per-type `upgrade.<item.id>` counter for UID-less/legacy gear. Missing `uid`/`level` load as 0, so the v2→v3 migration is a version stamp plus defaults, not a rewrite. The machine gained an **Exchange** tab that sells gems for coins below the buy price. The Bone Meadow gained two **Marrow Hounds** (`marrow_hound.gd`, saveable dead state, bone-shard drops) and **Master Orrin** now offers `quest.bone_forge` (six shards for Boneguard Armour). `phase3_smoke` asserts version 3, `phase2_smoke` covers instance levels and second-copy independence, and `gathering_smoke` is at **446 checks**. |
| 2026-11-15 | **Arms, layered audio, enchantments, bulk exchange and the Bone Warden.** The draw pose gained a procedural articulated arm rig (`DrawRig`: upper arm, forearm, hand), because the project has no skeletal rig or bow model; the controller's shoulder buttons step the same zoom presets as the wheel. Sounds are **layered synthesis** (transient + body + tail) with separate arrow/bolt/spore impacts, not recordings; `Projectile` plays a 3D impact on the `SFX` bus. Enchantments go beyond levels: **Hearth** (+3 damage), **Ward** (+2 armour) and **Wind** (+0.4 m/s) are scroll consumables applied to the equipped instance and stored in the same `{"uid", "level", "enchant"}` meta under save v3, so no new version bump. The machine's Exchange tab gained Sell 1/x5/All, coin balance and icons. The Bone Warden offers `quest.bone_warden` (Heartstone → Marrow Blade) as the meadow follow-up. `phase2_smoke` covers enchant effects and the Warden; all suites green. |
| 2026-11-15 | **Controller support, a proper node rig, a detail-pane shop, a charm table and melee audio.** `block` now has controller A and right-trigger bindings (right-click remains), and `PlayerController` reads the right stick through `gamepad_look_curve`, so aim is not raw axis speed. There is no skinned model in the project, so the first-person rig was made a real articulated node rig (`DrawRig`: upper arm/forearm/hand plus the weapon) rather than a skinned mesh. The machine's panel is now a two-column shop (category sidebar + list + detail pane with description/price/stock/Buy); the Exchange tab sells 1/x5/All. The **Charm Table** in the old loom tower is the dedicated enchanter: apply/replace a scroll, return the old scroll when there is room, or remove a charm for 15 coins. Melee swings, hits, enemy hurt and enemy death are layered synthesis, played through `CombatAudio.play_at()`; no recorded audio exists in the project. `phase0_smoke` asserts the controller binding; all suites green. |
| 2026-11-15 | **Full controller map, rebinding, a larger shop pane, a charm peddler and ambience layers.** `block` keeps right-click and the right trigger; A/X/Y/Start/Back now map jump/interact/inventory/pause/toggle-camera, and the right stick uses a curve. `Settings` stores rebinds in `settings.cfg` and the pause menu's **Controls** screen captures keys or pad buttons, applies immediately and can reset. The shop stays a single panel (now 980 × 620) rather than a separate scene: sidebar, list, detail pane with a damage/armour comparison and item tooltips. The Charm Table charges 5 coins to apply and 15 to remove, and **Mistress Vell** stands beside it as the enchanter NPC. Ambient audio gained a rain bed and a day gust one-shot. The first-person rig is still articulated nodes; a skinned mesh would require an imported rig/skin, which the project does not have. All suites green. |
| 2026-11-15 | **Controller glyphs/settings, an animation clip, a separate shop scene and a service NPC.** The rebinding screen and saved bindings landed; prompts now render the first Input Map event as a controller glyph, and the pause menu exposes stick deadzone and aim assist (the latter pulls a shot toward the nearest enemy in a 6° cone / 24 m). The first-person rig's draw is now an AnimationPlayer clip (`RigAnim`) instead of per-frame transforms; it is still an animated node rig, because no skinned mesh exists. The shop moved into `features/ui/shop_screen.tscn`: full-screen sidebar, two-column card grid, detail pane with side-by-side comparison and tooltips; `VendingMachine` keeps the logic and connects its signals. **Mistress Vell** opens the Charm Table through her own interaction, so the service is hers. Audio remains layered synthesis; there are no recorded assets, so replacing the WAVs is the upgrade path. All suites green. |
| 2026-11-15 | **Asset drop-in hooks, controller glyph textures, a deadzone gauge, a fuller shop comparison and Vell's negotiation.** `PlayerRanged` now prefers `assets/models/first_person_bow.glb` (with a `draw` animation) and falls back to the animated node rig; `AudioLibrary.resolve()` prefers `assets/audio/recorded/<name>.wav` over the synthesised clip, so recorded audio and a skinned rig can be dropped in without code changes. The rebinding screen shows SVG glyph textures (`ControllerGlyphs`) and a live `StickGauge` with the deadzone ring. The shop comparison covers damage/armour/reach/stamina/move/spore and previews the worn copy's smith level and enchantment against the shop copy. **Mistress Vell** now speaks her price (trust lowers it from 5/15 to 2/9) and then opens the table with those costs. No skinned asset or recordings ship, so those two hooks are documented as the upgrade path. All suites green. |
| 2026-11-15 | **HUD glyph textures, Vell's counter-offer, utility/set previews and a real set bonus.** The HUD now shows the interact action as a controller glyph texture when a pad is connected; the rebinding screen keeps glyph icons and the live deadzone gauge. The shop's detail pane gained Utility lines and a Set line, and equipment now has a small generic `set_id` bonus (+2 damage / +1 armour when a weapon and outfit match, with ranged weapons counted separately). Mistress Vell's right-click is a once-a-day counter-offer gated on trust, lowering her prices another coin. The skinned-rig and recorded-audio drop-in hooks exist, but no such assets ship (and sourcing copyrighted audio is against the project rules), so the animated node rig and synthesized clips remain. All suites green. |
| 2026-11-15 | **Second-verb glyphs, menu hints, per-set 2/4 tiers, a three-round haggle and a fuller shop preview.** The HUD splits the interaction prompt on the separator `InteractionComponent` already emits and draws a second glyph for the `block` verb (keyboard still sees the bracketed key). `ControllerHint` adds pad glyph rows to the pause menu, dialogue window and shop header, and hides itself without a pad. Set bonuses moved from one hard-coded pair rule to `features/inventory/set_bonuses.gd`, which defines **2-piece and 4-piece totals** per set (`set.marrow`, `set.myceliad`, `set.bone`) and counts worn pieces across main hand, body, ranged and tool; each set gained two more equipable pieces (Marrow Awl, Spore Sickle, Myceliad Trowel, Bone Bow, Bone Saw) with recipes so four pieces are reachable. Mistress Vell's counter-offer became **one round per trust point, up to three a day**, with per-round dialogue and a re-quote that preserves the day's haggle. The shop comparison gained ranged cooldown, ammunition type, and a warning that a worn charm stays on the replaced piece. With the user's approval, generated placeholders now fill the asset folders: `first_person_bow.glb` (procedural, non-skinned, one `draw` animation, built by `tools/make_bow_glb.gd`) and copies of the synthesised combat/ambience WAVs under `assets/audio/recorded/`. They are placeholders, not a rigged recording, and replacement needs no code change. All suites green. |
| 2026-11-15 | **A skinned bow rig, set procs, a tool-belt set indicator, vendor sources and a tested haggle.** `tools/make_bow_glb.gd` now builds a genuine skinned asset: primitive parts are merged into skinned `ArrayMesh` surfaces, weighted to a five-bone `Skeleton3D` (`Root`, `Bow`, `String`, `Hand`, `Forearm`), and the `draw` clip uses `POSITION_3D` tracks on `Skeleton3D:String` and `Skeleton3D:Hand`. `phase2_smoke` checks the skeleton, the skin and the clip. Four-piece set procs are real: Marrow's **Marrow Memory** gives every ranged hit an 18 m memory reveal, Myceliad's **Sporeburst** splashes spore shots for 5 damage in 2.8 m, and Bone's **Bone Splinter** has a 25% chance of +4 melee damage. `ToolBelt` gained a `SetLabel` (`Marrow 2/4`, plus the proc name at 4/4) and appends the set line to each slot tooltip. The five new set pieces are stocked by the market machine (Weapons/Rare), so they have a vendor source as well as a recipe. Vell's remove floor dropped from 8 to 5 so all three rounds actually move the price (reset re-quotes from trust; one round per trust point). `phase2_smoke` now drives the haggle: three rounds at trust 3, one at trust 1, refusal at trust 0. Recorded performances remain the one blocked item: no recording exists, so `assets/audio/recorded/` still holds generated placeholders. All suites green. |
| 2026-11-16 | **Thatch gets a yard, the meadow gets colours, Rowan's desk gets teeth, and the bench gets shelves.** The request was four small pieces of housekeeping, all content rather than architecture: no autoload, no input action, no save field, no format change. (1) **Thatch's apiary** is `TownRealm._apiary()` scenery beside the Hive Tower with a post-and-rail fence, four hives, two straw skeps, a work table, a trough, a sign and one bee particle batch. It deliberately does **not** harvest: honey already has three owners (the Hive Tower, the market machine, Thatch's dialogue) and a fourth would need a system. (2) **Flower colour is a runtime tint**, not new art: `FLOWER_TINTS` recolours only the pale petals and the yellow hue band of the one painted bloom, so stem and leaf stay green and no PNG is added. The colour work runs on a **separate RNG stream** (`seed_value + 7919`) through `_flower_billboard()`, because adding draws to `_rng` would have shuffled every tree and rock in the world — a cosmetic change must not move the map. The batcher now keys on `texture.get_instance_id()`, since runtime textures share an empty `resource_path` and would otherwise fold every colour into one. (3) **The basket of teeth** is flavour with an interaction, not a container: a lidless woven bowl so crowns stand above the rim, four tooth kinds in seven colours, shared materials so it costs a handful of draw calls, and three lines through the dialogue window. Nothing is saved, because nothing changes. (4) **Crafting shelves** are `CraftingStation.CATEGORIES` with the shelf **derived from the recipe's output item** (`kind` + equip slot) instead of a hand-written table, so a new `.tres` files itself. Empty shelves get no tab. Rows are built once and hidden/shown, so `_list` still holds every row (the potion suite reads it) and a tab press is free. `_refresh()` now `remove_child()`s before `queue_free()`: deferred deletion left the previous frame's disabled buttons in the list, which the potion suite caught. `gathering_smoke` is at **466 checks** and all suites are green. |

| 2026-11-17 | **Points-and-use skills and unique boss abilities.** The user chose both, and asked that the whole ~30-skill tree arrive in one change set. `Progression` now defines **36 ordinary skills in five branches** with a practice counter per skill; a rank needs both filled practice and a skill point, higher ranks need proportionally more practice, and two skills have prerequisites. Ordinary skills are **passive and always active** once learned. Unique boss abilities are permanent, cost no points, live in a **two-slot loadout** and grow stronger through use; every boss ending grants the same ability so spared/restored bosses are never punished. Repeated kills of one creature type pay diminishing XP that recovers on the next in-game day. All state is additive inside `world.progression`, so the save format stays version 3 and older saves load with empty practice/abilities/kill tallies. The row names are **Rowan** throughout: the player is Rowan and Fern remains an NPC. No autoload, no new input action and no deletion were needed; Quick Step uses the existing double-tap burst as its practice proxy, and the two exotic input-driven skills were implemented as passive effects for now. |
| 2026-11-17 | **Follow-up: real dodge/charge inputs, the rest of the skills, and a travel fix.** The user approved all three. (1) `dodge` is now bound to **Q** / pad B and `heavy_attack` to **G** / pad right bumper; `PlayerController.try_dodge()` is a stamina-paid dash gated on Quick Step, and `PlayerCombat` charges a heavier strike while G is held (the every-fourth-swing bonus remains). Pressing either action before buying the skill still banks its practice, so the points-and-use gate stays reachable. (2) The remaining skills got real hooks: Hidden Scent thins `get_scent_level()` which creatures read beside noise, Faster Escape speeds the Spider Mother's web struggle, Staggering Blow interrupts ordinary enemies, Piercing Strike reads an enemy's new `armor` export, and Enemy Awareness / Weakness Observation name the creature and its `weakness_hint`. (3) `MapScreen._travel_to_town_position()` now teleports inside any loaded `TownRealm` instead of calling `Game.travel_to()`, which was freeing the host scene when the town was embedded — this was crashing `gathering_smoke` mid-coroutine. No files were deleted. |

| 2026-11-17 | **Cleanup pass: warnings, ground, pickups, viewmodel, shops, carts, interiors, trees, inventory and start room.** The user listed fifteen fixes. (1) The `Events` bus's 14 declared-but-unemitted signals are wrapped in `warning_ignore_start/end("unused_signal")` — an event bus declares and other scripts emit, so the warning was noise. (2) Ground and lane materials use LINEAR filtering and a larger world scale, so the tiny atlas tiles stop reading as a checkerboard. (3) `WorldPickup` places its art's bottom on the soil regardless of the body's authored height and adds a small warm glow; furniture sprites in interiors are no longer camera billboards but turn once toward the room centre, so assets stay still without losing their art. (4) A code-built first-person held-item viewmodel shows the equipped weapon; the HUD has a code-built charge bar and a Drop button, and dropped items keep their uid/level/charm. (5) The shop is a centred, bounded panel with a scrolling detail pane; the merchant cart is stationary and the storage cart is no longer placed. (6) Interior lamps vary tint/strength by layout and accent; Rowan's house grew to 16 × 11.5 m so the study is usable, with a record cabinet using the cart-storage service. (7) Far forest trees use one inward-facing quad instead of crossed quads (no more four-sided X), trunk collision reaches 55 m, and roadside trees can be chopped by hand with more hits. (8) The old test room is now reachable as a back room of Rowan's house and a new game starts in the house; its return is an E-to-use door so it cannot fire during movement. (9) Twenty-three unreferenced source sheets/raw cuts were deleted with the user's explicit permission; the two source images actually used by the game and the river-cropping tool were kept. (10) The tooth-basket assertion now measures tooth pickups and crown shades instead of bowl mesh surfaces, and gathering_smoke passes again. |
| 2026-11-20 | **House facades, door fixes, forest artefacts and stand-in NPC portraits.** (1) `TownBuilding` now paints a street-facing Sprite3D facade from `cottage_a/b/house3.png` over the existing 3D shell, so houses keep their depth, colliders and door plates while showing the original art; a different cut is chosen per building. (2) `Game.exit_interior()` now falls back to the town spawn when no doorstep was recorded — a new game starts in Rowan's house, so its main door previously refused to lead out. The test room has both an E door and a walking return gate. (3) The atlas-crop ground patches no longer scatter into the meadow ring; the repeated "sprite sheet on the forest floor" at ~(124.9, 0, 11.2) is gone while the subtle street patches remain. (4) The named NPCs without dedicated art (Elowen, Holloway, Glass-Eyed June, Corin, Silas, Baker's Girl) now use tinted generic villager portraits cropped from the copied `Mycelgrove Hollow NPC Asset Sheet`; June also has a glass lens. These are **stand-ins** — the source folders contain no dedicated portraits for them, and correct art can be dropped in later by changing `sprite_texture`. (5) The held-item view plays a short swing pose on `Events.attack_started`; existing sword swing/hit/impact SFX were verified and kept. Chapel stained glass is deferred as the user said "later". No files were deleted from Hollow_2D; two sheets were copied into Hollow_3D. |
| 2026-11-20 | **Real NPC portraits and corrected house art.** The user added `Gothic Fantasy Character Lineup-1.png` plus two more Gothic sheets in the Downloads snapshot and asked for the stand-ins to be replaced. The new sheet contains exact portraits for the six named NPCs; I copied the three sheets into `assets/from_2d/source` (leaving the snapshot untouched), keyed the white background, cropped one full-body portrait each (`elowen_thistle`, `sister_holloway`, `glass_eyed_june`, `corin_vale`, `silas_graye`, `bakery_girl`, plus `mossy_construct` for later), and swapped them into the six town NPC instances. June's extra code-built glass lens was removed because the real portrait already shows it. The house facade was rebuilt after a playtest showed it stretched and doubled over the 3D shell: the three house sprites were alpha-keyed (`*_cut.png`) and are now drawn whole, at a single pixel size with no horizontal scaling, standing on the ground while the primitive shell is hidden — colliders, door plates and lights remain. This keeps the painted proportions intact instead of stretching the art across a box. |
| 2026-11-20 | **Landmark house shapes and sprite depth.** `TownBuilding` gained `sprite_choice` (-1 = automatic) so a building can pick its painted cut. Rowan's house and Auntie Bell's bakery are now `style = 0` (cottage) with `cottage_a_cut` and `cottage_b_cut`; the Bell Tower uses `house3_cut`, which is the tower-shaped painting in the set. Each sprite now has a thin timber box just behind it (`SpriteDepth`) so the building has real volume when viewed from the side while the original image stays untouched from the street. Colliders, door plates and lights are unchanged. |
| 2026-11-20 | **All houses use their art.** The timber depth block was removed after a playtest showed it as a dark slab on buildings seen from the side/back. Every `TownBuilding` sprite is now `BILLBOARD_FIXED_Y`, so the painted house turns to face the player from any angle; the primitive shell stays hidden and colliders/door plates/lights keep the buildings solid. No new assets were needed. |
| 2026-11-21 | **The Web Below — design accepted, stage 1 blockout.** The user supplied a full first-dungeon design and a hand-drawn layout (extracted from the attached email into `Shared_Lore/web_below_layout.jpg`); the design is recorded in `Shared_Lore/THE_WEB_BELOW.md` and indexed. Decisions: the boss is an offspring (**The Unremembered Child**), not Lirael; the existing `spider_lair.tscn` is to be **reworked** later, but stage 1 is additive and changes nothing in it; difficulty is easy; the Cinder Wand is permanent and refillable; the Threadstalker comes after the core loop; the offspring's fate is still **OPEN**. Stage 1 adds `features/world/cave/web_below.tscn/.gd`, a nine-room blockout matching the drawing with the first three rooms detailed, two keys (`item.cave_key_one/two`), the Cinder Wand and fuel, two reused `locked_door` gates, a one-shot tripwire, two cave notes, and a new smoke test (`WEB_BELOW_SMOKE_OK`). Keys and doors use existing inventory/saveable systems, so no autoload, input action or save-version change was needed. The dungeon is not yet reachable from town — that gate belongs to the later rework pass. |
| 2026-11-21 | **The Web Below — reachable, and stage 2 ambush enemy.** (1) `TownRealm._spider_stair()` now places an interactable `WebBelowGate` stone beside the Webbed Stair; it calls `Game.enter_interior()` so the dungeon records the stair as its doorstep. The old `LairGate` is untouched — both descents work. `web_below.tscn` gained an `ExitDoor` that returns through `Game.exit_interior()`. (2) Stage 2 adds `features/world/cave/trapdoor_spider.tscn/.gd`: a physical ambush spider (not a Ghost Spider) hidden in a burrow behind a tension line, off the enemy layer and group until sprung. Touching the line makes it lunge; a missed lunge leaves it exposed, and an uninterrupted one re-buries itself. It has a stable save id, a dead state, and the third one drops Key One when killed, so the Burrow Hall must be cleared to open the Equipment Store. The web below smoke test now checks the hidden/sprung/drop cycle. No existing lair or boss content was changed. |
| 2026-11-21 | **The Web Below — stage 3: Cinder Wand fire and burnable silk.** The user chose the **middle mouse button** for the new `use_tool` Input Map action (documented reason: the wand is a held tool, and F/G/Q/R/T are taken by other verbs). `PlayerController.use_tool()` checks wand and fuel first, finds the nearest unburned `BurnableSilk` within 4 m, spends exactly one fuel charge only on a successful burn, and never touches Ghost Spider threads (those are not in the group). `BurnableSilk` is a saveable static body with a code-built thick grey-white curtain; it burns with a short collapse tween and removes its collider. Two curtains block the Silkworks exit and the Chasm route. Low connector floors were added between all nine rooms so the blockout is walkable. The smoke test now covers the full refusal path (no wand, no fuel, nothing in reach, already burned) and the success path (one charge spent). No autoload or save-version change. |
| 2026-11-21 | **The Web Below — stage 4: Webbed Chasm parkour.** The chasm room's flat floor was replaced with a near ledge, four broken islands, a far ledge, and a lower recovery ledge. A `ChasmRecovery` area catches falls and returns the player to the near ledge after 0.7 s, so a missed jump costs time rather than the run. Two hanging silk strands decorate the gap; one carries a tripwire. Key Two sits on the far ledge beyond the jumps, and the burnable curtain still blocks the last stretch. The smoke test checks all of it. |
| 2026-11-21 | **The Web Below — stage 5: the offspring boss.** `unremembered_child.tscn/.gd` adds **The Unremembered Child** in the Nest: a large pale silk offspring with a golden knot, caught mementos and eight legs, not Lirael Marrow. Three phases: **Protected** (blades are turned by the ordinary outer web; the Cinder Wand burns it, and the boss joins the burnable group only while engaged), **Exposed** (the knot takes normal weapon damage), **Unravelling** (at 35% health attacks speed up and widen). Its moves are lunge, silk snare, ceiling drop, thread sweep and memory cry. Health is deliberately not saved — a reload restarts the fight — but a `QuestLog` defeat flag persists and the Memory Thread story item drops. The offspring's fate stays OPEN: no ending is recorded, only a defeat. `item.memory_thread.tres` was added to the item database. |
| 2026-11-21 | **The Web Below — stage 6: Quiet Chamber.** Beyond the Nest the chamber now holds an abandoned wooden cradle, a bundle of pale silk, a sealed brass container, and an old writing that only says the name **Lirael Marrow** twice crossed out — it does not explain the offspring. Rewards are placed as ordinary saveable pickups: the button from the Silkworks, a Spider Silk Bundle, a Cave Keeper's Token and Memory Resin from the sealed container. A second exit area gives a route back out without retracing the parkour. Three new item definitions were registered: `spider_silk_bundle`, `memory_resin`, `cave_keepers_token`. |
| 2026-11-21 | **The Web Below — stage 7 and final: Threadstalker.** `threadstalker.tscn/.gd` adds the ceiling ambush spider from the design: it watches from above, drops behind the player when they come within range, tugs them briefly with a silk line while climbing away, and drops a Hearth-Silk Thread when killed. Two are placed beyond the chasm and before the Nest, and each death is remembered by a `QuestLog` flag. This completes all seven build stages of the first spider dungeon; the new smoke test covers every stage from rooms and keys through the boss and rewards. |
| 2026-11-21 | **Web Below playability fix.** A playtest found the entrance room rendered black and its north wall had no doorway, so the route into the cave was sealed. The entrance now opens both south (back to the town exit) and north (into the cave); the cave gained a `WorldEnvironment` with dim violet ambient light and one lamp per room. An F4 cheat `wbelow <1-9>` teleports the player to any room for testing, so each stage can be checked without replaying the cave. |
| 2026-11-21 | **Cave art, item inspection and boss guards.** New sprites were generated (not copied from any game): `cinder_wand`, `cinder_fuel`, `cave_key_one`, `cave_key_two` icons plus world sprites, and `trapdoor_spider`, `threadling`, `threadstalker` enemy art. The Cinder Wand now equips in the TOOL slot and `use_tool()` accepts a wand in the bag or equipped; every pickup in the dungeon shows its item icon on the ground. The HUD gained an **Inspect** button that opens the item's description through the dialogue window. Firing the wand or burning a curtain spawns a short code-built fire burst (`FireBurst`), and the hatch opens as the silk collapses. Existing cave-appropriate art was placed properly: pale Ghost Spiders are scenery (never enemies), fireplaces are braziers with warm light, and threadlings sit in nests. Two trapdoor spiders in `guard_mode` now stand openly in front of the Unremembered Child facing the entrance; they still lunge and expose themselves after a miss. |
| 2026-11-21 | **Cave follow-up fixes.** The Unclaimed Button got its own icon and world sprite. The Spider Silk Bundle that looked uncollectable was a decoy mesh while the real pickup sat at cave-root coordinates; the pickup now lives in the Quiet Chamber at the visible bundle's position and a test proves it enters the bag. Floating Ghost Spider sprites were removed entirely — only the drop-down Threadstalkers remain overhead. The Unremembered Child now drops **The Child's Spindle**, a craft/material reward matching the Spider Mother's spindles, alongside the Memory Thread. |
| 2026-11-21 | **Wand upgrades, spent keys and the Spindle Cloak.** The Cinder Wand has three world-level tracks (`cinder.fuel`, `cinder.flame`, `cinder.reach`, 0-3 each) in `CinderUpgrades`, saved as WorldState counters. A `CinderBench` sits in the Blind Seamstress's house; E applies the selected token, right-click selects the next. Three tokens are findable in the world: Coal Pouch (Equipment Store), Ember Core (Silkworks) and Long Nozzle (Quiet Chamber). Fuel level grants extra charges on pickup, flame level makes the burst scorch physical spiders, reach level extends burn distance. The two cave `locked_door`s now `consume_key`, so spent keys leave the bag while the doors stay unlocked. The Child's Spindle is used by `recipe.spindle_cloak` with Marrow Silk and Hearth-Silk Thread to make `item.spindle_cloak` (body armour, 7 armour, `set.memory`). New art was generated for all four new items. |
| 2026-11-22 | **Bee-boss crafting foundation.** Added `crownwax_heart` (defensive) and `hollowglass_stinger` (offensive) as rare craft materials with their own art, explicitly separate from honey. Thatch teaches two recipes the first time you speak to him (`fact.thatch_bee_craft`): `recipe.crownwax_plate` → Crownwax Plate (10 armour, +0.2 spore resist, −0.3 speed) and `recipe.hollowglass_spear` → Hollowglass Spear (14 damage, +1.4 reach). `tests/bee_craft_smoke.tscn/.gd` verifies the items, icons, recipes, gate and Thatch's teaching; it prints `BEE_CRAFT_SMOKE_OK`. The two bee boss fights themselves are not built yet. |
| 2026-11-22 | **Flying bee bosses and the flowering groves.** A new above-ground location `features/world/bee/bee_groves.tscn/.gd` holds two arenas reached from the apiary gate in town; it has daylight, flowers and hedges rather than cave ceilings. `flying_bee_boss.gd` drives both bosses: they hover and circle, never walk. The Waxen Matriarch lays wax barriers and charges; the Thorn-Stinger dives, leaves slowing pollen and enrages below 40% health. Each drops ordinary hive honey plus a rare material (Crownwax Heart / Hollowglass Stinger). `tests/bee_bosses_smoke.tscn/.gd` verifies the location, flying kinds, drops and remembered defeats. The Moth Dancer and Crow Collector gained generated portraits from the written descriptions and the Moth Dancer a slow unsettling idle sway; the concept sheet is now in the project at `assets/from_2d/source/Moth Spirit and Raven Collector.png` and both portraits were cropped from it. The Crow Collector is dark against a dark background, so its cut-out still has some speckling; the Moth Dancer cut is clean. |
| 2026-11-22 | **Playtest fixes from the user.** Bee-boss drops now land on the ground with a small light instead of spawning at flight height. The Unremembered Child's drops are converted from world space into the Arena's local space (they had landed 136 m away); Threadstalker and other drops are grounded too. Web Below ambient and room lamps were brightened. The pale spiders in the Silkworks/Listening Tunnel are now real `Threadling` enemies (`threadling.tscn/.gd`) that wake, chase, bite and drop silk thread, replacing static sprites. The Crow Collector sprite is tinted brighter in town. Smoke tests now assert grounded drops and the real threadlings. |
| 2026-11-22 | **Bee-boss combat fixes and the smoker weakness.** The bee bosses now dive to the player's height on a charge and name every hit in a notification. A visible `GroveReturnDoor` with an E prompt was added beside the existing area exit so the way back to town is findable. All hidden damage sources (Threadling, Threadstalker, trapdoor guard, Unremembered Child) now announce who hit the player and carry faint glows. The user chose **Thatch's smoker** as the bee weakness: `item.bee_smoker` is taught and granted on first talk with Thatch, used from the inventory, calms the nearest bee within 9 m for 5 s, stops its attacks and makes hits deal 1.5× damage. One charge is spent only on a successful calm. The smoker is deliberately a consumable so it needs no new Input Map action. |
| 2026-11-22 | **Phase 5 begins — UX polish.** The existing `ToolBelt` was widened from three to four slots and now reads the inventory as well as equipment: Weapon, Tool, Armour and a Quick slot showing the first consumable with its count. It refreshes on `inventory_changed` and `equipment_changed`. The Skills tab heading now shows the current skill-point balance. No new Input Map action was added — this bar is display-only; number-key quick use would need a separate decision. |
| 2026-11-22 | **Every full-screen menu now freezes the world without opening the pause menu.** `UiPause` is a static service (no autoload) that counts open panels and sets `SceneTree.paused`. The real pause menu still uses `Game.pause_game()`; `UiPause._apply()` never undoes that pause. Panels pass themselves as owners, so a panel freed mid-dialogue (a scene change) releases its own pause automatically. Inventory, map, journal, Field Notes, the Ledger/Shop/Skills panel, dialogue, the market shop, the notice board, the garden bed, the crafting/enchant benches, both carts, the vendor counter and the vending machine are wired; each world panel's CanvasLayer is set to `PROCESS_MODE_ALWAYS` so its buttons still work while the world is frozen. `Game.set_state()` and `new_game()` reset the counter so a menu change can never leave the tree stuck. `tests/ui_pause_smoke.tscn` (11 checks) covers nested panels, extra pops and the pause-menu overlap. `gathering_smoke` closes open dialogue windows before its paused-timer waits, and its "Deep Network sealed" check now runs before the Guardian is restored rather than racing the gate's spawn timer. |
| 2026-11-22 | **Character creation: name + looks, lore intact.** The user chose this over appearance-only or a blank-slate hero. `CharacterProfile` is a static service (no autoload) holding a display name (default **Rowan**), one of six look tints and one of three builds. A code-built screen (`features/ui/character_creation.gd`) is attached by `main_menu.gd` and opens on New Game; `scenes/main_menu.tscn` was not edited. Names are trimmed, capped at 20 characters, stripped of odd symbols and fall back to Rowan when empty; invalid look/build ids fall back too. The record lives in `world.character`, so no save-version bump was needed; an older save without the block uses Rowan. `PlayerController.apply_character_profile()` tints the portrait and primitive body parts (one duplicated material per part, reused on later loads) and scales the Visual node; collision, camera height and all stats are untouched, so a Sturdy Rowan cannot wedge in a doorway. The HUD gained a `PlayerName` label refreshed on the existing 0.5 s clock tick, because the saved profile is applied after the HUD is built. Story text, relationships and history stay canon — a renamed Rowan is still the same person. `tests/character_creation_smoke.tscn` (29 checks) covers defaults, validation, the save round trip and that a real player scene picks up the tint and build. |
| 2026-11-22 | **One shared look for the menus.** `UiStyle` is a static service (no autoload) holding the parchment-and-gold palette and small builders for panel, button, slider, heading, section, note and rule overrides. It is applied to the main menu's Settings panel and buttons, the pause panel and its code-built Sound/Controller rows and Controls button, the Controls/rebind screen, the character screen, and the controller hint labels. No scene layout, `%UniqueName`, binding, or behaviour changed — only theme overrides. `tests/ui_style_smoke.tscn` proves the shared overrides reach all four menus while their original node names survive. All 15 headless suites pass. |
| 2026-11-22 | **Number-key quick use and the first localization slice.** The user explicitly approved four Input Map actions, `quick_slot_1`–`quick_slot_4` on **1/2/3/4**; no pad binding and no existing binding changed (documented in §9.1). `PlayerController.use_quick_slot()` equips the first matching bag item for slots 1-3 (weapon/tool/body) and uses the first consumable for slot 4; the HUD routes the keys, refuses them while a panel owns the screen, and the ToolBelt captions now show their key number. `phase0_smoke` checks the four bindings and `phase2_smoke` checks equip/use and that nothing is spent when a slot is empty. For text, `LocaleText` is a static service (no autoload) with a stable-key English table; `locale/language` joined `Settings.DEFAULTS` and `apply_all()` selects the language. The user chose **English**, so no translation was added: the first extracted slice covers the main menu, Settings (with a one-item Language row), pause menu, Controls screen, character screen and ToolBelt. Dialogue, quest and lore text is still literal in scripts — migrating it is the remaining localization work. `tests/localization_smoke.tscn` checks the table, the setting and that the menus read from it. All 16 headless suites pass. |
| 2026-11-22 | **Dialogue, toasts and quest/lore prose now flow through LocaleText.** A survey found ~1,100 player-facing strings, over 300 of them exported dialogue arrays in `.tscn` files and ~180 notification/toast emit sites, so rewriting every literal by hand would have been a large, unreviewable change. Instead the migration was done at the **presentation boundary**: `DialogueWindow.open_dialogue()` translates speaker, role and every line; `Hud._on_notification_requested()` translates every toast; and the read getters of `QuestLog`, `DiscoveryLog`, `ExplorationLog` (places, written lines, room/cave titles) and `MagicLessons` (teacher name, lesson title/lines, repeat lines) translate their source strings. `BossRewardPanel` translates the reward title, ending line and summary; the notice board translates its bounty and story-notice text. This covers all dialogue and quest prose regardless of whether it was authored in a script or a scene, with no edits to the many duplicated day/night scene lines. `LocaleText` gained source-string tables (`install_source_table`, `translate`): English is deliberately empty (identity), and a future language is installed as a dictionary of source-English -> translated strings. `localization_smoke` installs a temporary table and proves quest titles, dialogue lines, toasts and untranslated pass-through all behave. **Limitation:** the source strings still live in their original scripts/scenes as keys; physically extracting ~1,100 literals into table files is a separate, much larger pass and has not been done. Item names, shop text and world signage are also outside this slice. |
| 2026-11-23 | **Phase 4 leftovers built, and Phase 4 accepted.** The user chose advanced lessons over new spells, and both shop options. `MagicLessons` gained two advanced lessons per teacher (22 total): the Seamstress on held moments and why Fern's names stay filed, Thatch on the smoker and the hive's lack of a Ledger, Corin on the fourth anchor and names kept for the missing, Silas on late debts and the margin. Rewards reuse existing rule keys only, so no save change; Field Notes counts the new total automatically. `VendorCounter.TABLES` gained `thatch` and `orrin`, placed as `ThatchCounter` in the beekeeper cottage and `OrrinCounter` in the Thornridge forge; prices bend with each seller's trust via the existing discount rule. The market machine now restocks with the calendar day and town mood: day one with a neutral mood keeps the authored stock (so old saves and tests are unchanged), other days wobble each slot deterministically and a flourishing/grieving town shifts it by one. `stock_day`/`stock_mood` ride in the machine's save data. `tests/phase4_leftovers_smoke.tscn` covers all of it; all 17 headless suites pass. Phase 4's roadmap row is now **Implemented — accepted** and Phase 5 is the current phase. |
| 2026-11-23 | **Controls screen finished and menu sounds added.** `Settings.REBINDABLE` now includes dodge, heavy attack, use tool and quick slots 1-4, so every recent action can be changed in Controls. `Settings.find_binding_conflict()` compares keys, mouse buttons and pad events within their own kind and the Controls screen refuses a double binding with a written hint; the screen also captures mouse buttons (needed because `use_tool` is middle mouse). No default binding changed. Four short original UI sounds (`ui_click`, `ui_confirm`, `ui_back`, `ui_error`) are synthesised by `tools/make_ui_sounds.py` into `assets/audio/sfx/` and ride the existing UI bus. `UiSounds.attach()` wires every menu button once, skipping child menus that already attached themselves; headless runs stay silent. Attached to the main menu, character screen, pause menu and Controls screen. `tests/phase5_ux_smoke.tscn` covers the new rebindable actions, conflict detection, mouse storage, sound streams and menu wiring; all 18 headless suites pass. |
| 2026-11-23 | **Phases 0-5 accepted; Phase 6 baseline recorded.** The user approved accepting every completed phase and starting performance work, and chose to leave the target hardware open for now. `tests/performance_baseline.tscn` instantiates the real town headlessly and reports scene complexity (it explicitly does **not** claim FPS: headless Godot does not render). Baseline: **4,659 nodes**, 1,706 `MeshInstance3D`, 32 `MultiMeshInstance3D` batches, 116 lights (only **2** shadow-casting), 622 collision shapes, 509 static bodies, ~1.06 s build time and ~73 MiB static memory. The heaviest branches are `Realm` (842 meshes, 67 lights, 2,174 nodes), `Buildings` (288/9/506), `Props` (213/16/596) and `Forest` (119/0/389). The node count is just under the 5,000 soft cap, so the next measurement must be real draw calls and frame time from F3 in the editor, then a Windows export; no optimisation has been made yet, because the hardware target is still undecided. On 2026-11-23 the user played on their laptop and reported **60 FPS**, so the frame-rate target is met on that machine and no optimisation is needed yet. Their laptop uses the F-keys for brightness/other hardware functions: F3 does not toggle the overlay (it is visible anyway) and F4 does not open the cheat console, so alternate key bindings for `debug_toggle` and `debug_cheats` may be useful. |
| 2026-11-23 | **Debug keys made rebindable.** `debug_toggle` and `debug_cheats` joined `Settings.REBINDABLE`, so they appear in the Controls screen and can be moved off laptop function keys without changing any default. `Debug._input()` now ignores debug actions outside `PLAYING`, and the Controls screen consumes a captured key, so rebinding one of these actions no longer toggles the overlay or opens the cheat console at the same time. `phase5_ux_smoke` checks both actions are listed; all 18 headless suites and the performance baseline pass. The next Phase 6 step is still the Windows export. |
| 2026-11-23 | **Boss quests from the two teachers.** The user asked that the NPCs who understand the materials send the player after the bosses, and that their craftable drops be explained when the quest is turned in — without removing any existing dialogue. `BossQuests` is a static service holding two quest definitions. The Blind Seamstress offers **quest.seamstress_spiders** (defeat the Spider Mother only, via the Webbed Stair), and Thatch offers **quest.thatch_bees** (defeat both the Waxen Matriarch and the Thorn-Stinger, via the apiary gate). `MagicTeacher` gained a `boss_quest` export and appends its offer, waiting, turn-in and recipe lines *after* every line it already said, so no prior conversation changed. Defeat checks read `BossRewards` for the Spider Mother and the two `bee.bee.*.defeated` flags for the hives. Turning in pays 30 coins plus themed items once, records outcome/trust through the existing systems, and explains `Spindle Cloak`, `Crownwax Plate` and `Hollowglass Spear`. Both ids are in `QuestLog.DEFS`, so the journal, saves and F4 console know them. Placements carry the new export in `town.tscn`, `seamstress_cottage.tscn` and `beekeeper_cottage.tscn`. `phase0_smoke` no longer asserts a fixed F3 binding because the debug keys are rebindable. `tests/boss_quests_smoke.tscn` covers the full offer/wait/reward/craft flow; all 19 headless suites and the performance baseline pass. |
| 2026-11-23 | **First lore-driven content pass from `Shared_Lore`.** The user asked for more of the written lore to be in the game. A survey of the 2.5 MB `lore/` corpus found the highest-value gaps, and the user chose the text-only top five plus three missing Field Notes lines. Added: a **Project Lantern** slip at the Lavender Field (file `LTR-HOL-Δ`, no year), alongside the patrol NPCs already there; **Elsby's knots** in the Old Loom Tower (named at last, written without a pronoun because Q6 is open); a **Whispering Ground** sign and warning note on the west path naming the Listener Below; the **Freeze / Bloom / Correction** failure states in the Keeper's Office; and the **four ceremonial honeys** in Thatch's greetings in both placements. `ExplorationLog.LINES` gained the three missing written lines for the Farm, Cider Mill and Lavender Field (the areas already ticked the checklist but spoke nothing). No layouts, items or systems changed; the new props use the existing `CaveNote` and sign helpers. `tests/lore_pass_smoke.tscn` checks the notes, the Thatch lines and that no readable text names a year. All 20 headless suites and the performance baseline pass. Remaining from the survey: the Hollow Oak landmark, the Common Table, Woldings, Desirecap, the Delay Protocol reveal, and the unwritten names of the newer interiors. |
| 2026-11-23 | **Mossy and the Hollow Oak built; three lore questions answered.** The user confirmed Mossy is **doll-sized**, that the café NPC "Mossy Villager" should be renamed **"Bell's Helper"**, and that Fern stays **they/them**. `LittleMade` is a new interactable scene parented to Fern in `town.tscn`, so it travels with them; it is built from moss, twigs, bark, amber beads and a green thread, breathes shallowly, and speaks three lines about Elsby's knot and loving without belonging. The café NPC's display name changed in `town.tscn` and `bakery_interior.tscn` (node names kept stable). The Hollow Oak needed no decision: Q29 already placed it in the village centre with a pavilion. The authored tree at (-2, -8) was already the Oak in `build_town.gd`; `TownRealm._hollow_oak()` adds decorative pavilion stones/posts/roof, a sign, a readable note, and a keep-clear circle, without moving any stall or bench. `ExplorationLog` gained a `place.hollow_oak` area and written line. All three answers were recorded in `Shared_Lore/OPEN_QUESTIONS.md` (Q11, Q28, Q29). `lore_pass_smoke` covers both additions; all 20 headless suites and the performance baseline pass. |
| 2026-11-23 | **Q20, Q25 and Q26 answered; first modern-layer slice built.** The user chose the Common Table as **repairing** the Myceliad (a kindness with no brake), the **full modern layer** for Project Lantern, and a fourth cause for the severance: **something beneath the old Asp family mill cuts deliberately, reaching for something**; Lantern found the damage and exploited it, and the Asp family were its guardians. All three answers, plus the deliberate-cuts detail, were written into `Shared_Lore/OPEN_QUESTIONS.md`. The first in-game slice: a new `boundary_office.tscn` interior reached by a signed gate beside the Lavender Field, with two white-suited Lantern agents, a restricted dossier and a redacted missing-person notice; a sealed-cellar note in `cider_mill.tscn` about Cider-Dew, the serpent and the Keeping; and a late `DeepCacheCommonTable` memory in the Deep Network's fourth room explaining that the mending has no stopping point. No year appears in any new readable text, per Q3. `tests/modern_layer_smoke.tscn` checks the office, gate, cellar note and cache; all 22 headless suites and the performance baseline pass. The remaining modern-layer work is the Kansas doorway location and named agent reports. |
| 2026-11-23 | **Kansas doorway and named agent reports.** The second modern-layer slice adds `kansas_doorway.tscn`, a small abandoned interior reached by a second signed gate in the Lavender Field. A `KansasThreshold` interactable is a lone stone doorway with fog haze: looking through shows a forest that does not resemble the Hollow, and the lore explicitly separates this threshold from the Fog Surge. Its two notes record the Keepers' containment ritual (misread by the office as opening instructions), the lavender staying, the team that went through with only one return, and the loss of contact with the observation team. Named agent reports (`Report047`, `ReportVale`) were filed in the boundary office: forest loops, singing children, humming teeth baskets, the sealed survivor report, and Vale's admission that the older cuts were mistaken for an opportunity. No year appears on any new text, per Q3. `ExplorationLog.ROOM_TITLES` names both new rooms. `modern_layer_smoke` covers the threshold, notes, reports and both gates; all 22 headless suites and the performance baseline pass. |
| 2026-11-23 | **Story direction and the opening scene.** The user chose Rowan's goal as **get his life back**: settle the inherited house's debts and obligations so he can leave; the deeper Balancer truth emerges through that struggle. They also chose an in-house opening, halting-but-readable Fern speech, and that this should be built before the ruins work. `FernDoorIntro` runs in `rowans_house.tscn` only after `Game.new_game()` sets `Game.pending_intro`; it sets a `QuestLog` flag before emitting the evening knock, the goal toast and Fern's seven-line broken-English exchange. Loading a save or revisiting the house never replays it. Fern's town dialogue (greeting, quest offer, waiting, trust-high and trust-low lines) was rewritten in the same voice; her street barks are those greetings, since `Npc` has no separate ambient chatter system. The direction and voice rules were recorded in `Shared_Lore/OPEN_QUESTIONS.md`. `tests/story_opening_smoke.tscn` checks the intro text, its placement, the New Game gating and every rewritten Fern line; all 23 headless suites and the performance baseline pass. Ruins environmental storytelling is the next lore task. |
| 2026-11-23 | **Environmental storytelling in the old settlement.** `TownRealm._old_settlement_stories()` dresses the ruins at (11, -74) with a house-shaped pale gap ringed by foundation stones, a row of fallen chair backs and near-colourless honeycomb on a stone. Three `CaveNote` interactables tell the story without a quest: scratched-out names with a door-mark where the last name should be, a pre-Hollow ledger page in a different handwriting by halfway down, and a warning about pale comb from forgotten names. A sign names the site, a keep-clear circle keeps trees out, and the Field Notes line for `place.ruins` now says the forest keeps trying to remember the place. The physical traces are `MeshInstance3D` children and are merged into batches by the existing `TownParts.merge_children`, so only the notes and sign survive by name — `lore_pass_smoke` checks those. All 23 headless suites and the performance baseline pass. |
| 2026-11-23 | **Woldings, Desirecap, Delay Protocol and all seven liminal crossings.** The user chose a Wolding vignette plus bestiary page, Desirecap lore only (no dead item), a late-game Delay Protocol cache, and **full rules for all seven crossings**. Added: a forest-edge shadow with too-deep pawprints and salt/leaf/thread offerings plus a warning note; a Wolding page in the Keeper's Office; a sealed Desirecap pantry note in Bell's private room and a warning in Bell's greetings; and a `DeepCacheDelayProtocol` in the fourth room carrying the canon four-line protocol, the Bone Accountants' three-minute Correction, and the Margins, without answering whether Fern is the First Child. `LiminalCrossing` is a reusable StaticBody3D with seven rule types; failing one returns the player to a safe approach and explains the rule, never trapping them. `CaveNote` gained `sets_fact`, so reading a rule note is the keyboard/mouse equivalent of a spoken command (Q32). The seven crossings are Bramble Span (walk only), Split Rail (borrowed), Honeyed Way (companion/apology at dusk), Rootpath (no held anchor), Parish Well (containers), Seamstress's Well (boards stay) and Orchard Sink (year unremembered); each has a stone, label, gate and rule note. `tests/lore_batch2_smoke.tscn` covers all of it; all 24 headless suites and the performance baseline pass. |
| 2026-11-23 | **Third story batch: goal, spoken words, district lore, creature name.** The user answered Q6 (Elsby is they/them), Q8/Q18 (the 2D sprite is the true Guest; the 3D creature is named **The Hollow's Tongue**), Q12 (Briarwell's Kit in scope), Q14 (whole pantheon canon), Q15 (Thatch Verle canon), Q16 (Marrow as an old name for people who could hold what the Hollow could not remember; Bell and Lirael related in a stranger-than-bloodline way and villagers assumed to be distant relatives), Q17 (bakery girl canon with the crime left off-screen), Q19 (Spider Mother must eat every spider but refuses), Q21 (Angel Moths canon), Q22 (Briarbank fully canon), Q23 (Strawberry Ground a real past disaster), Q24 (Root Club canon nightlife). All recorded in `Shared_Lore/OPEN_QUESTIONS.md`. `RowansGoal` turns 'get his life back' into four journal acts read from existing flags, boss quests, Ledger and discovery. `SpokenWords` defines five approved phrases with keyboard/mouse equivalents: reading a word-stone teaches the word, and Field Notes lists what you know — no voice acting or new input action. `CaveNote` gained `teaches_word`. Ten district notes carry the newly canon lore in the chapel, cemetery, Old Quarter, apiary, market, Webbed Stair and bakery. Player-facing 'Guest' text now says The Hollow's Tongue. `tests/story_batch3_smoke.tscn` covers the goal stages, phrases and notes; all 25 headless suites and the performance baseline pass. |
| 2026-11-23 | **Walking NPCs, dialogue choices, doorstep nights, pie and deeper water.** Villagers now swing their collected leg/arm parts in opposition and bob while moving, easing back to rest when they stop; billboard NPCs get the same bob. The dialogue window gained `open_dialogue_with_choices` and a `choice_selected` signal, with code-built buttons after the last line and no change to existing conversations. `StoryConsequences` turns a choice into trust, mood, counters, Ledger relief and a pie baker: good answers give the oven to Fern, bad ones to Bell and can bring a Tongue out of the mist after a delay. The inherited house now has a real front door: on a new game a knock sounds, **E** opens it to reveal Fern on the step, and three nights each offer a welcome or a "you are not welcome" answer; resting advances to the next night. A pie item and a frantic, crossed-out note from a previous owner wait on the kitchen table and change text with the reputation outcome. Wading now drains stamina, deepens after a few seconds, and the realm scrolls and glints its water materials. `tests/story_batch4_smoke.tscn` covers limbs, choice buttons, reputation, the door, the pie/note and water; all 26 headless suites and the performance baseline pass. |
| 2026-11-23 | **Playtest fixes for the house.** The generic interior door panel, knob and walk-through exit are suppressed in `rowans_house.tscn` (`InteriorRoom.use_generic_door = false`), so `FernDoor` is the only front door: E opens it to reveal Fern, and after the conversation E leaves the house. `Game.exit_interior()` clamps a return to Rowan's house inside the room bounds so the workshop return cannot strand the player against the doorway. Pickup art indoors now rests on its authored surface instead of being forced to the room floor. The frantic pie note and the third-night line now use they/them for Fern. All 26 headless suites and the performance baseline pass. A diagnostic scan found only one high Sprite3D in the house (the desk art at y=1.1); if framed squares still look like floating items in play, their exact names are needed before changing furniture art. |
| 2026-11-24 | **House fixes from a second playtest.** The screenshots showed the front door standing inside the room rather than in the wall; `FernDoor` moved to the wall at z=5.6, its panel and Fern art were reoriented, and the generic exit remains suppressed. The study's billboard desk was replaced with a real four-legged table at y=0.78, and the ledger, teeth basket, aunt's letter and two shelves were moved onto that desk/its wall so they no longer float. The pie and its note sit on the dining table at y=0.86; the note gained `flat_paper` so it lies flat, and indoor pickup art now keeps its authored surface height. The test-room return door now goes straight to Rowan's study with an explicit in-room spawn when no doorstep is recorded, instead of falling back to the town. All 26 headless suites and the performance baseline pass. A third playtest found the pie still under the table; `WorldPickup.keep_authored_height` is now an explicit export set on the pie, so indoor art stays at its authored body height regardless of which scene is current. The tall prop blocking the outdoor cottage door was the **Split Rail** crossing marker: `TownRealm._liminal_crossings()` placed it at (-40,-26), inside HomeCottage's footprint, so the grey stone and its collider sat in front of the painted door. Its single `at` coordinate was moved to (-49,-18) with a safe approach at (-46,-17); the stone, label, gate, keep-clear circle and rule note all follow that one change. `lore_batch2_smoke` and `story_batch4_smoke` pass. |
| 2026-11-24 | **Narrative system Stage 1: Lore Database + First Child chain.** The user approved a connected multiverse where other worlds affect the Hollow only through discoveries, all three journal forms sharing one discovery record, `Shared_Lore` as untouched master with a generated game copy, player-visible reliability instead of author status, both sides of contradictions preserved, static services only (no new autoloads), the First Child chain stopping at the Delay Protocol, archive drift/contradictions, and Field Notes hosting the archive tab with no new key. Added `LoreEntry` (a Resource definition with world_id, timeline_id, author-only status, in-world reliability, author/period/found_at, links and discovery flag), five JSON entries and one mystery under `data/lore/`, and `LoreDatabase` (static service: discover, clues, mystery progress, save/load under `world.lore`). `SaveManager` and `Game` carry the new block; a missing block resets it, so old saves still load. `CaveNote` and `ThreadCache` gained `lore_entry`, so reading a note or late memory records a discovery. Five notes were placed: the oldest ledger and the contradictory Correction in the Keeper's Office, the Bone Accountants in the Old Loom Tower, the Margins at the old settlement, and the canon Delay Protocol text on the existing deep cache. The Blind Seamstress gained two lore-gated lines via `_lore_reaction_lines()`, so a document the player never found is never spoken. `tests/lore_database_smoke.tscn` checks definitions, one-shot discovery, clue counting, save round-trip, the open ending, the world notes and the gated dialogue. All 27 headless suites and the performance baseline pass. Stage 2 (Archive tab in Field Notes) has not started. |
| 2026-11-24 | **Narrative system Stage 2: the Historical Archive tab.** Field Notes gained a `TabContainer` with **Field Notes** (the existing places, rooms, remembered, words and stride lists) and a new **Archive** page, so no new input action was needed. The Archive reads only `LoreDatabase.get_discovered()`: each entry shows its title, author, in-world period, found location and **reliability** — author-only status is never displayed. Contradictory records are visible as ordinary entries, preserving both accounts. Below the entries the page lists each mystery the player has clues for, its question and clue count, and its recorded resolution once all clues are found; the First Child resolution deliberately stops at the protocol and keeps the final question open. `lore_database_smoke` now verifies both tabs and the Archive's scrollable entry list; all 27 headless suites and the performance baseline pass. Stage 3 (character knowledge and dialogue) has not started. |
| 2026-11-24 | **Narrative system Stage 3: character knowledge.** `CharacterKnowledge` is a static service mapping each `npc.<name>` id to the small set of lore entries that person could plausibly know. `take_lines()` returns lines only when the player has discovered the entry (and any optional prerequisite) and the person has not already said it, marking it spoken with a `lore.said.*` QuestLog flag. Nine villagers have authored knowledge: the Seamstress (ledger, Bone Accountants), Bell (ledger from her own memory of a nameless child), Silas (Accountants, Correction), Corin (Accountants), Sister Holloway (Correction), Crow Collector and Moth Dancer (Margins), and Thatch (Margins). Fern has none, so she never speaks history that belongs to other people. `Npc`, `QuestNpc`, `MagicTeacher`, `ChapelKeeper` and `CharmPeddler` append these lines to their existing conversations; no current dialogue was removed. The Seamstress's old hardcoded reaction was moved into the service, so the chain still works and is now testable. `lore_database_smoke` checks gating, one-shot behaviour, Silas's two entries and Fern's silence; all 27 headless suites and the performance baseline pass. Stage 4 (multi-stage mystery quests) has not started. |
| 2026-11-24 | **Narrative system Stage 4: the First Child investigation.** `MysteryLog` is a static service that turns lore clues into a staged journal quest. Its stages come from the mystery JSON: the first clue starts `quest.first_child`, the summary changes after three clues, four clues leave it open, and the fifth completes it. The ending is recorded once as the `protocol_read` outcome in `WorldState`, pays 40 XP, earns one point of trust with the Seamstress, and prints the written resolution — which names the Delay Protocol but keeps the final identity question open. `protocol_read` was added to `WorldState.OUTCOMES` so the record stays in the quest vocabulary. `QuestLog` gained dynamic summaries, re-applied after a load by `LoreDatabase.refresh_all_mysteries()`; no new save block was needed. `SaveManager` and `Game` clear or re-apply the derived state. `tests/lore_database_smoke.tscn` checks the staged summary, the open four-clue state, the single ending, the XP and the save round-trip; all 27 headless suites and the performance baseline pass. Stage 5 (world reactions) has not started. |
| 2026-11-24 | **Narrative system Stage 5: world reactions.** `LoreWorldReactions` is a static service that derives two WorldState facts from the investigation: finding the oldest ledger crosses out a name on the old settlement board, and resolving the First Child quest leaves a small pale silk mark in the Keeper's Office. `LoreReactiveProp` and `LoreReactiveMesh` are tiny helpers that make one existing prop follow a fact and listen for `town_state_changed`; nothing new is saved because the facts already are. After a load, `LoreDatabase.refresh_all_mysteries()` re-applies both. `tests/lore_database_smoke.tscn` checks both facts and that the silk mark is visible only after the resolution. All 27 headless suites and the performance baseline pass. Stage 6 (conflicting timeline view) has not started. |
| 2026-11-24 | **Narrative system Stage 6: conflicting timeline view.** Field Notes gained a third tab, **Timeline**, beside Notes and Archive — still no new input action. `HistoricalTimeline` is a static service reading `data/lore/timelines/hollow_main.json`, where each event holds an `outside` account (author-only chronology) and a `village` account, plus a source lore id and a contradiction flag. An event appears only after its source record is discovered. The UI shows the two accounts in side-by-side columns, counts disagreements and prints "These accounts do not agree. Both stay filed" on the contradictory event; nothing is reconciled. Contradictions remain visible rather than being corrected. `tests/lore_database_smoke.tscn` checks the tab, event order, the second account, the contradiction count and that unknown records stay hidden; all 27 headless suites and the performance baseline pass. Stage 7 (other stories and worlds) has not started. |
| 2026-11-24 | **Narrative system Stage 7: other worlds, separate histories.** Added three lore entries with non-Hollow `world_id`s — Briarbank's markets and the Strawberry Ground disaster under `briarbank`, and Kit under `briarwell` — plus two independent timelines (`briarbank_main`, `briarwell_kit`) alongside the Hollow's. Each timeline has its own order and note saying it is not folded into the Hollow's chronology; the Archive shows a world label for non-Hollow entries and the Timeline tab prints "separate from the Hollow's chronology". The three notes already in town now record those entries when read. None has a `mystery_id`, so another world never starts a Hollow investigation or changes its world state — the connected-multiverse rule that other worlds affect the Hollow only through discoveries is preserved. `tests/lore_database_smoke.tscn` checks the three timelines, entry ownership, the world notes, and that other worlds do not enter the Hollow's four events; all 27 headless suites and the performance baseline pass. This completes stages 1-7 of the narrative framework. |
| 2026-11-24 | **Wider-world location registry and map groups.** The user chose data + map without fake travel, question marks without totals, and Briarbank/Briarwell/Redmere as the first connected stories. `WorldLocations` is a static service registering **48 planned markers**: 7 settlements, 9 wilderness regions, 9 landmarks, 7 crossings, 2 additional locations and 14 places inside Mycelgrove. Markers carry category, world_id, a lore entry and an optional real travel scene; only markers with a real non-town scene become clickable, while lore-only ones read "story place" and unknown ones read "???". The map's Known Places panel groups markers by category without revealing counts; reaching villages/areas discovers their markers, and finding a linked lore entry discovers its marker. Discovery saves under `world.locations` and old saves reset cleanly. Added Redmere's lore entry, its own timeline, and a market notice. `tests/world_locations_smoke.tscn` checks the 48 markers, category counts, lore-linked discovery, save round-trip and grouped map display; all 28 headless suites and the performance baseline pass. No new physical regions were built. |
| 2026-11-24 | **First physical new region: Redmere.** Added Redmere to `TownRealm.VILLAGES` at (310,-250) in the eastern bone country: a painted green, rim rings, lane, six houses, well, benches, lanterns, garden beds, a flag with a new pale-bone emblem, six villagers including the Bone Keeper **Ossa Marrow**, gather nodes and a door to a new interior. `_redmere_dressing()` adds pale bone growth and red boundary roots around the green. The interior `redmere_burial_house.tscn` holds a `CaveNote` that reveals the Peacekeeper lore. Added `lore.redmere.peacekeepers` and a second event in Redmere's own timeline. `CharacterKnowledge` gained two gated lines for Ossa Marrow. A Redmere well and a hidden bone memory pay once under existing reward flags. `tests/world_locations_smoke.tscn` checks the settlement, its door, interior note, well, hidden memory, NPC and lore; all 28 headless suites and the performance baseline pass. Other planned regions remain map/lore markers. |
| 2026-11-24 | **Second physical new region: Briarbank.** Added Briarbank to `TownRealm.VILLAGES` at (-238,254) on the outer southern route: painted green, six houses, well, benches, lanterns, garden beds, a flag with a cake-slice-and-hoof emblem, six villagers including the cake-trader **Tamsin Knead**, gather nodes and a door to a new interior. `_briarbank_dressing()` adds hay bales and a boarded cake crate. `briarbank_market_house.tscn` holds the two-mark contract note revealing `lore.briarbank.guilds`; that lore entry and a third event were added to Briarbank's own timeline. `CharacterKnowledge` gained two gated lines for Tamsin. A Briarbank well and a hidden unclaimed-crate memory pay once under existing flags. `tests/world_locations_smoke.tscn` checks the settlement, door, interior note, well, hidden memory and NPC; all 28 headless suites and the performance baseline pass. |
| 2026-11-25 | **Three approved UX additions: villager answers, deeper water, main-menu Credits.** The user chose all-talkable-NPC dialogue choices, deeper water, and a Credits button on the main menu, and confirmed **no voice acting**: text stays primary so Q32's keyboard/controller equivalent holds. (1) `NpcDialogueChoices` is a static service that appends three answers (Thank them / Ask about the Hollow / Speak coldly) to any villager conversation; kind and cold answers move trust, mood and a once-per-person-per-day counter, while Ask reads only knowledge the player has already discovered. The day stamp is a counter value, not a new save key per day. (2) `RiverWade` gained six recycled ripple rings, entry/step/exit splashes, a muffled underwater bed and a gentle downstream current exposed through `PlayerController.set_environment_current()`; bridges remain outside the area. All four water WAVs are synthesised by `tools/make_water_sfx.py`. (3) `credits_screen.gd` is a code-built main-menu panel (no scene edit, no new key beyond `menu.credits`/`credits.title`) listing original, generated and companion-2D work, with a clearly marked `ASSET_CREDITS` list for any outside asset added later. `tests/npc_choices_water_credits_smoke.tscn` adds 29 checks, including the menu round trip: opening Credits hides the menu buttons and closing it must show them again. That round trip was added after a playtest found an empty screen on exit. A second playtest found the river still read as a flat blue strip, so the tiled `StandardMaterial3D` water was replaced with a shared `water.gdshader` + `WaterMaterial` factory: three animated sine wave trains perturb a normal, screen texture supplies refraction and a fresnel-weighted reflection of what sits above the surface, and depth comes from the real screen-space gap plus a UV.width profile on ribbons (dark centre, pale foamy banks). The old light-blue cross-bars were switched off because they read as paint. The shader animates from built-in `TIME`, so no script edits a uniform per frame. A third playtest showed the authored `SouthRiver`/`EastRiver` in `town.tscn` still had a bright blue cross-bar (they used `TownRibbon`'s default `ripples = true`) and read green because their alpha was 0.62. The default is now `ripples = false`, the material lifts the tint toward teal/blue, floors alpha at 0.9, weights the water body over the refracted ground, and tints the screen-space reflection toward sky. The smoke suite is at 30 checks. All suites pass except the pre-existing stale `lore_database_smoke` count of three timelines (four now exist, since Redmere). |
| 2026-11-25 | **Changing sky profiles with real sky reflections.** The user approved all three earlier options and asked for day, night, fog-surge and other-weather skies. Four 2K CC0 panoramas from Poly Haven were added under `assets/sky/` (with a README and Credits entries): clear day `kloofendal_43d_clear_puresky`, night `qwantani_night_puresky`, fog surge `kloofendal_misty_morning_puresky`, rain/mist `kloofendal_overcast_puresky`. `SkyDirector` is a static service that chooses a profile with priority surge > night > weather > clear; `SkyDirectorNode` is a plain node created by `TownRealm` as a sibling of `WorldEnvironment` and `FogSurge`, applies a `Sky` built from `sky.gdshader` (HDRI plus original drifting cloud noise, realtime radiance at 256 px), and hands the same HDRI to `WaterMaterial.set_sky()`. The water shader now reflects the active sky panorama along the wave normal, with the old screen-space reflection as a fallback. `FogSurge.is_surging()` was added. `tests/sky_director_smoke.tscn` has 21 checks; all suites pass except the stale `lore_database_smoke` timeline count. A playtest then showed a flat pale-grey sky: Godot applies scene fog to a sky shader at full strength, so `render_mode disable_fog` was added to `sky.gdshader`. A second playtest showed wedge artifacts at the sky's pole, so clouds now use direction-space noise instead of `SKY_COORDS`. The user then supplied the Hollow's astronomy canon: a warm Sun, an irregular Moon (double / pale green / shadowed), unsteady stars whose constellations shift overnight, and five visible planets - Vermis, Glissen, Shroud, Ebonlight and Fallow Twin. All are drawn procedurally in `sky.gdshader` from `day` and `hour`; `SkyDirectorNode` feeds the clock, a weather/fog obscurity value and the Ledger imbalance (for Ebonlight's flashes). `CelestialBodies` is a static service holding the names, lore strings and the moon-variant/constellation rules for later dialogue or a star chart. A playtest at 1280x720 showed the HDRI sun as a huge white wall and FPS at 53, so the sky now Reinhard-compresses the panorama before adding our own sun, the planet/moon disc radii were roughly doubled, cloud noise dropped from three octaves to two, and all star/planet/sun maths was moved into an `else` branch so the radiance cubemap pass only draws the cheap sky colour. `sky_director_smoke` is at 37 checks. A playtest confirmed 60 FPS and larger planets but still showed hard-edged white polygons in the sky, so the clear-day profile was swapped to `qwantani_dawn_puresky_2k.hdr` - a soft, low-contrast panorama with no baked-in sun disc. The old `kloofendal_43d_clear_puresky_2k.hdr` remains in `assets/sky/` but is unused (not deleted, per the no-delete rule); the README marks it so. Credits and the smoke test were updated, now 38 checks. A further playtest showed large hard-edged grey facets still covering the sky: they were the cloud noise cells, not the HDRI. The cloud UV frequency was raised roughly fourfold, the smoothstep widened, every profile's cloud amount lowered, and the clear-day tint shifted toward blue. That still produced facets and dropped FPS to 37, so the procedural cloud layer was removed entirely: the sky is now the smooth HDRI plus the celestial bodies only, and the `clouds` uniform/data were deleted from the profile service. The HDRIs' own haze supplies cloud feel without shader noise. A final playtest confirmed a clean blue gradient, visible Vermis/Glissen and 59 FPS, so the sky work is accepted for now. |
| 2026-11-26 | **Lore-faithful move of the cider mill and lavender field, with an autumn pocket.** `Shared_Lore/CANON.md` was read only: the Farm is southeast (left in place), the Cider Mill is west-southwest on the old Stonebridge road in eternal autumn with Fallmemory, and the Lavender Field is beyond the Hollow boundary - a landmark, not a town, not a guaranteed exit. In `town_realm.gd` the mill moved to `(-272, 96)` and the lavender field to `(-424, 52)`, both still reached by extended tracks; patrol NPCs and the Field Notes circles moved with them. An 82 m `AUTUMN_RADIUS` around the mill adds a warm floor, fallen-leaf billboards from one generated texture, pumpkins, leaf heaps, a sign, and trees tinted scarlet/rust/gold/amber/fading-green from a separate RNG stream so the rest of the forest layout does not shift. The lavender was left walkable (the unanswered question defaulted to the recommended boundary-landmark option). `lore_pass_smoke` gained site checks; gathering, lore, modern-layer, world-locations and the baseline all pass. The headless node count rose to 5374, above the 5000 soft cap, though the user's machine holds ~60 FPS. |
| 2026-11-26 | **Follow-up: leaf crunch, Fallmemory notes, stale test fixed.** The user approved all three. `tools/make_autumn_sfx.py` synthesises two alternating dry leaf-step clips into `assets/audio/sfx/`; a new plain node `AutumnAudio` (created by `TownRealm` at the mill) plays them on the SFX bus while the player moves inside the 82 m pocket. `cider_mill.tscn` gained two flat-paper `CaveNote`s beside the sorting table and press: the Fallmemory ledger (portable season, roots drawing settled memories from the Myceliad) and an unlabelled barrel label warning about the First Cider and its Hearth-Silk seal. Both are yearless like every other lore note. `lore_database_smoke`'s stale timeline count was corrected from three to four and now also asserts Redmere's timeline. `lore_pass_smoke`, `modern_layer_smoke`, `lore_database_smoke` and `gathering_smoke` all pass. |
| 2026-11-26 | **Footsteps, Fallmemory item and a small realm performance pass.** The user approved all three. `tools/make_footsteps.py` synthesises wood, stone and grass clips; a new `FootstepAudio` player child plays them while walking, choosing wood inside an `InteriorRoom`, stone in the market square and grass elsewhere, and staying quiet while wading or in the autumn pocket so it never doubles the water/leaf emitters. A `Fallmemory` consumable (28 memory, 10 silk) was added with an original SVG icon, registered in `ItemDatabase`, and placed as a saveable flask in `cider_mill.tscn`. For performance the tree target fell 1350 -> 1200, the distant tree wall 300 -> 220, and leaf litter 240 -> 140; the baseline now also prints total batched instances (12036). Headless nodes fell 5374 -> 5322 and meshes 2034 -> 2012. `performance_baseline`, `phase2_smoke`, `lore_pass_smoke`, `modern_layer_smoke` and `gathering_smoke` all pass. |
| 2026-11-26 | **FPS regression fix in the sky renderer.** The user reported FPS at 30. The cause was `TIME` in `sky.gdshader`: Godot rebuilds the sky radiance cubemap every frame whenever a sky shader uses TIME, at realtime quality. The shader now takes an `anim_time` uniform advanced at 2 Hz by `SkyDirectorNode`, the sky uses `PROCESS_MODE_INCREMENTAL` with a 128 px radiance map, star and sun maths is gated to pixels where it can be seen, the planet helper returns early beyond four radii, and the Glissen bee loop is gated to the planet's neighbourhood. `sky_director_smoke` asserts the incremental process mode. The first two attempts hung headless Godot because the new conditions used GDScript's `and` instead of the shader language's `&&`; after that syntax fix all suites pass again (sky 38 checks, gathering 468, lore, modern-layer, baseline). |
| 2026-11-26 | **Bone-gate loop fixed; house variation, town art and home contents.** `AreaGate` now arms only when the player is `arm_radius` (4 m) away, checked every 0.2 s instead of on the instant they leave the collision box; the old rule re-armed at the interior return point and bounced the player straight back into the Bone Meadow. New `tests/area_gate_rearm_smoke.tscn` proves both states. For the chosen house pass, `tools/make_house_art.py` draws four original 240x340 cuts (bog, slate, bone, market) used by the matching outlying towns, while the Hollow keeps its three carried-over cuts; `TownBuilding` now has seven cuts and `_villages()` assigns one per town. Every `InteriorRoom` now gets a painted one-shot chest and a wall shelf with a fixed lore-appropriate item (honey, sporebread, bone shards, Fallmemory, iron ore and so on), saved by layout/accent; larger home layouts also gain a stud partition with a doorway. `modern_layer_smoke` and `lore_pass_smoke` were updated; gathering, phase3, world-locations, sky, gate and baseline all pass. |
| 2026-11-26 | **Per-house loot pools, partitions everywhere and cottage-style town art.** `InteriorRoom.HOME_LOOT` became small per-layout pools; `accent` (set from the scene name) picks a different chest item and a different shelf item for each house, while the Cider Mill is pinned to Fallmemory as a named landmark. Partitions now go into every layout large enough for a doorway except Rowan's house and the café, which already have hand-authored ones. `tools/make_house_art.py` was redrawn to match the carried-over cabin cuts: mossy stone footing, layered thatch strands, timber framing, smoke, warm windows, picket fence, barrels, soft blur. The user confirmed FPS is good again. All checked suites pass. |
| 2026-11-27 | **Phase 7 opened, first activities slice: fishing and the Ledger investigation.** The user supplied a large activities proposal and chose adaptive difficulty, mixed practical/story/collectible rewards, and both time behaviours. Fishing is a real button-driven mini-game: four spots on the South River, cast window that narrows with `FishingLog.mastery()`, a bite wait, tension/direction reeling, three catches (riverfish, bellfish, a voice that calls Rowan's name), and a 4-minute clock advance per catch. `FishingLog` saves under `world.fishing`; `Game.new_game()` resets it and `SaveManager` carries it. The Ledger investigation uses four readable notes that set `WorldState` facts, a signed board, three explanations, one correct outcome, one quest (`quest.ledger_impossible_entry`), a Silas trust point and a ledger-page reward, with **no** time advance. Three original fish icons and item definitions were added to `ItemDatabase`. `tests/phase7_activities_smoke.tscn` has 31 checks; phase3, gathering, modern-layer, lore and baseline still pass. The roadmap now marks Phase 7 in progress. |
| 2026-11-27 | **Phase 7 second slice: baking, weaving and the Almanac.** The user's activity-rules document was applied: three difficulty bands hidden behind performance (oven time shortens with batches, weaving tension breaks after three mistakes), five reward kinds (food/materials, recipe and pattern flags, villager trust, Almanac collectibles, lore discoveries), three time categories (baking/fishing advance the clock; weaving pauses; scheduled events planned later), failure-as-story (burnt bread is still accepted by Bell; broken threads are repaired), and no new input actions or autoloads. `BakingStation` lives in both bakery layouts; `WeavingLoom` in the Old Loom Tower with three patterns, one of which reveals a missing evening. `HollowAlmanac` is a read-only static service shown as a fourth Field Notes tab, so no new key was needed. `phase7_activities_smoke` grew to 35 checks; gathering, modern-layer, lore, phase5 and phase1 still pass. |
| 2026-11-27 | **Phase 7 third slice and lair-only cave art.** Beekeeping and tracking were added as world-time activities: hive signals (circling, knocking, silence) mapped to actions at Thatch's apiary, with disturbed colonies remembered as failure; a forest-edge trail with three clues and a wrong-answer-allowed conclusion. Both feed the Almanac, which grew to six sections. The user supplied `downloads/cave_tileset.png`, copied to `assets/from_2d/source/`; `WildCaves` gained `lair_tileset`, set **only** on `spider_lair.tscn`. Painted brick materials use triplanar crops of the atlas, plus billboard barrels, wall torches with warm lights and a column placed at chamber edges away from the arena. Wild caves and Web Below keep plain rock. `phase7_activities_smoke` is at 37 checks, gathering at 471, Web Below still passes. |
| 2026-11-27 | **Cave art corrected; clockwork and music added.** A playtest showed the painted atlas stretched across whole cave boxes with transparent holes. The lair's rock/floor materials are solid again and the tileset is used only as placed props (barrels, torches with warm lights, a column and rock clusters) at chamber edges; Web Below and wild caves are untouched. Clockwork is a three-gear alignment puzzle in the Lower Works (time paused) that drains a forgotten passage and pays a Brass Gear; jams reveal a hidden mechanism. Music is a bell melody puzzle at the chapel (time paused) that pays a Bell Chime; a wrong sequence can reveal the extra note between the notes. Two new items/icons were registered. The Almanac gained a seventh section and `phase7_activities_smoke` reached 43 checks; gathering and Web Below still pass. |
| 2026-11-27 | **Gardening depth, a repeatable festival and fishing species.** `GardenPlot` gained companion planting (flower or wild mint beside the crop) and clean-water watering, both saved and both changing yield/growth; discoveries are QuestLog flags. `VillageFestival` is scheduled on every fifth day of the seven-day cycle with three competitions gated by fishing/baking/weaving practice; it is repeatable, never permanently missable, and pays ribbons as items/favors rather than coins. Fishing expanded from three to eight species: Bramblefin, Goldstripe, Buttonfish, Root-Slip and rare Threadfin join the existing Riverfish, Bellfish and voice mimic; catch tables depend on location, night and rain. Five original fish icons and item definitions were registered. The Almanac now records the extinct Lantern Minnow and lost Silver-Bell Newts as ecology clues. `phase7_activities_smoke` is at 61 checks, gathering at 473; modern-layer, lore and Web Below still pass. |
| 2026-11-27 | **Apothecary and moth catching finished as two separate mini-games; unused house art removed.** Both stations already existed as invisible, repeatable quizzes, so this pass made them playable rather than adding new systems: each now has a code-built visible prop (a specimen bench with jars and a lantern post with a watch board), a raised collider at hand height, correctly shown feedback messages, one reward per case/moth via `QuestLog` flags, and a bag-full refusal that spends nothing. Moths stay a night-only activity (20:00–06:00) and still pay dust plus the one-time Moth Dancer line; the apothecary still pauses the world. No new input action, autoload, item or save-version change. The user approved deleting the four generated `house_*_cut.png` files and `tools/make_house_art.py`: the generated cuts had already been replaced by the three carried-over cabin sprites, and the red-roof house in the playtest screenshot was one of those old cuts. `phase7_activities_smoke` grew from 65 to **78 checks** with real interaction tests for both games. A stale assertion in `tests/lore_database_smoke.gd` still expected three Field Notes tabs after the Almanac tab was added in Phase 7, so it now expects four; the full headless sweep passes (the developer-only `equipment_lab.tscn` is excluded because it has no test exit). |
| 2026-11-27 | **The Main Menu becomes a living storybook page.** The user chose a first playable slice, time from the newest save (twilight when none), existing assets only, and a read-only Almanac button. Added `scenes/menu_village.tscn` + `features/ui/menu_village.gd`: a lightweight cinematic view from just outside the Hollow (signpost, cobble path, five painted cottage cuts, bell tower with a swaying bell, market stalls, forest billboards, smoke, drifting spores, and an abandoned window that briefly lights up). Lighting and fog come from the saved hour in four bands; the full town is never loaded in the menu. `features/ui/storybook_style.gd` and `features/ui/storybook_button.gd` give **only the main menu** an aged-paper palette and hover marks (mushroom, silk threads, travelling amber light) drawn by a child control so native button text still renders. `main_menu.gd` adds Load Story (slot list) and Almanac panels and promotes Continue Story when a save exists; Credits and Settings keep their own screens, node names and styles untouched. Locale strings were rewritten in `features/i18n/locale_text.gd` and `tests/localization_smoke.gd` updated. New `tests/menu_storybook_smoke.tscn/.gd` checks the backdrop, panels, palette and time bands; all menu-related suites still pass. |
| 2026-11-27 | **Menu slice 2: a watcher, story reactions and richer day/night.** `MenuVillage.read_story()`/`story_from_data()` read quest flags, world facts/outcomes and discovered locations from the newest save **without loading a gameplay scene or changing a service**. A repaired chapel bell (quest flag or `fact.chapel_bell.rings`) swings properly and lights the tower; discovered outlying places put small lit silhouettes on the distant horizon; a restored Myceliad greens the forest and a slain one greys it. The unnamed `ForestWatcher` appears only sometimes (40% base chance, +12% per discovered place, capped at 95%), faces the forest or the player, then walks behind a tree and is gone. Time dressing adds morning mist/birds, afternoon villagers, dusk lanterns and night silhouettes/stars/violet lights, with only one group visible at a time. The figure's identity stays unresolved, as requested. `menu_storybook_smoke` grew from 31 to **48 checks**, including a save-in-memory story reaction; Credits and Settings remain untouched. |
| 2026-11-27 | **Menu slice 3: the watcher has a name, and the village reads more of the save.** The user chose **The Hollow's Tongue**, revealed after a fog encounter, and all three extra changes. `FogSurge` now records `fog.first_encounter` in `QuestLog` when it first sends a creature out of the mist; the older `fact.story.mishap.triggered` also counts, so existing saves reveal it. Once revealed, the watcher swaps its anonymous silhouette for the real `guest.png` art and a small name label. `MenuVillage.story_from_data()` now also reads discovered lore, Ledger imbalance and the saved day. Rain or mist dressing comes from `Weather.kind_for_day(day)`, repaired stalls/crypt/Underroot glow follow their existing facts and flags, and the forest tints colder or violet as the Ledger rises while `fact.moth.hidden_place` adds a faint light. No new lore was invented: the Tongue's identity follows Q8. `menu_storybook_smoke` grew from 48 to **58 checks** with in-memory story reactions; `gathering_smoke` asserts the fog flag. Credits and Settings are still untouched. |
| 2026-11-27 | **Grounded house and tree art from a playtest.** The painted cuts were floating slightly because the sprite quads were centred at half height while the artwork carries transparent rows under its base. `TownBuilding._sprite_facade()` now sinks the quad by `BASE + 4%` of its art height, and `TownProp._sprite()` sinks all roadside billboards by 5% of their height. Textures, footprints, colliders, door plates, save ids and realm tree layouts are unchanged; the batched forest already had its own sink. `lore_pass_smoke` asserts both the house facade and a roadside tree now sit below the old centre line. |
| 2026-11-28 | **Fern and Eli talk to each other.** The user chose both scenes and overheard speech bubbles rather than a blocking panel. `features/npc/npc_pair_chatter.gd` watches the two real NPCs: during the day it plays a six-line silk-hiding counting game, in the evening a six-line grammar lesson ("I don't know"), using the established canon that Eli teaches Fern English and that false children supervise the village games. Lines alternate as small `Label3D` bubbles above each speaker; nothing pauses the game and the NPCs remain talkable. Eli's market placement moved to `(12, 0.05, -1)` on Fern's existing route, and `TownRealm._npc_pair_chatter()` adds a scheduled 18:00–21:00 Eli placement for the lesson. A 95 s cooldown stops an instant replay. New `tests/npc_pair_chatter_smoke.tscn/.gd` has 26 checks; no input action, autoload, save change or new art was added. A playtest showed the bubbles never appeared: the proximity `Timer` was built but never started, so the first test only proved `play_now()` worked. The timer now starts in `setup()` and the suite checks the real `_check()` path with the two NPCs placed 1 m apart. A follow-up playtest worried that the market machine or other villagers might keep them apart, so after 18 s of waiting in a valid window the chatter now calls them over to a clear market spot: it pauses their wandering, walks both there, plays the scene and restores their wandering afterwards. The suite is at **32 checks** and covers the fallback path too. |
| 2026-11-28 | **A forgotten ruin quarter at the old settlement.** The user supplied the CC0 `Fantasy Ruins Pack` and asked for a few pieces placed naturally outside town as buildings the villagers have forgotten. Four pieces (roofless hall, free arch, speaking stones, small temple) were converted from the pack's DAE files to GLB with Blender 4.5: the original `<init_from>` paths pointed at the author's machine, so they were rewritten to local texture names first. Only the four pieces and their extracted textures ship, under `assets/models/ruins/` with a CC0 README; the 30 MB source pack was not copied. `TownRealm._forgotten_quarter()` scales and turns them around the existing ruins at `(11, -74)`, adds keep-clear circles and simple collision for the two solid buildings, and places one readable note; Field Notes' `place.ruins` line now names the unnamed quarter while keeping its older "house-shaped gap" wording. New `tests/ruin_quarter_smoke.tscn/.gd` has 24 checks. Headless scene complexity rises to 5,481 nodes / 2,065 meshes (still within the user's 60 FPS playtest experience). |
| 2026-11-28 | **Source asset packs moved in, without putting them in the game.** The user asked for the remaining Downloads art to live in the 3D project's asset folder but not be used yet. Zips stay intact under `assets/source_packs/3d/` (Fantasy Ruins Pack x2, Kenney Nature Kit 2.1, modular terrain collections) and `/2d/` (town RPG pack); loose PNGs (cave/forest/town/dirt tiles, winter birds, and the `(1)` duplicates) moved to `assets/from_2d/source/downloads/`. Both copies of every duplicate were moved - nothing was deleted or renamed, and the pre-existing `assets/from_2d/source/cave_tileset.png` was left alone. README files record licence status: ruins, Nature Kit and town RPG are CC0; the modular terrain zip has no licence file and stays source-only until verified. Godot imports the small PNGs without errors; no scene or script references any of it. |
| 2026-11-28 | **First 2D → 3D conversion: forest house front (prototype, awaiting approval).** Following the user's preservation rules, a dated backup of all Hollow_2D assets was made at `Backups/2026-11-28_pre_conversion/Hollow_2D_assets/`, then a **copy** of `Pixel-Art Forest Village Asset Sheet.png` crop `Rect2(0,391.9027,252.46786,344.6233)` was saved as `assets/from_2d/textures/Pixel-Art Forest Village Asset Sheet__house_front.png`. `assets/models/from_2d/forest_house_front/forest_house_front.tscn` keeps that artwork unshaded on the front plane with alpha-cut and nearest filtering, and adds separate side walls, back, foundation, roof, chimney and a simple collider behind it. A README links the prefab to the exact source sheet and crop. New `tests/asset_conversion_smoke.tscn/.gd` has 26 checks covering source metadata, transparency, untouched front art, facade orientation and separate geometry; the source sheet's SHA-256 is unchanged and matches the backup. A playtest found the painted face was on the far side, so the art now sits at -Z with the new walls behind it; the user then reported the new back/sides were plain grey, so a separate copied texture from `Rustic Pixel Wood Texture Set.png` now covers those walls (the original sheet's hash still matches the backup). The user then asked for the back to reuse the front art, so `ArtBack` carries the same crop, flipped horizontally, on the rear face; the wood-textured walls sit behind it. A playtest then found the rear art was hidden inside the back wall's thickness and only a strip of painted roof showed above the new roof, so `ArtBack` moved to z = 1.65 (outside the wall) and the roof/chimney were raised above the painted eaves. The user then said the walls looked strange, so they were extended to the eaves, set unshaded so the copied wood art keeps its colours, and the flat high slab was replaced by two pitched roof pieces. A further playtest showed the tall walls showing through the painting's transparent roof area and the roof/chimney protruding, so the walls were lowered back to the painted eaves (3.2 m) and the roof pieces shrunk and tucked behind the artwork. One more playtest showed a gap between the two roof slopes, so they were moved to ±0.848 m at the same height, making their inner edges meet at the ridge. The user then asked for the art roof to be on the real roof, so a third separate copy (a 60×40 fully opaque patch of the painted thatch, crop `(135,110,195,150)`) now textures both pitched roof slabs. The user then asked for walls with the painted windows and a roof chimney with smoke, so two more separate copies of the same crop were made: a window pair `(55,210,105,270)` placed on both side walls, and a chimney/smoke patch `(50,0,150,115)` on a sprite above the roof, hiding the plain grey chimney box. The user then asked to enlarge the windows, move the front art onto real front/back mesh faces (back using a mirrored texture copy) and remove the `Art`/`ArtBack` sprite planes once the art was on the house. A playtest then showed the side walls still read as mostly wood with tiny window patches and the door/painted details were missing, so those patches were removed and full-art mesh faces (`LeftFaceArt`, `RightFaceArt`) were added to the sides using the same crop and its mirror. The user then chose full art (door included) on all four faces, and the transparent gaps in the crop were letting the wood show through, so separate filled copies (transparent areas filled with a colour sampled from the painting) now cover all four faces, with the mirrored copy on the back and left. The suite is at 47 checks. Nothing is placed in gameplay and no second asset has been converted. |
| 2026-11-28 | **Blender woodland cottage replaces Rowan's exterior house.** The user supplied a GLB+scene from the OneDrive copy of the RPG. Both were copied into the canonical project (`assets/models/hollow_woodland_cottage.glb`, `features/world/structures/hollow_woodland_cottage.tscn`) without touching the OneDrive source. The copied scene's `Model` node needed `parent="."` for Godot 4.7; the model was scaled to 70% and its colliders/door anchor resized. `scenes/town.tscn` now instances the cottage as `Buildings/RowansHouse` instead of a `TownBuilding`, keeping the node name, transform and the separate `Gates/RowansHouseDoor` into `rowans_house.tscn`; the gate moved to `(25.38, 1.2, 7.6)` and the house was turned to face the square. The interior room, quests and save IDs are unchanged. `lore_pass_smoke`, `gathering_smoke` and `phase3_smoke` pass. |
| 2026-11-28 | **Fixed the interior exit after the cottage swap.** The user could not leave Rowan's house: with no Fern knock active (for example after loading a save) `FernDoor.get_interaction_text()` said "The door is still" and `interact()` returned without doing anything. The door now offers "Leave the house" and calls `Game.exit_interior()` whenever no conversation is active, and falls back to exiting if no dialogue window exists, so the three night conversations are untouched. `story_batch4_smoke` checks the silent-door prompt; all 37 headless suites pass. |
| 2026-11-28 | **Matching painted houses replaced by the Blender cottage.** The user identified the antler/dark-roof art as `cottage_b_cut.png` (painted index 1) and asked to replace only houses with that art. `TownBuilding.resolved_sprite_choice()` exposes the seeded default so `TownRealm._replace_cottage_b_houses()` can swap those buildings (authored town houses and runtime village houses) for the `hollow_woodland_cottage.tscn` GLB, keeping names, positions, facing and small seeded scale variation, and re-adding door plates/window lights. Rowan's already-replaced house, the other two cuts, chapel, towers and ruins are untouched. `lore_pass_smoke` checks no antler facade remains; `gathering_smoke` now accepts the GLB bakery with its door plate. All 37 suites pass. Headless complexity rose to 7,280 nodes / 3,833 meshes, so FPS should be rechecked in play. The user then reported that house 2 was not visible: the first filter had also swapped towers/ruins that happened to use cut 1 (`OldLoomTower`, `HiveTower`, `AbandonedRuin`, `RuinsB`, `GoneRuin`). The filter now only replaces COTTAGE/LONGHOUSE buildings, so those landmarks keep their original art and the antler GLB remains on the matching homes (bakery, Toothkeeper's, Bell Cottage, East Row Cottage, Honey Store, Row Cottage B, and village houses). `lore_pass_smoke` asserts the landmarks stay painted; all 37 suites pass. The user then asked to keep every other house individual and replace only the one at (59.4, -31.5), identified as `BeeCottage` at (54.5, -31.5). The mass swap was removed: `TownRealm._replace_bee_cottage()` now swaps only `BeeCottage`, while all other houses, towers and ruins keep their original art. `lore_pass_smoke` now expects exactly two GLB houses (Rowan's and Bee Cottage). All 37 suites pass. The user then clarified the real goal: find **all** houses with the antler/dark-roof art, the beekeeper included, and switch only those to the GLB. `TownRealm._replace_antler_cottages()` now swaps every COTTAGE/LONGHOUSE whose seeded cut is 1 plus `BeeCottage`, keeping all other art and all landmarks; village houses follow the same rule. `lore_pass_smoke` expects at least five GLB houses, no remaining antler facade on a cottage, and untouched other cottages. All 37 suites pass; headless complexity is 6,970 nodes / 3,524 meshes. The user then asked specifically for the Beekeeper's house PNG to become the GLB, so `_is_antler_cottage()` also accepts the node name `BeekeeperCottage` at (49.5, -41.5), which had its own painted cut. `lore_pass_smoke` checks it now has a Model; all 37 suites pass. The user then pointed at the PNG house near (63.6, -36.7), which is actually `HiveTower` at (61, -38), not the previously swapped `BeekeeperCottage`; they wanted that GLB too with its door gate preserved. `_is_antler_cottage()` now also accepts `HiveTower` by name before the style filter. `lore_pass_smoke` checks its Model and that `Gates/HiveTowerDoor` still exists. All 37 suites pass. The user then clarified that the correct model is a different Blender export, `Dark_Stone_Cottage_02.blend` → `dark_stone_cottage_02.glb`, already exported in the OneDrive project. Both files were copied into the canonical project; the scene needed `parent="."` and is scaled to 80%. `TownRealm.COTTAGE_SCENE` and `town.tscn`'s `RowansHouse` instance now point at `dark_stone_cottage_02.tscn`, so **all** antler/dark-roof copies use the correct GLB and no other houses change. The structures README records the new asset; `lore_pass_smoke` checks both new resources. All 37 suites pass. The user then asked for nine Blender GLBs placed where their 2D sprites are: ghost spider, thatch, Auntie Bell (mapped to `blind_seamstress.glb`), Little Eli, his rabbit, flowers, woven basket, herb bundles and a glass jar (`potion.glb`), explicitly excluding the Spider Mother boss. Nine GLBs were copied from the OneDrive project into `assets/models/characters|props/`. Instead of editing dozens of scene files, the existing `npc.gd`, `world_pickup.gd`, `town_prop.gd`, `stuffed_rabbit.gd`, `teeth_basket.gd` and `ghost_spider.tscn` now instantiate the GLB at the same node and hide the old 2D art; scripts, schedules, save IDs and collisions are untouched. A name-keyed map covers every placement (town, bakery, beekeeper cottage, garden cottage, even the runtime evening Eli). New `tests/three_d_assets_smoke.tscn/.gd` has 31 checks; all 38 suites pass. Headless complexity rose to 11,118 nodes / 7,566 meshes, so FPS must be checked in play. A playtest showed the imports rendered as blank white shapes: the GLBs had only flat base colours and no textures. New `features/world/glb_art.gd` attaches the matching original 2D sprite as an alpha-cut albedo texture to every mesh of a GLB instance; it is called from NPCs, pickups, flower props, the rabbit, the basket and the ghost spider scene. `three_d_assets_smoke` now checks painted materials too (33 checks); all 38 suites pass. A playtest then showed the projected sprite art wrapping around the meshes like paper, which is not how an NPC should look. Blender 5.3 was used to rebuild five character GLBs and two prop GLBs with **front-projected UVs** and the original sprite as an opaque albedo texture (`*_art.glb` files), so the painted art lands correctly on a real 3D figure. `npc.gd`, `ghost_spider.tscn`, `stuffed_rabbit.gd`, `world_pickup.gd`, `town_prop.gd` and `teeth_basket.gd` now point at those textured models; `glb_art.gd` skips meshes that already carry an albedo texture. The herb/flask GLBs keep clean base colours because their art is SVG-only. The smoke suite is at 47 checks; all 38 suites pass. The user then identified the green-thatch PNG (`cottage_a_cut.png`, cut 0) as house 1 and asked for its GLB in place of those PNG copies only, with a few extra houses for village variety and no changes to house 2. `Hollow_Woodland_Cottage_01_final.blend` uses procedural materials only, so its shaders were baked to 16 image textures in Blender 5.3 and exported as `house1_thatch_cottage.glb`. `TownRealm._replace_house1_pngs()` swaps only COTTAGE/LONGHOUSE buildings with cut 0, and `_add_house1_extras()` places four copies near the outlying village greens. `lore_pass_smoke` checks the new GLB, no remaining cut-0 PNG cottages, four extra houses and untouched other art; `gathering_smoke` accepts the GLB Threadkeeper's House with its door plate. All 37 suites pass. |
| 2026-12-07 | **Questline expansion infrastructure + Weight of a Tooth.** `QuestNpc` accepts additive `extra_quests` on an existing villager without replacing its current quest; `QuestlineExpansion` is a static helper, not an autoload or second quest manager. Registered `quest.weight_of_a_tooth` for Corin Vale. Recovered physical `ToothPickup` teeth are recorded independently of `StatsComponent` Anchor charges, including when no Anchor slot is free; `TrackingTrail`, `SpellCaster`, `WorldState`, `QuestLog`, `Ledger`, inventory, `Progression`, `DiscoveryLog`, and `SaveManager` remain the existing systems. Weight's four checks are recovered tooth + `tracking.carried_load` + `weight_of_a_tooth.anchor_cast` + `weight_of_a_tooth.ledger_noticed`. Anchor remains one tooth + 10 memory for 60 s; no cost, duration, recipe, art, NPC, item, renderer, physics, project setting, input, collision, generated `.godot`, or `.import` change. `SpellCaster` records Anchor use and a leaked-Recall Ledger consequence; completion can relieve 5 imbalance, matching a shipped Corin reward amount. No canonical reward source or tooth-specific creature-tracking source was found; no invented rewards/content. No other supplied questlines are added without verified canonical scene/enemy/item/reward support. New `tests/questline_expansion_smoke.tscn/.gd`; `magic`, `gathering`, `phase3`, `web_below`, `boss_quests`, `reactive_town`, `lore_database`, `world_state`, `story_opening`, `area_gate`, and focused suites verified at change time. No push before user verification. |

| 2026-12-08 | **Canonical final choice + complete release credits.** Added `scenes/final_ending.tscn` + `features/ui/final_ending.gd`, reached from `FinalEndingGate` in `spider_lair.tscn`. It reuses **The Final Choice** from `lore/characters.txt`, existing `SpiderMotherBoss`, `CaveHunt`, `BossRewards`, `QuestLog`, `WorldState`, `DiscoveryLog`, `Progression`, `Dialogue`, `SceneRouter`, `Game`, `UiPause`, `LocaleText`, `UiStyle`, `CreditsScreen`. It displays canonical **Eat them all / Refuse forever / Release them (forbidden)** + actual shipped **slain/spared/released** + verified rewards; no new ending, choice, NPC, artifact, reward, recipient, item, lore, save block, autoload, input, scene trigger other than reaching the existing choice, renderer, physics, generated `.godot`, `.import`, or `.export`. `CREDITS.md` created with verified original + generated + companion + Poly Haven CC0 + Fantasy Ruins Ron Kapaun/3TD CC0 + Kenney CC0 + Town RPG Luis Zuno CC0 + Godot MIT + shipped addon licenses + Blender + source-only/unverified + no-secrets status. `CreditsScreen` now reads `res://CREDITS.md`, preserves fallback, corrected incomplete `ASSET_CREDITS`, includes `CREDITS.md` in Web export `include_filter`. `README.md` first line links `https://erilia425.github.io/my-3d-rpg-game-in-godot/`; `Credits` second line links `CREDITS.md`. `tests/final_ending_smoke.tscn/.gd` 44 checks. Full source packaging still blocked by verified `Ziva` proprietary inclusion + `modular_terrain_collections` no-license + other unverified provenance; no deletion. Deployment not yet verified on `main`. |

| 2026-12-08 | **All supplied questlines + NobleRule clarification.** Added source-faithful, original, minimal `QuestlineAdventure` scenes + `QuestlineStep`, `QuestlineChoice`, `QuestlineDeathRelay`, `QuestlineHub`, reusing `QuestNpc`, `QuestLog`, `QuestlineExpansion`, `WorldState`, `DialogueWindow`, `AreaGate`, `Game`, `SceneRouter`, `Inventory`, `Progression`, `Ledger`, `DiscoveryLog`, `SpokenWords`, `CharacterKnowledge`, `UiPause`, `LocaleText`, shipped `GhostSpider`, `MarrowHound`, `Guest`, `Memory`, `Silk`, `Anchor`, `Recall`, `Memory-Honey`, `Crafting`, HUD, `SaveManager`, `Cave`, `Interior`, `Final`. Registered + wired `quest.trouble_at_old_mill`, `quest.hunters_last_trail`, `quest.forgotten_fort`, `quest.shadows_on_main_street`, `quest.lost_spellbook`, `quest.debt_collector`, `quest.echoes_of_battlefield`, `quest.devils_mine`, `quest.noble_favor`, `quest.traveler_in_black`; ordered source-supplied objectives; shipped-choice `DialogueWindow` for `choose_fort_outcome`, `choose_side`, `decide_return_item`, `choose_recipient`; verified `progression` rewards + no-double-pay + save/load; `NOBLE_RULE` project-local resolution answered: noble may request aid but cannot unilaterally claim stolen heirloom; recovered property can be returned or kept; consequences recorded; no noble status/currency/reveal/artifact identity/unrelated `NobleRule` canon invented; canonical lore conflict reported. Preserved shipped `quest.honeyed_threat` mapping to `quest.thatch_bees`, `quest.thatch_hive`, `recipe.memory_honey`, `WaxenMatriarch`, `ThornStinger`, `FlyingBeeBoss`; `quest.trouble_beneath_the_webs` mapping to `quest.seamstress_spiders`, `quest.seamstress_thread`, `SpiderMother`, `SpiderMotherBoss`, `SpiderLair`, `WebBelow`, `Threadstalker`, `item.spider_silk_bundle`, `item.hearth_silk`, `item.hearth_silk_thread`, `item.marrow_silk`; **Three Foundations** `Honey/Silk/Teeth` + `Memory/Silk/Anchor` + `Memory-Honey` + `Ledger`, no silent merge; `quest.sporebread`, `Fern`, `Story`, `Pie`, `Music`, `HomeMusic`, `MusicPlayer`, `hollow_theme`, `Cave`, `Interior`, `AreaGate`, `Scene`, `Save`, `Final`, `Tooth`, `Weight`, `Honey`, `Silk`, `Teeth`, `Memory`, `Anchor`, `Recall`, `Discovery`, `Spoken`, `Dialogue`, `Ui`, `Locale`, `Noble`, `Guest`, `Spider`, `Bee`, `Myceliad`, `Mary`, `Fern`, `Lirael`, `Root`, `Crown`, `Hollowglass`, `Odd`, `Spindle`, `Project`, `Common`, `Noble` preserved. **Release clarification:** user says assets are intended to be free public-domain only; verified Poly Haven CC0 + Fantasy Ruins CC0 + Kenney CC0 + Town RPG CC0 + Godot MIT + verified addons; contradictions remain for shipped `Ziva` proprietary `LICENSE`, `modular_terrain_collections` no-license, unverified provenance, embedded `3TD` PDF reading, Godot components, Blender components, `Orca`, `MCP`, original `Guest` / `Hollow2D`, generated + test + source + source-pack material. CREDITS clarification added. No deletion. |

| 2026-12-08 | **Remaining verified-additive scope.** Corrected Echoes of the Battlefield from an unverified independence war to verified **World War II**. Added reversible `Npc.kill()` / `revive()`, scheduled-placement matching, persisted `npc.<name>.killed`, debug `kill_npcs` / `revive_npcs`; click-to-recapture without consuming another verb; testing-house `FireplaceFlame`, `FireplaceLogsLow` / `FireplaceLogsHigh`, adjustable `flame_height`; half-density generated flower scatter on `_flower_rng` with non-flower art unchanged; original no-ammo `item.gun` + testing-room `GunPickup`; Fishing cast-target centring, full-bag atomicity, message preservation; verified Beekeeper + Auntie Bell art, calendar + festivals, buckets, Old Loom Tower, houses/rooms, Fishing + rendered output, Mouse follow, mouse capture, scene resources, kill + capture. Added independent `QuestlineCaptureRelay`, `MarrowHound.capture`, `capture_completed`, `MarrowHound` scene, Hunter kill-or-capture, `DialogueWindow.class_name`, `QuestlineAdventure` script exit replacement. Added original `Outhouse` + Farm reachability. Added original `quest.farm_main`. Added `Noble` second route + `SpiderLair` shared `quest.seamstress_spiders`, checking `BossQuests.is_defeated`, no double pay. No canonical unsupported lore, rewards, art, consequences, generated `.godot`, `.import`, saves, deletions, renderer, physics, input, collision, autoload, project-setting, secret, or unrelated changes. |
| 2026-12-09 | **Authorized licensing cleanup.** The user explicitly authorized removing the two items that contradicted "all assets are public domain": the proprietary `addons/ziva_agent` addon (18 tracked files, native binaries) and the unlicensed `assets/source_packs/3d/modular_terrain_collections.zip`. Verified beforehand that neither is loaded by any scene, script, resource, autoload, export filter or test, that `project.godot` has no `[editor_plugins]` entry for Ziva, and that no save-format change is needed. `CREDITS.md` records the removal, keeps the verified CC0/MIT credits, and no longer claims the proprietary notice is shipped; `assets/source_packs/README.md` drops the row for the removed zip. `tests/final_ending_smoke.gd` now asserts the proprietary notice is absent instead of present. Other flagged provenance in `CREDITS.md` remains unverified and was not touched. No gameplay, input, collision, renderer, physics or project-setting change. |

| 2026-12-09 | **Graveyard: a lore creature, a hiding cabinet and dread ground.** The user asked for a hiding cabinet by a spooky place, a *new* graveyard enemy with its own art, and fog surges that get worse there. The creature is canon rather than invented: the Wolding page in the Keeper's Office already says a Wolding's shadow may stay behind ("Some appear with no body at all; villagers call those Unbodied Woldings") and that a shadow may point at "a buried thing". `features/world/graveyard/loose_shadow.gd` + `.tscn` is **Loose Shadow**, a new `CharacterBody3D` enemy with a code-built hooded silhouette (no sprite, no reused spider/hound art), 30 health, a cold touch that takes health *and* memory, a saveable `{"dead"}` state and its own save ids (`enemy.town.cemetery.shadow_a/b`). `features/hiding/hiding_spot.gd` is a cabinet the player can enter: `PlayerController.enter_hiding()/leave_hiding()` own the transient pose (like sitting), `HidingState` is a static read flag, and every detecting creature plus the fog was taught to respect it. `features/world/graveyard/cemetery_dread.gd` is an `Area3D` over the graves that calls `FogSurge.set_local_danger(true)`; `FogSurge` gained local multiplier exports, `get_effective_summon_interval()`, and a `local_summon_scene` so the graveyard summons Loose Shadows faster and harder than the rest of the town. No autoload, no new input action, no save-version change: hiding is transient, the discovery is a `QuestLog` flag, and the enemy uses the existing `saveable` contract. `tests/graveyard_smoke.tscn/.gd` covers the cabinet, both shadows, the save round trip, the dread toggle and the hidden noise/scent. |

| 2026-12-09 | **The apiary shows a real pollen cycle.** The user wanted visible bees moving between flowers and the apiary so the yard reads as alive. `features/world/town/bee_cycle.gd` (`class_name BeeCycle`) is a plain `Node3D` that holds `bee_count` (8) tiny code-built bees and drives four states — outbound, foraging, inbound, depositing — on a 0.1 s tick, never per frame. `TownRealm` records every flower centre in `_flower_points` (one additive line in `_flower_billboard()`, drawing no randomness so the shared flower RNG stream cannot move a tree) and exposes `get_flower_points()`; `_apiary()` filters those within 12 m, passes the four hive entrances and two skep entrances, and adds the cycle **after** `TownParts.merge_children(yard)` so the animated meshes are never baked away. It joins no group, has no collision and saves nothing; the existing `ApiaryBees` particle cloud stays as the background haze. Arrival is measured horizontally, because a bee holds its hover height above the hive mouth. `tests/bee_cycle_smoke.tscn/.gd` drives 20 s of the cycle and proves a full hive → flower → hive round trip. |

| 2026-12-09 | **The revolver work is documented.** The 2026-12-08 revolver, its five market-square upgrades, its world ammo pickups and the Webley reference were already shipped but absent from `README.md`. The README now describes the gun, the upgrade station (Scope, Crosshair, Range, Stabilization, Ammo Spaces), the world ammo, the hiding cabinets, the Loose Shadow, the graveyard dread and the pollen cycle, and lists `guns_smoke`, `gun_upgrades_smoke`, `bee_cycle_smoke`, `graveyard_smoke` and `final_ending_smoke` in both the README and the verification commands. No gameplay change. |

| 2026-12-09 | **Playtest fix pass from the user's report.** (1) **Unequip works**: `EquipmentComponent.find_slot()`, `PlayerController.try_unequip()/is_equipped()`, and the HUD's action button now reads **Unequip** for a worn item and puts it back in the bag. (2) **The revolver is a main-hand weapon**: `data/items/gun.tres` uses `EquipSlot.MAIN_HAND`, and `EquipmentComponent.get_active_ranged()` lets a ranged weapon in the main hand fire, so the gun is no longer dead weight when held. `PlayerRanged` reads that getter. (3) **Revolver and ammo art on the ground**: `WorldPickup` falls back to the item's own icon when no `sprite_texture` is authored, and `assets/icons/items/gun_ammo.svg` was added so ammunition is not a grey sphere. (4) **Threadlings are hittable**: their capsule grew from 0.3 × 0.8 m to 0.45 × 1.4 m and the art from 0.9 m to 1.3 m, because the old body sat under the melee sphere. (5) **Web Below has walls**: `_wall_piece()` now adds a collision shape per wall (one static body per room); the blockout previously had floors but barriers were mesh-only, so the key doors could be walked around. (6) **The farmhouse door is a brown plank door** with frame, plank lines and a handle instead of a black slab. (7) **Testing-room mushrooms removed** (`Dressing/Mushrooms`). (8) **Return to menu hardened**: `Game.quit_to_menu()` clears pause, shows the mouse and resets `UiPause` before the scene change. `guns_smoke` updated for the main-hand gun and now covers unequip/re-equip. Verified: `guns_smoke` (26), `gun_upgrades_smoke` (46), `phase2_smoke`, `phase3_smoke`, `gathering_smoke` (474), `web_below_smoke`, `lore_pass_smoke`, `final_ending_smoke` (44), `bee_cycle_smoke` (13), `graveyard_smoke` (26). |

| 2026-12-09 | **Second playtest fix pass.** (1) **The revolver and ammunition are in the starting room**: new-build games start in Rowan's house, so `HomeRevolver` and `HomeRevolverAmmo` (6 rounds) now sit beside the front door with their own save ids; the old test-room pickups remain for that room. (2) **Left-click fires the gun**: `PlayerCombat` hands the attack press to `PlayerRanged.try_fire()` whenever the active ranged weapon is the revolver, so the main-hand gun shoots without aiming first (right-click still aims). (3) **Rowan's house has music**: a `HomeMusic` node plays `hollow_theme.wav` at −22 dB. (4) **Continue can no longer reopen the ending**: `FinalEndingGate` leaves `PLAYING` before the scene change (the scene-change autosave was recording the read-only ending as a place), and `Game.load_game()` self-heals an existing ending save by loading Rowan's house instead. (5) **Pause menu no longer clips**: reduced panel margins, separation and button heights so the whole list fits a short window. `guns_smoke` grew to 29 checks (house revolver, ammo, home music). Verified `guns_smoke`, `phase1_smoke`, `phase2_smoke`. |

| 2026-12-09 | **Questline adventures are real mini-dungeons; three traders added; house music louder.** (1) `QuestlineAdventure` no longer builds one flat 24 × 24 m room. It builds a **six-chamber hall** with side walls, cross walls and doorways (all with collision), one lamp per chamber, crates and barrels, a readable quest board at the entrance, an exit inside the first chamber, and a saveable reward chest in the last chamber. Objective points and enemies are distributed through the chambers by `_place()` instead of piling into one spot; each quest gets its own floor/wall palette and reward item from `QUEST_PALETTES`/`REWARD_ITEMS`. The ten quests keep their existing objective ids, choices, relay enemies, rewards and tests. (2) Three market traders now exist as `VendorCounter` tables plus a villager behind each: **Ivenna Quartz** (lapidary: amethyst, emerald, ruby, sapphire, heartstone), **Rook Venn** (hunter: hunting bow, arrows, bone daggers, bone shards) and **Mara Pike** (river fisher: riverfish, bellfish, threadfin). `TownRealm._new_vendors()` places them in the market with keep-clear circles, so no authored stall moved. (3) Rowan's house music is at −14 dB (from −22) and the old test room now has its own `TestRoomMusic` bed, so both possible starting rooms are not silent. `tests/new_content_smoke.tscn/.gd` (21 checks) covers the three counters, their stock, their keepers, and the dungeon shell. Verified: `new_content_smoke`, `questlines_smoke` (259), `phase3_smoke`. |

| 2026-12-09 | **Third playtest fix pass.** (1) **Duplicate revolver removed**: the house copies beside the workshop door are gone; the test-room `GunPickup` is the only one, and `guns_smoke` asserts the house has none. (2) **NPCs can be killed**: `AttackComponent` now queries the NPC bit as well as the enemy bit (`collision_mask = 12`) and, on a villager, calls the shipped `Npc.kill()` (which persists `npc.<name>.killed`) instead of looking for a `HealthComponent`. (3) **Third person shows a real 3D body**: `apply_character_profile()` and `_set_camera_mode()` now reveal `Visual/Model` (the articulated humanoid) and hide the flat `Visual/Portrait` billboard, including the debug `FacingMarker`. (4) **Held-item view matches the hand**: a gun had been falling through to the sword branch, so holding the revolver drew a blade; `HeldItemView` gained `_build_gun()` (frame, cylinder, barrel, wooden grip). (5) **Visible doors**: the workshop gate in Rowan's house now has a door panel, posts, lintel and handle on the back wall; Web Below's invisible `ExitDoor` gained a panel and posts; every questline exit gained a framed door and a "Way out" label. (6) **Map no longer covers the inventory**: `MapScreen` is instanced before `InventoryPanel` in the HUD, so the inventory draws above it. Verified: `guns_smoke` (28), `new_content_smoke` (21), `phase2_smoke`, `phase7_activities_smoke` (78, including the full fishing suite), `fishing_cast_zone_smoke`. |

| 2026-12-09 | **Death screen and three bespoke quest layouts.** (1) **Death is a real stop.** `PlayerCombat._on_died()` no longer teleports and revives the player; it freezes the body. The HUD owns a `DeathScreen` (`features/ui/death_screen.gd`, instanced in `hud.tscn`) that pauses through `UiPause`, releases the mouse and offers **Load last save** (`Game.quick_load()`; disabled and renamed when no save exists) or **Return to main menu** (`Game.quit_to_menu()`); Esc chooses the menu so it cannot soft-lock. No new autoload or input action. (2) **Three quests no longer use the shared hall**: `quest.trouble_at_old_mill` is an L-shaped entry → milling floor → west shrine cellar; `quest.forgotten_fort` is a wide courtyard with a barracks wing east and command room west; `quest.devils_mine` is a narrow timbered shaft with a seam chamber and a deep ore room. `_chamber()`/`_corridor()` build floors, door-gapped walls and collision; `_spots` drives objective placement, the reward chest and the exit, so all existing objective ids and rewards still work. The other seven keep the six-chamber hall. `tests/death_screen_smoke.tscn/.gd` (7 checks) and `new_content_smoke` (now 23 checks) cover both. |

| 2026-12-09 | **CI smoke tests and a Windows release pipeline.** Added `.github/workflows/smoke-tests.yml`: on every push/PR to `main` (and manually) it downloads Godot 4.7.2, imports the project once, then runs the smoke scenes in four parallel groups (`core`, `combat-content`, `world`, `content`) and fails unless each scene prints an `_OK` marker. Added `.github/workflows/release-windows.yml`: on a `v*` tag or manual dispatch it installs the export templates, imports, exports the new **Windows Desktop** preset (`export_presets.cfg` preset.1, x86_64, embedded PCK, `CREDITS.md` included) to `.export/windows/RPGGame.exe`, uploads it as an artifact and publishes it as the release asset. `.export/` stays ignored. No gameplay, input, collision, renderer or project-setting change. |

| 2026-12-09 | **Scope decisions and the first seasonal slice.** The user answered four open questions: **four regular seasons**, **billboards to be replaced by models while keeping the source art**, **world scale limited only by what fits safely**, and **crime, factions, horses, property and marriage all in scope** (their lore is now listed under open questions). Seasons are implemented as a derived service, not saved state: `features/world/seasons.gd` (`class_name Seasons`) maps `WorldClock.day` to Spring/Summer/Autumn/Winter with a 7-day season and 28-day year, and `features/world/season_dressing.gd` adds one player-following particle emitter (pollen, none, leaves, snow) placed by `TownRealm` after the static merge. The HUD gained a code-built `SeasonLabel` under the clock without changing `TimeLabel` itself, so the Phase 3 clock assertion still holds. `Weather.kind_for_day()` is untouched, so the existing weather calendar and its checks are unchanged. `tests/seasons_smoke.tscn/.gd` covers the mapping, the wrap, the weather guard, the town dressing and the HUD line. No autoload, input action, collision, renderer or save-version change. |

| 2026-12-09 | **Sandbox slice 1: crime and the Keepers' fine.** The user put crime in scope and said "do it". Project-local rule (not new canon): harming a villager is a crime, the price is paid in coins to the Keepers, and paying clears it; no jail map, guard patrol or exile is added yet. `CrimeLog` (static service, no autoload) stores the bounty as a `WorldState` counter and `crime.wanted` as a fact, so it persists through the existing `world.state` save with no version bump. `AttackComponent` records the killing through the victim's `get_person_id()` before `Npc.kill()`. `KeeperFineBox` is a code-built station placed in the market by `TownRealm._keeper_fine_box()`, paying with `Progression` coins and refusing without them. The HUD gained a code-built `BountyLabel` that appears only while wanted. `tests/crime_smoke.tscn/.gd` (19 checks) covers the record, mood/trust, refusal, payment, save round trip, the station and the HUD line. Remaining sandbox queue: property, horse, factions, marriage. |

| 2026-12-09 | **Savable-save protection, bounty work-off, winter snow, HUD audit, and sandbox slice 2 (property).** (1) **Essential NPCs:** `Npc` gained an `essential` flag (quest givers set it in `QuestNpc._ready`), `kill()` refuses them, and `AttackComponent` answers a blow with a Keepers line instead of recording a crime, so a quest giver can never be removed from a save. (2) **Bounty work-off:** `CrimeLog.work_off()` clears 10 coins of bounty per two in-game hours; `KeeperFineBox` exposes it as the second verb, so being broke is not a dead end. (3) **Winter precipitation:** `Weather` suppresses the rain emitter in winter and exposes `is_snowing()`/`is_precipitating()`; the season's own snow is the only precipitation then. (4) **HUD layer audit:** `tests/ui_layers_smoke` proves the map draws under inventory, journal and Field Notes and that clock/season/bounty lines do not overlap. (5) **Property:** `PropertyLog` sells the old storehouse for 120 coins as a `WorldState` fact; `ForSaleSign` buys it and `OwnedStorehouse` (extends the shipped cart storage) only offers its shelves once owned. `TownRealm._old_storehouse()` builds the shed, sign and shelves. `tests/crime_smoke` (25), `property_smoke` (13), `ui_layers_smoke` (11) and `seasons_smoke` (28, now including winter snow) pass; `phase3` and `gathering` (474) still pass. Remaining sandbox queue: horse, factions, marriage. |

| 2026-12-09 | **Sandbox slices 3–5: horse, factions, marriage.** (1) **Horse:** `RideableHorse` stands at the market edge; E mounts, E or Jump dismounts. `PlayerController.set_mounted()` hides the walking body and applies `MOUNT_SPEED_MULTIPLIER` (1.7); riding is transient and never saved. (2) **Factions:** `FactionLog` derives **Keepers** standing (chapel bell + crypt, minus bounties) and **Hive** standing (bee errands + apiary harvests) from existing state. A `FactionBoard` in the market prints both. Keepers at 3+ cut a fine by 20% (`CrimeLog.pay_fine`), and Hive at 3+ adds a second jar to `ApiaryHarvest`. (3) **Marriage:** `MarriageLog` allows proposing to one of six existing named villagers at the `MarriageAltar` (E marries the shown name, right-click cycles), gated by trust 3, no bounty and a 50-coin gift. The vows are a `QuestLog` flag, the spouse name survives saves, `SpouseHome` places the spouse in Rowan's house, and `PlayerController.apply_progression()` adds +10 max stamina while married. Tests: `horse_smoke` (11), `factions_smoke` (16), `marriage_smoke` (19); `crime_smoke` (25), `phase2`, `phase3` and `gathering` (474) still pass. All five sandbox systems now have a first playable slice. |

| 2026-12-10 | **Atlas sheet decals removed from the ground.** The user reported tileset atlas pages lying flat on the grass. `TownRealm` had been scattering alpha-keyed crops of `Fantasy Village Path Tileset Atlas.png` as `GroundPatches*` MultiMesh decals along the lanes; the keyed plate never fully disappeared at world scale, so the crops read as sheet fragments on the floor. The `_ground_patches()` call, the function, `_patch_spot()`, `_keyed_patch()`, `PATCH_REGIONS`, `PATCH_COUNT` and `_patch_textures` were all removed. Plain-colour `MeadowPatches` tone washes (no texture) and the textured dirt/cobble **lanes** are unchanged because they are actual ground materials, not sheet decals. `gathering_smoke` gained a check that no `GroundPatches*` node exists (482 checks pass); `phase3` and the performance baseline still pass, and the town lost three MultiMesh batches. |

| 2026-12-10 | **Encoding repair, readable signs, lit Impossible Entry, mouse sensitivity.** (1) A PowerShell edit of `town_realm.gd` re-encoded UTF-8 as ANSI and turned `Δ`/em dashes into mojibake, which failed CI's lore check. The file was restored from `72738fb` and the ground-patch removal re-applied with a UTF-8 Python script; a source scan confirms no mojibake and the slip again reads `LTR-HOL-Δ`. (2) Code-built sign labels (faction board, for-sale sign, fine box, altar, questline exit) now use `BILLBOARD_ENABLED`, so they no longer show mirrored text from the back. The investigation board's corrupted evidence ticks were replaced with ASCII `[x]`/`[ ]`. (3) The Ledger's Impossible Entry board gained two posts, a roof and a warm lamp, open on the square side, so it is lit and the way in/out is visible at night. (4) A **Mouse sensitivity** slider joined the pause menu's Controller rows, backed by `input/mouse_sensitivity` (0.2–3.0×) and `PlayerController.apply_mouse_sensitivity()`. `lore_pass`, `gathering` (482), `phase3`, `phase1`, `new_content` and `ui_layers` pass. Note: the live PCK was checked and contains no `GroundPatches`/`PATCH_REGIONS`; atlas squares seen after the deploy are a cached old build and need a hard refresh (Ctrl+F5). |

| 2026-12-11 | **Optional GLB library, Gothic rooms, secrets and fuller reusable character creation; original NPC art restored.** `Npc` no longer calls `_apply_glb_art`, so existing original 2D `Sprite3D` / `AnimatedSprite3D` villagers are shown; optional GLBs are retained but not substituted. `GhostSpider` keeps its original sprite visible and hides its optional GLB; `MisterRabbit` has no injected `GlbArt`; the pure `GlbGhostSpider` scenery placement was replaced by `OriginalGhostSpider2D`. Verified/additive `GlbCart` (`CartStorage` + `MerchantCart`; actual `MovingMerchantCart`, plus `CartStorage` consumers), `GlbDoor`, `GlbDesk`, existing `KitchenPie`, original `LedgerBook`, `GlbWell*`, `GlbNature`, every shipped `village` house/building/tree, and supplied furniture; shared `GlbFit`; `GlbVillageExtras`; `OriginalGhostSpider2D`; two `GothicInteriorRoom` scenes (`gothic_enchanted`, `gothic_medieval`); two hidden `AreaGate`s; main-path secret clue. No matching separate pie or ledger GLB was found in the supplied folders, so existing pie/ledger art was not replaced. Missing user-supplied GLBs are copied (never overwritten) into `assets/models/{furniture,mycelgrove,nature,props,village}`; original 2D art is retained; third-party provenance is not newly claimed. `CharacterProfile` keeps name / original look / original build and adds saved hair style + hair color + eye color; 12 hair styles; procedural `CustomHair` / `CustomFace`; clamped color persistence in existing `world.character`; no save-version bump; old saves use defaults. `CharacterCreation` serves New Story and reusable **Character Creation** from Pause; `_edit_only` saves current profile to autosave only, applies immediately and never starts a new game or overwrites manual saves. No autoload, input action, collision-layer, renderer, physics, project-setting or generated-file change. Verified `glb_dressing`, `glb_extras`, `three_d_assets`, `beekeeper_auntie_art`, `character_creation`, `character_creation_extended`, `gathering`, `bee_kinds`, `whisperwings`, `bee_cycle`. Lore check: canonical **Echobees (Attic Bees)** + ordinary Hollow honey + **Cosmic Bee** = three rendered kinds; four named honeys (Mourning Gold / Lanternshine / Deadflower Honey / Queen's Milk); hive three-tone night singing; shipped **Waxen Matriarch** / **Thorn-Stinger** separate; shipped **WaxenMatriarch** scene + **ThornStinger** scene; seven Whisperwings (Amberglint, Moonveil, Violetthread, Silverwhisper, Honeytrace, Shadowthread, Glimmerpin); 1–2 primary per child, sometimes full family. |

| 2026-12-11 | **Playtest fixes: Gothic rooms, pause overlay, enemy persistence, wells, docs and CI.** (1) Added `Player`, `HUD` and `PauseMenu` to both `GothicInteriorRoom` scenes, so the hidden gates no longer load an unplayable room. (2) `CharacterCreation` now hides when the game leaves `PAUSED`. (3) `BoneCreature` and `Underrooter` join the `saveable` group and hide their model on death and on a dead reload; `load_data()` restores both state and appearance. (4) `LoreWell` adds the scene's collision cylinder when created from code, so the four supplied-art wells are readable. (5) The secret clue now says southwest; the gallery houses/buildings get inset box collision; the Gothic clearing is registered before `_forest()`. (6) The main-menu version line, README status and this table now describe the current build. (7) The Smoke Tests workflow discovers every `tests/*_smoke.tscn` automatically, guarded by an 80-scene minimum. Added `gothic_interiors_smoke`, `pause_character_smoke`, `bone_creature_persistence_smoke` and `glb_wells_smoke`; `glb_dressing_smoke` now checks the wells, gallery collision and clue. No new autoload, input action, collision-layer meaning or save-version change. |

| 2026-12-11 | **Lore festival days, a true door-to-square path network, individual path tiles, and the overlapping supplied well.** (1) `LoreFestivals` is a static service for **Teeth Day** (winter day 7, Hollow Oak), **Hive Humming** (spring day 1, apiary) and **Looming Night** (autumn day 1, old loom tower). `LoreFestivalSite` builds a small code prop and interaction at each place; participation checks the day, spends a tooth / honey+silk / silk thread, pays one sporebread / memory honey / silk candle, and records one `festival.<id>.<day>` flag. The festival board and Almanac list the calendar. (2) `TownRealm._house_spurs()` gives every non-ruined town building a door spur to its nearest lane, and `_safe_path_point()` moves any lane point that falls inside a footprint to that building's front doorstep, so lanes no longer run through house centres. A `PathMarketRing` joins the lanes in the square. (3) Paths use the individual `path_dirt.png` (68 px) and `path_cobble.png` (80 px) tiles with a smaller triplanar scale; the full atlas sheet is never a texture. (4) The four supplied-art wells moved to a clear row south of the gallery; `GlbWell0` no longer overlaps `GoneRuin`. (5) The first-person blade viewmodel is pulled down/out and scaled to 0.5 so it no longer fills the screen. Added `lore_festivals_smoke` and `path_network_smoke`; `gathering`, `phase3` and `calendar_festival` still pass. No autoload, input action, collision-layer meaning or save-version change. |

| 2026-12-11 | **Mouse capture returns to the crosshair.** The cursor was being released by full-screen panels and the Web build’s pointer-lock request, and several close paths left it free to drift off the window. `PlayerController.set_ui_blocked(false)` now restores `MOUSE_MODE_CAPTURED` when gameplay owns input and no soft-pause panel remains; `UiPause._apply()` captures when the last panel closes; `_unhandled_input()` re-captures on the next mouse button, key or touch press; the HUD shows a small “Click to capture the mouse” hint only while the OS cursor is still free (needed for the browser’s user-gesture requirement). `mouse_capture_smoke` checks the pure rule headlessly and the capture behaviour in a windowed run. No new input action, collision layer, autoload or save change. |

## 16. Open questions

These are undecided. Do not silently choose an answer.

- Minimum target hardware and whether Steam Deck support matters.
- Final keybindings and controller support priority.
- Dialogue presentation: text-only, voice-over, or hybrid.
- Localization languages and whether to localize from the start.
- Whether the game uses level scaling or fixed encounters.
- **Crime:** what is illegal (theft, assault, killing NPCs?), who enforces it, and
  whether the consequence is a fine, a bounty, jail, or exile.
- **Factions:** which factions exist, what each wants, and how they relate to the
  Hollow's existing powers (the Keepers, the Ledger, the Seamstress, the Hive).
- **Horses:** are they ordinary animals, owned or stolen, where they are stabled,
  and whether combat from horseback is allowed.
- **Property:** what can be bought, what it costs, what it stores, and whether it
  can be lost or inherited.
- **Marriage:** who can be married, the customs and ceremony, and what changes
  afterward.

Answered on 2026-12-09 (scope decisions):

- **Seasons:** four ordinary seasons (Spring, Summer, Autumn, Winter), seven days
  each, 28-day year. Derived from `WorldClock.day`, never saved.
- **Billboards:** replace flat billboards with real 3D models over time, but the
  source art stays in the project; conversion must not discard the PNGs.
- **World scale:** as many regions and interiors as can be added safely, with the
  node and performance budgets treated as hard limits.
- **Sandbox systems:** crime, factions, horses, property and marriage are all in
  scope. Each needs its own lore answers above before content is built.

Answered on 2026-11-15 and no longer open (recorded in
`Shared_Lore/OPEN_QUESTIONS.md` under Q32):

- **Spoken words:** everyone in the Hollow can say them; what separates people is
  what they can contain and pay for. The voice layer stays optional, with a
  keyboard/controller equivalent for every spoken command and an approved phrase
  list. Which words a person has been *taught to use safely* may still become a
  progression track later.
- **First multi-outcome story:** the **notice board** carries it. Still to design:
  the completion path's unlock (a place and a recipe) and the neglected path's
  ending. Not built yet.
