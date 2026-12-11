# Systems and Feature Roadmap

This page separates current project systems from ongoing and future work. The README and source files are the detailed reference; this is a compact handoff.

## Present in the project

- Player movement, first/third-person camera, health, stamina, melee and ranged combat, equipment, inventory, and saves.
- NPC dialogue, named villagers, schedules, quests, interiors, shops, factions, trust, crime, and town state.
- Continuous exterior world with Mycelgrove Hollow, Ashfall, Thornridge, the farm and Cider Mill, Lavender Field, Project Lantern office, and other landmarks.
- Fishing, baking, weaving, beekeeping, tracking, clockwork, music puzzles, gardening, and village festival content. Individual activities vary in completeness and should be checked in their scripts before being called polished.
- Skills and boss abilities; crafting and potion content; storybook map, field notes, seasons, and horror encounters.
- Horror includes hiding cabinets, the Loose Shadow, graveyard fog, caves, and multiple bosses. Lantern Hollow and the Lantern Moth are a blockout with a headless smoke test; manual feel and lighting tuning is still pending.

## Active work and next priorities

1. Continue the current Phase 7 activity pass: connect activities to acquisition, quests, feedback, persistence, and progression; finish rough edges before adding another activity.
2. Replace placeholder art where players see it most. Rowan's third-person model and animations are a high-impact target, followed by frequently seen enemies and bosses. Use original or licensed assets and track provenance.
3. Manually playtest and tune the Lantern Moth loop (the headless smoke test already covers the exit, weak point, reward and gate).
4. Expand magic, regions, interiors, and quests in approved increments.
5. Maintain consistent project documentation and keep implementation status separate from ideas.

## Development rules

Inspect the current scripts, scenes, data IDs, and save format before changing a system. Prefer small additions that reuse existing components. Do not silently replace systems or claim untested work is verified. See root `AGENTS.md` for the full rules.
