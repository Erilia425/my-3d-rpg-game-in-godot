[Play the game](https://erilia425.github.io/my-3d-rpg-game-in-godot/)

[Credits](CREDITS.md)

# rpg game

A 3D open-world sandbox adventure RPG built in **Godot 4.7.2**, inspired by the
systems and freedom of *Skyrim*. Single-player only, with first-person and
third-person cameras.

## Current status

**Phase 7 — Scale: activities (in progress)**

Working now:

- Boot screen → main menu → Rowan's house, with a fade between scenes
- **Mycelgrove Hollow**, a storybook village built from the reference map:
  main street, chapel, bell tower, bakery, Rowan's house, the seamstress's yew
  cottage, market, keepers' quarter, beekeeping district and Hive Tower, garden,
  cemetery, ruins, river, bridges, and enterable interiors
- Named villagers with a simple day/night schedule: Auntie Bell works behind the
  bakery counter **08:00–18:00**, while Rowan, the blind seamstress, and Thatch
  are outside their homes and go inside at **18:00–08:00**. Thatch walks between
  the Honeyed Way and the Hive Tower by day. Fern wanders the main street at all
  hours. Talk to them with **E**.
- Early **quests** include Auntie Bell's Hearth-Silk for Sporebread, and
  Rowan's ledger page starting the search for the ledger itself
- Two café **customers** who come and go on their own schedule
- A **continuous world** around the village — no separate overworld scene and no
  gates to other maps
- A full-screen **storybook map** on **M**, with a "You are here" marker in town
  and a card for each outlying village
- A **dialogue window** for villagers with speaker, role, multi-line text,
  **E**/**Space** to advance, and **Esc** to close
- One `CharacterBody3D` player with walk, double-tap run, crouch, hold-to-hop
  jump, gravity, and mouse look
- Idle, walk, run, jump, and sword-swing animations on a placeholder humanoid body
- **V** toggles first and third person without moving the player
- Third-person camera that pulls in near walls instead of clipping
- Crosshair, `[E]` interaction prompt, and item notification toasts
- A door that opens and closes, and chests that hand real loot to the player
- **Inventory** (**I**) with stacking, capacity, equip, and use
- **Equipment**: main-hand weapon and body armor change your damage and armor
- **Stamina** that a swing spends and that regenerates over time
- **Melee combat**: left click swings at an enemy in front of you
- One placeholder enemy that idles, chases, and hits back; armor reduces the hit
- Health and stamina bars plus the equipped-weapon readout on the HUD
- **Save / Load** from the pause menu, and **Continue** on the main menu
- **Autosave** on every finished scene change, into a dedicated slot so it can
  never overwrite a deliberate save
- **F5** quick save and **F9** quick load; Continue loads whichever save
  (manual or autosave) is newest
- A versioned, human-readable JSON save that records the scene, world time,
  player position, health, stamina, inventory, equipment, opened chests, opened
  doors, and defeated enemies
- A **world clock** (day and hour) advanced while playing, shown top-right on
  the HUD
- A **continuous exterior** around the village, built at runtime by `TownRealm`
  as a 520 m half-extent ring of ground, roads, rivers, lakes, and seven biome
  regions:
  - **plains** to the south-west and west, **marsh** to the south
  - **arctic** to the north, **deep forest** to the north-east
  - **desert** to the east, **ocean shelf** to the south-east
- Two outlying villages inside the same continuous world: **Ashfall** in the
  northern bog, and **Thornridge** in the eastern rock hills
  - Ashfall: ash grey and bog mud, standing pools, reeds, dead snags, cold violet
    lanterns, and a flag of falling flakes over a marsh
  - Thornridge: slate and rust, rock outcrops, thorn scrub, standing stones, a dry
    gully with a low stone bridge on the road, and a bridge-and-peaks flag
  - Three enterable interiors in each village (houses, a bothy, a shrine, a forge,
    and an inn), plus two wandering villagers per village
- Soft gradient seams between the seven biome floors, so regions blend instead of
  meeting at a hard line
- A dense forest belt with varied tree kinds (round, pine, fern, dead snag,
  stump, cactus), tinted ground grass with flowers and mushrooms, and reeds along
  the water — batched into multi-meshes so a whole meadow costs one draw call
- **AreaGate** doorway triggers that carry health, inventory, equipment, world
  time, and opened chests/doors across a scene change
- **Multi-room interiors** for Rowan (hall, dining room, bedroom, and a study
  holding the desk and ledger) and Auntie Bell (café floor, bar, lounge, and a
  private room behind the counter)
- A **Guest** enemy that lunges, flashes red when hit, and vanishes in a smoke
  puff on defeat
- A **locked café back room**: Auntie Bell hands over a bakery key when the
  Sporebread quest is finished, and the door remembers being unlocked
- Pause menu with resume, save, load, return to menu, and quit
- Persistent master volume and fullscreen settings
- F3 debug overlay showing FPS, state, camera mode, and position
- Six core Autoload services, input map, named collision layers, audio buses

### The revolver, its upgrades and its ammunition

- **The Webley Mk IV**, an original simplified British World War II service
  revolver (the art is drawn by the project; the only outside reference is a
  public-domain Imperial War Museums photograph recorded in `CREDITS.md`).
- **A gun upgrade station in the market square** sells five permanent upgrades:
  **Scope**, **Crosshair**, **Range**, **Stabilization** and **Ammo Spaces**.
- Upgrades are data, not code: `GunUpgrades` stores them as world flags, so a
  reload cannot buy or lose one twice.
- **Ammunition found in the world** where it makes sense: a cartridge box in the
  testing house, and more in the World War II battlefield and the forgotten
  fort, instead of one infinite pool.
- Firing is the existing ranged-weapon path: hold right-click to aim, release to
  fire, with the revolver's own damage, reach, cooldown and ammo type.

### Hiding, the graveyard and the Loose Shadow

- **Hiding cabinets**: E or right-click a cabinet to step inside. While hidden,
  noise and scent drop to nothing, creatures lose track of Rowan, and the world
  keeps running so you can watch something walk past. E or right-click leaves.
  One stands beside the graves and one in every abandoned house.
- **The Loose Shadow** is a new enemy drawn from the Hollow's own lore: a
  Wolding's shadow left behind after the body is gone ("Some appear with no body
  at all; villagers call those Unbodied Woldings"). It has its own code-built
  silhouette, not reused spider or hound art, and it takes health *and* memory
  when it touches you.
- **The graveyard is dread ground**: while Rowan stands among the stones a fog
  surge summons faster, drains harder, and sends Loose Shadows out of the mist
  instead of distant Tongues.

### The apiary's pollen cycle

- Little bees now fly a **real cycle** at Thatch's apiary: out to a flower,
  forage, back to a hive, deposit, then out to the next flower. They are
  decoration only — no collision, no groups, no save data — and the existing
  particle swarm stays as the background haze.

### Market traders

- **Ivenna Quartz**, lapidary — amethyst, emerald, ruby, sapphire and heartstone.
- **Rook Venn**, hunter — hunting bow, arrows, bone daggers and bone shards.
- **Mara Pike**, river fisher — riverfish, bellfish and the rare threadfin.
- Each has their own counter, fixed stock and favor discount, and stands behind it.

### Questline adventures

- The ten expanded questlines (Old Mill, Hunter's Trail, Forgotten Fort, Shadows
  on Main Street, Lost Spellbook, Debt Collector, Echoes of the Battlefield,
  Devil's Mine, A Noble Favor, Traveler in Black) are **multi-room adventures**
  with walls, doorways, lighting, a readable quest board, enemies placed through
  the rooms, a saveable reward chest and an exit.
- **Old Mill, Forgotten Fort and Devil's Mine have bespoke layouts**: an
  L-shaped mill with a shrine cellar, a wide fort courtyard with two wings, and
  a narrow timbered mine shaft. The other seven share the six-chamber hall.

### Essential people and working off a bounty

- **Quest givers, teachers and keepers cannot be killed.** A blow on an essential
  person is refused with a line from the Keepers, so a save can never lose the
  only person who finishes a quest. Ordinary villagers can still be killed.
- A wanted Rowan can **work off the bounty** at the fine box (right-click): two
  hours of labour clears 10 coins, so being broke is never a dead end.

### Horse

- A **hitching horse** stands at the south edge of the market. E mounts;
  **E or Jump** dismounts. Riding is 1.7× walking speed, hides the walking body,
  and is never saved, so a load always puts Rowan back on foot.

### Factions

- Two existing Hollow powers are read as factions: the **Keepers** (chapel
  deeds, minus any bounty) and the **Hive** (Thatch's bee errands and apiary
  work). A **standing board** in the market shows both.
- A trusted name with the Keepers takes **20% off a fine**; a welcomed name with
  the Hive gets a **second jar** at the daily apiary harvest.

### Marriage

- Propose at the market altar: E marries the name shown, right-click considers
  another. It needs **trust 3**, no active bounty, and a **50-coin gift**.
- The spouse moves into Rowan's house and marriage adds **+10 max stamina**.
  The vows are saved as a quest flag.

### Property

- The **old storehouse** by the market is for sale for 120 coins. Buy it at the
  sign; its shelves then act as personal storage (the shipped cart-storage
  panel). Ownership is saved as a world fact.

### Crime and the Keepers' fine

- Killing a villager is a crime: the Keepers record a **bounty**, the town mood
  falls, that person remembers it, and the HUD shows `Wanted · N coin bounty`.
- Pay it at the **Keeper's fine box** in the market square; paying clears the
  bounty and the wanted flag. A refusal keeps the record. It persists through
  the normal `world.state` save.

### Seasons

- Four seasons — **Spring, Summer, Autumn, Winter** — seven days each in a
  28-day year, derived from the world clock (never saved, so any save is in the
  season that day always had).
- **Spring** drifts pollen, **Autumn** falls leaves, **Winter** snows, and the
  HUD shows the season and day of the season under the clock.

### Death and reload

- Death stops the run and shows a **death screen**: **Load last save** (the
  newest manual or autosave) or **Return to main menu**. Esc also returns to the
  menu. The world is paused and the cursor released while it is open.

Still to come:

- A wider magic tree beyond the current Recall and Anchor spells
- More regions, interiors and quests at the Phase 7 scale
- Optional recorded voice performances (the text and keyboard/controller
  equivalents remain the shipped path)
- Final art replacements for the remaining placeholder models and textures
- A tagged Windows release built by the release workflow

See `ROADMAP.md` for the longer content plan and `RELEASE_CHECKLIST.md` for the
release blockers, including asset provenance.

### Phase 7 activities

The continuous world currently includes activity systems for river fishing,
baking, weaving, beekeeping, tracking, clockwork, music puzzles, gardening, and
the seasonal village festival. The three **lore festival days** are now in the
village calendar: **Teeth Day** (winter, Hollow Oak), **Hive Humming** (spring,
Thatch's apiary), and **Looming Night** (autumn, the old loom tower). Each has
its own station, requirements, reward and one-kept-per-day record; the festival
board and Almanac list the next day. Farm and Cider Mill interiors, the Lavender
Field, its patrols, and the Project Lantern boundary office are also part of
the current exterior-world build. These are at different levels of finish;
check their scripts and scenes before describing an individual activity as
fully polished.

The town lanes are one welded strip per path, not a row of stamped tiles. Every
building gets a short door spur, and a market-square ring ties the lanes
together, so the dirt network runs house-to-house and meets in the square. The
dirt and cobble art are the individual 68 px and 80 px tiles; the full path
atlas sheet is never used as a texture.

### Horror encounters

Existing horror content includes hiding cabinets, the Loose Shadow, graveyard
fog surges, cave creatures, the Spider Mother, and the Myceliad Guardian. The
Pale Watcher discovery now reveals a doorway in the Old Settlement leading to
the new Lantern Hollow blockout. Its Lantern Moth boss detects Rowan when the
flashlight beam is on it, marks a dive landing spot, and exposes its thorax if
the dive misses. `lantern_moth_smoke` covers the Hollow's player/HUD/exit, the
weak point, the single spare ending, the Old Settlement gate and the reward; a
manual playtest is still the right next step for lighting, telegraph and feel.
The cave and moth model remain first-pass blockout art.

Reading **The Margins** at the Old Settlement now reveals roots pushing through
a fourth place at the ruined meeting table. After nightfall, a brief harmless
afterimage may appear nearby once; it waits until Rowan closes the note and is
remembered by the save. Field Notes then records a mismatch in the chair count.
After finding the existing Delay Protocol entry, the Moth Dancer has one new
conversation about the fourth place. The moth remains the existing light-seeking
stalker encounter; the flashlight has no battery meter. A headless probe
verified the growth/echo/Field Notes path; a manual visual/audio pass for the
afterimage and wind is still the next check.

### Art priorities

Many locations already use imported 3D environment art and 2D-derived assets.
The player body and several creatures still use simple or placeholder models.
When choosing the next art pass, prioritize what occupies the most playtime and
screen space: Rowan's third-person model and combat animation first, then the
most frequently seen hostile creatures and major bosses. Keep first-person
visibility, collision, silhouettes, and asset provenance in mind when replacing
models.

## How to run

1. Open `project.godot` in **Godot 4.7.2**.
2. Press **F5** (Run Project).
3. The boot screen routes to the main menu.
4. Choose **New Story**, create or keep Rowan, and begin in Rowan's house.

## Controls

| Input | Action |
|---|---|
| **W A S D** | Move |
| **W, W (hold)** | Double-tap forward to run |
| **Left Shift** | Crouch |
| **Space** | Jump; hold to keep hopping (costs stamina) |
| **Mouse** | Look around |
| **Left click** | Attack |
| **F** | Toggle flashlight |
| **Q** | Quick Step dodge (once the skill is learned) |
| **G (hold, release)** | Charged heavy strike (once Heavy Strikes is learned) |
| **E** | Interact with a door, chest, or villager; advance dialogue |
| **Space** | Also advances dialogue while it is open |
| **I** | Open / close the inventory |
| **M** | Open / close the storybook map |
| **V** | Toggle first / third person |
| **Esc** | Close dialogue / map, or pause (Save and Load live here) |
| **F5** | Quick save to the manual slot |
| **F9** | Quick load the newest save |
| **F3** | Toggle debug overlay |
| **J** | Journal (future) |

New games start in **first person**. Press **V** to switch to third person and back.

## Validation

Open a smoke test scene in the editor and press **F6**, or run:

```text
godot --headless --path . tests/phase0_smoke.tscn
godot --headless --path . tests/phase1_smoke.tscn
godot --headless --path . tests/phase2_smoke.tscn
godot --headless --path . tests/phase3_smoke.tscn
godot --headless --path . tests/guns_smoke.tscn
godot --headless --path . tests/gun_upgrades_smoke.tscn
godot --headless --path . tests/bee_cycle_smoke.tscn
godot --headless --path . tests/graveyard_smoke.tscn
godot --headless --path . tests/new_content_smoke.tscn
godot --headless --path . tests/death_screen_smoke.tscn
godot --headless --path . tests/seasons_smoke.tscn
godot --headless --path . tests/crime_smoke.tscn
godot --headless --path . tests/property_smoke.tscn
godot --headless --path . tests/ui_layers_smoke.tscn
godot --headless --path . tests/horse_smoke.tscn
godot --headless --path . tests/factions_smoke.tscn
godot --headless --path . tests/marriage_smoke.tscn
godot --headless --path . tests/gothic_interiors_smoke.tscn
godot --headless --path . tests/pause_character_smoke.tscn
godot --headless --path . tests/bone_creature_persistence_smoke.tscn
godot --headless --path . tests/glb_wells_smoke.tscn
godot --headless --path . tests/lantern_moth_smoke.tscn
godot --headless --path . tests/lore_festivals_smoke.tscn
godot --headless --path . tests/path_network_smoke.tscn
godot --headless --path . tests/final_ending_smoke.tscn
```

For real FPS and draw calls, run the windowed sample (not headless):

```text
godot --path . tests/performance_fps.tscn
```

The GitHub **Smoke Tests** workflow discovers every `tests/*_smoke.tscn`
automatically and splits them across four parallel jobs, so a new smoke scene
is covered without editing the workflow. It fails if fewer than 80 smoke scenes
are found, which catches a silently empty matrix.

`phase0_smoke` checks the autoloads, main scene, input actions, collision
layers, audio buses, settings round-trip, and pause flow.

`phase1_smoke` loads the real test room and drives the player: camera toggle,
camera collision near a wall, walk, double-tap running, crouch, jump, held-jump
stamina hopping, gravity, the door, the chest, the HUD, the fade overlay, and
pausing.

`phase2_smoke` loads the same room and exercises the RPG loop: item
definitions, the item database, stacking and capacity, equip/unequip, health,
stamina, chest loot reaching the inventory, the inventory panel, an enemy that
chases and hits, armor reducing that hit, sword swings killing it, and drinking
a potion.

`phase3_smoke` covers the world clock, the version-3 save format, the slot model,
`newest_slot()` selection, quicksave and autosave isolation (temporarily backing
up and restoring slots 0 and 1), the saveable contract on the player, chests,
the door, and the enemy, a full write/read/apply round trip, corrupt and
future-version saves, chunk streaming from the `tests/fixtures/chunks/`
fixtures, `chunk_origin` placement, the room's exit gate, the HUD clock, the
town's continuous `Realm` node, and the pause-menu save/load buttons.

`guns_smoke` and `gun_upgrades_smoke` cover the revolver, its ammo, and all five
station upgrades. `bee_cycle_smoke` drives the apiary's pollen cycle through a
full hive → flower → hive round trip. `graveyard_smoke` covers the Loose Shadow,
the hiding cabinet beside the graves, the dread volume, and the faster graveyard
fog surge. `final_ending_smoke` covers the ending scene and the release credits.

They print `PHASE0_SMOKE_OK` / `PHASE1_SMOKE_OK` / `PHASE2_SMOKE_OK` /
`PHASE3_SMOKE_OK`, plus `BEE_CYCLE_SMOKE_OK` / `GRAVEYARD_SMOKE_OK` and the
other suites' own `..._OK` markers, when everything passes.

Saves are written to `user://saves/slot_0/save.json` (manual/quicksave) and
`user://saves/slot_1/save.json` (autosave); on Windows that is
`%APPDATA%\Godot\app_userdata\rpg game\saves\slot_<n>\save.json`.

## CI and releases

- **Smoke Tests** (`.github/workflows/smoke-tests.yml`) runs on every push and
  pull request to `main` and on demand. It imports the project once, then runs
  the smoke suites in four parallel groups and fails if any scene does not
  print its `..._OK` marker.
- **Release Windows Build** (`.github/workflows/release-windows.yml`) runs on a
  `v*` tag or manually. It exports the `Windows Desktop` preset to
  `.export/windows/RPGGame.exe`, uploads it as an artifact, and attaches it to
  the GitHub release for tag builds.
- Locally, with export templates installed:

  ```text
  godot --headless --path . --export-release "Windows Desktop" .export/windows/RPGGame.exe
  ```

  `.export/` is ignored by Git, so build output is never committed.

## Project structure

```text
assets/     models, textures, audio, fonts, animations, maps
core/       autoload services, game state, save helpers
features/   player, interaction, combat, inventory, quests, NPCs, world, UI
data/       item, quest, NPC, ability, and loot definitions
scenes/     boot, menus, town, and the test room
ui/         shared theme resources
tests/      smoke tests
```

## Rules for contributors

Read `AGENTS.md` before changing anything. It defines the architecture, naming,
communication, save, and performance rules for the project.

## Notes

- Do not edit `.godot/`; it is generated by the editor.
- The project is designed around feature folders and small reusable components.
- **Continue** loads the newest save or autosave; it is enabled as soon as
  either slot exists.
