# Release Checklist

Use this before publishing a public Windows or Web build. A green CI run is
necessary but not sufficient.

## Code and saves

- [ ] `Smoke Tests` workflow is green on `main` and on the release tag.
- [ ] `phase3_smoke` passes (save version 3, slots, corrupt/future saves).
- [ ] The release tag is created only after the code fixes in `ROADMAP.md`'s
      first section are accepted.
- [ ] Manual pass: New Story → save → quit → Continue / Load Story.
- [ ] Manual pass: press Esc in Character Creation and confirm gameplay resumes.
- [ ] Manual pass: Lantern Hollow exit returns to the Old Settlement.
- [ ] Manual pass: Bone Creature and Underrooter stay dead after save/load.

## Performance

- [ ] Run `tests/performance_fps.tscn` in a windowed build and record FPS and
      draw calls (the headless baseline only measures scene complexity).
- [ ] Confirm the Windows export launches without the editor.
- [ ] Confirm the Web build holds the target frame rate in a real browser.

Current sample (2026-12-11, Intel UHD Graphics, editor open, one 2-second
sample): **40 FPS, 2,981 draw calls, 680,601 primitives**. The 60 FPS target and
the 1,000 draw-call hard cap are not met on this machine; optimise before a
public release.

## Content

- [ ] Lantern Moth manual playtest (lighting, dive telegraph, weak point,
      spare prompt, reward, reload).
- [ ] Phase 7 activities each have an acquisition path and a first-time
      explanation.
- [ ] No placeholder art remains on the highest-screen-time characters.
- [ ] Field Notes / Almanac entries match the shipped content.

## Asset provenance and licensing

These are **blockers** until verified. `CREDITS.md` records the current status.

- [ ] Verify provenance for the user-supplied GLBs in
      `assets/models/furniture`, `assets/models/mycelgrove`,
      `assets/models/nature`, `assets/models/props`, `assets/models/village`
      and `assets/models/hollow_woodland_cottage.glb`.
- [ ] Verify the loose source art under `assets/from_2d/source` and
      `assets/from_2d/source/downloads`.
- [ ] Keep the CC0 notices for the Poly Haven skies, Fantasy Ruins Pack,
      Kenney Nature Kit and Town RPG Pack.
- [ ] Keep the MIT notices for the shipped Godot addons and Godot itself.
- [ ] Confirm no proprietary or no-licence pack has returned to the tree.
- [ ] Do not publish while any asset in the build is still unverified.

## Secrets and repository hygiene

- [ ] Scan for API keys, tokens, passwords, `.env` files and private paths.
- [ ] Do not commit `.godot/`, `.export/`, user saves or logs.
- [ ] Review the diff of the release tag, not only `main`.

## Packaging

- [ ] Windows preset exports `RPGGame.exe` with `CREDITS.md` included.
- [ ] Web preset exports and deploys through GitHub Pages.
- [ ] The Pages footer names the current phase.
- [ ] The GitHub release notes name the version and the known limitations.

## Known limitations to state in the release

- The Lantern Moth cave and model are first-pass blockout art; feel and
  lighting need a manual pass.
- Recorded voice performances are not shipped; text is primary.
- The magic tree stops at Recall/Anchor plus the teacher lessons.
- Some GLB provenance is still unverified (see above).
- Real FPS/draw calls must be measured on the target machine.
