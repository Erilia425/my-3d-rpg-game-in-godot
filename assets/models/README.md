# First-person bow/arm asset

`first_person_bow.glb` ships here as an **original, generated skinned asset**.
It was built by `tools/make_bow_glb.gd` from primitive parts merged into one
skinned mesh, weighted to a five-bone chain (`Root`, `Bow`, `String`, `Hand`,
`Forearm`). The `draw` clip is a real `Skeleton3D` bone animation: the string and
hand pull back together. It is blockout art, not a hand-sculpted model, but the
rig and skin are genuine.

Replace it with another rigged/skinned `.glb` (or `.gltf`) at the same path and
`PlayerRanged` uses that instead; no code change is needed.

Expected of a replacement:

- root node at the camera origin, facing -Z (the crosshair direction);
- an `AnimationPlayer` with an animation named **`draw`** (0 → 1);
- scale in metres, sized so the bow sits at roughly `(0.3, -0.28, -0.6)` from
  the camera (the procedural rig's placement).

To regenerate the asset after editing the tool:

```text
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script tools/make_bow_glb.gd
```

Then open the project in the editor once so the `.glb` is imported.
