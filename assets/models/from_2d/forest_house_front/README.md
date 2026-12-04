# Forest house front — first 2D → 3D conversion

**Status:** prototype for approval. Not placed in any gameplay scene.

## Source of truth

- Original sheet: `../../Hollow_2D/assets/Pixel-Art Forest Village Asset Sheet.png`
- Crop used in the 2D game: `Rect2(0, 391.9027, 252.46786, 344.6233)`
- Copy used as the texture:
  `assets/from_2d/textures/Pixel-Art Forest Village Asset Sheet__house_front.png`
  (253 × 345 px, RGBA, ~56% opaque). The original sheet was not edited.
- Dated backup before conversion:
  `Backups/2026-11-28_pre_conversion/Hollow_2D_assets/`

## What was built

`forest_house_front.tscn` is a separate 3D prefab:

- `FrontFace` / `BackFace` / `LeftFaceArt` / `RightFaceArt` — thin textured mesh
  faces carrying the **full original crop** on all four sides. The transparent
  gaps in the crop are filled with a colour sampled from the painting itself;
  this is a separate copy
  (`Pixel-Art Forest Village Asset Sheet__house_front_filled.png`, plus a
  mirrored copy for the rear/left faces). The original crop and original sheet
  remain untouched. The old `Art`/`ArtBack` sprite planes were removed.
- `LeftFaceArt`, `RightFaceArt` — thin mesh faces on the side walls carrying the
  **full original house crop** (the rear-mirrored copy on the left, the plain
  crop on the right), so the door, windows, ivy and ground details from the
  painting appear on every face. The earlier small window patches were removed.
- `ChimneySmokeArt` — the painted chimney and smoke from the same crop, cropped
  to `(50,0,150,115)` as `Pixel-Art Forest Village Asset Sheet__house_chimney_smoke.png`,
  replacing the plain grey chimney box (which is hidden).
- `LeftWall`, `RightWall`, `BackWall` — new primitive geometry giving the
  building depth. Their texture is a **separate copy** of the original
  `Rustic Pixel Wood Texture Set.png` (left 768×1024 planks), saved as
  `assets/from_2d/textures/Rustic Pixel Wood Texture Set__forest_house_walls.png`.
  The original sheet was not edited.
- `Foundation`, `RoofLeft`, `RoofRight`, `Chimney` — additional structural
  geometry. The walls and both roof slopes are unshaded so the copied original
  art keeps its colours. The roof slopes use a separate copy of the thatch
  area of the same house crop:
  `assets/from_2d/textures/Pixel-Art Forest Village Asset Sheet__house_roof.png`
  (60×40 px, crop `(135,110,195,150)` from the already-copied crop).
- `Collision` — simple world-layer box so the building is solid.

The painted front, smoke, windows, fence and ground shadow all remain visible
as drawn. No original sprite was recoloured, simplified or removed.

## Verification

`tests/asset_conversion_smoke.gd` has 47 checks: source metadata, transparency,
both art planes and their orientation/flip, the rear plane sitting outside its
wall, a pitched roof that clears the painted eaves, full-height unshaded walls
with the copied wood texture, and no gameplay scene reference.
