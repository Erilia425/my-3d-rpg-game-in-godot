# Roadmap

The current shipped state is described in `README.md` and `AGENTS.md`. This
file lists the next work in priority order; it is a plan, not a promise that a
change is safe without its own design check.

## 1. Lantern Moth / Lantern Hollow

- Manual playtest of the Pale Watcher reveal, gate, flashlight detection, dive
  telegraph, weak-point window, spare prompt and return travel.
- Tune detection range, dive damage, weak-point duration and presentation from
  the playtest.
- Keep the encounter **spare-only** for now. A kill ending needs a lore and
  reward decision (who records it, what it unlocks, what it says about the
  moth).
- Update `DESIGN.md` and the knowledge docs after the manual pass.

## 2. Phase 7 activities

- Give every activity a clear acquisition path, a first-time explanation and a
  reason to return: fishing, baking, weaving, beekeeping, tracking, clockwork,
  music, gardening and the festival.
- Review save behaviour and failure states (burnt bread, broken thread, a
  missed festival) so failure is still a story rather than a dead end.
- Fill the remaining Almanac and Field Notes entries.

## 3. Art replacement

Replace the highest-screen-time placeholders first:

1. Rowan's third-person model and locomotion clips.
2. Named villagers and the most common creatures.
3. Frequently seen props and interiors.
4. UI art and item icons that still read as placeholders.

Keep the source art and stable save IDs; a replacement model must not change
collision, camera height or gameplay stats.

## 4. Magic tree

The current magic slice is Recall, Anchor and the teacher curricula. A wider
tree needs a design first: which new spells exist, what they cost in memory,
silk or teeth, which teacher gates them, and how the Ledger reacts. Do not add
spells as isolated one-off scripts.

## 5. Regions and quests

- Deepen the existing outlying settlements (Ashfall, Thornridge, Redmere,
  Briarbank) before adding another map-sized region.
- Add quests that use the existing `WorldState` outcomes and the notice-board
  grammar instead of a second quest manager.
- Track the performance budget as the world grows; a new region must fit the
  node and draw-call limits.

## 6. Optional voice layer

The text path is the shipped path. If voice is added, every spoken command
keeps its keyboard/controller equivalent and the voice layer remains optional,
per the Q32 decision.

## 7. Performance and release

- The current windowed samples on Intel UHD are **22–40 FPS / 2,981–3,034 draw
  calls / ~680,000 primitives**, so the 60 FPS target and the 1,000 draw-call
  budget are not met yet.
- Measure again in the editor and in the exported builds, then add LOD, pooling,
  batching or streaming where the measurements justify it.
- Keep the Windows and Web exports green and tagged.

## 8. Tests and tooling

- The smoke workflow now discovers every `tests/*_smoke.tscn`.
- Add focused tests for new content before it ships (the Lantern Moth test is
  the current example).
- Keep the in-memory suites free of real save-slot writes where possible.

## Needs a user decision

- Minimum hardware and whether Steam Deck matters.
- Final keybinds and controller priority.
- Voice/language scope.
- Whether level scaling or fixed encounters are used.
- The Lantern Moth killing ending, if one is ever wanted.
