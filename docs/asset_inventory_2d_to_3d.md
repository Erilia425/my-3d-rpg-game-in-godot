# 2D → 3D asset inventory (read-only)

**Date:** 2026-11-28
**Scope:** the 21 original PNG sheets in `C:\Users\summe\Documents\The Hollow\Hollow_2D\assets\`.
**Status:** inventory only. Nothing has been converted, copied, renamed, edited or deleted.
No scene, script, material or 3D model was changed by this pass.

## Rules this inventory follows

- The original PNGs in `Hollow_2D/assets/` are the source of truth.
- Originals are never deleted, overwritten, renamed, recoloured or simplified.
- Every 3D counterpart is a **separate asset**; the original artwork is used as
  its texture wherever possible, and new geometry (sides, roofs, backs,
  foundations, depth) is added around a preserved front-facing facade.
- Any new texture is a separate file that points back to its source sheet.
- Before any conversion, a dated backup goes in `Backups/` (for example
  `Backups/2026-11-28_pre_conversion/`).
- Convert **one** asset, verify it, and wait for approval before continuing.
- Existing gameplay scenes/scripts are not touched unless explicitly requested.

## How the data was gathered

- Dimensions and alpha mode came from reading each PNG directly (Pillow).
- "Opaque RGB" means the file has no alpha channel; several of these use a
  solid black background and would need a **copy** with the background keyed
  out — the original is never altered.
- Usage came from a read-only scan of `Hollow_2D/scripts/` and all `.tscn`
  files. No GDScript loads these PNGs; all 13 runtime uses are `ext_resource`
  references in `village.tscn`, `house_interior.tscn` and `guest.tscn`.
- Crops are the exact `region_rect` values authored on the 2D sprites.

## Runtime sheets (13 loaded in the 2D game)

| Source file | Size / alpha | Used by | Crop or grid | 3D conversion method |
|---|---|---|---|---|
| `Auntie Bell Character Reference Sheet.png` | 1254×1254, RGBA, 85.5% opaque | `village.tscn:6506` `AuntieBell` | `Rect2(34.47,95.04,406.79,1026.02)` | Cutout card with separate back/side geometry; portrait preserved as front texture. |
| `fern image.png` | 1024×1536, RGBA, 48.6% opaque | `village.tscn:6223`, `house_interior.tscn:79` (player) | `Rect2(36.30,857.54,88.45,151.66)` | Character cutout with depth layers; never replace with a simple colour. |
| `Fantasy Nature Asset Sprite Sheet.png` | 1312×1199, RGB, opaque black background | `village.tscn:6353-6410` (rock, mushrooms, flower, stump) | four manual rects: rock `(278.47,27.26,91.96,104.06)`, mushrooms `(995,711,71,77)`, flower `(440.5,707.17,70.28,104.41)`, stump `(256.68,544.28,194.87,142.42)` | Key black on a **copy**, then alpha-cut quads; add depth for rock/stump. |
| `Gothic Ledger Desk Asset Sheet.png` | 1536×1024, RGBA, 36.7% opaque | `house_interior.tscn:224,268,360` | three rects: desk `(0,83.83,435.91,321.65)`, ledger `(404.52,784.67,288.23,183.18)`, chest `(1270.58,791.11,224.07,174.30)` | Desk/chest: facade texture + separate top, sides and back; ledger: flat paper. |
| `Hollow Cart Fantasy Asset Sheet.png` | 1536×1024, RGBA, 94.9% opaque | `village.tscn:6605` `CartSprite` | `Rect2(266.55,622.32,217.90,276.36)` | Cart facade + wheels/box geometry in depth. |
| `Mycelgrove Hollow NPC Asset Sheet.png` | 1536×1024, RGBA, 94.2% opaque | `village.tscn:6595,6622` | `(44.53,207.92,33.66,51.39)`, `(593.91,151.55,50.58,53.63)` | Tiny character cutouts; keep painted detail at native pixels. |
| `Pixel Art Village Tileset and Forest Clearing.png` | 1536×1024, RGB, opaque | `village.tscn:66` TileSetAtlasSource → `GroundTiles` | **16×16 px grid**, 96×64 tiles, 6,109 entries (one merged 6×6) | Tile atlas: each tile becomes a separate textured quad/material; source untouched. |
| `Pixel-Art Forest Village Asset Sheet.png` | 1312×1199, RGBA, 46.8% opaque | `village.tscn:6273-6542` (trees, houses) | trees `(-1.60,28.04,166.26,361.88)`, houses `(0,391.90,252.47,344.62)`, `(1061.44,410.95,241.66,341.78)`, `(1028.49,752.80,282.66,446.20)` | **Best first building candidate**: preserve house front as facade, add roof/sides/back/foundation. Trees: cutout quad + trunk depth. |
| `Rustic Medieval Furniture Sprite Sheet.png` | 1536×1024, RGBA, 41.4% opaque | `house_interior.tscn:157-371` (table, chairs, shelf, bed, fireplace) | table `(577.35,46.90,296.25,185.89)`, chairs `(932.32,53.05,131.19,165.64)`, shelf `(1251.77,328.57,284.23,256.67)`, bed `(16.74,312.51,112.34,236.11)`, fireplace `(18.16,596.89,203.64,235.59)` | Facade + real depth; fireplace needs separate mantle/stone sides. |
| `Rustic Medieval Iron-Braced Door Sprite.png` | 1254×1254, RGB, opaque | `house_interior.tscn:152` `ExitDoor` | whole image, no crop | Door panel texture on a hinged 3D frame; add thickness and back. |
| `Rustic Pixel Wood Texture Set.png` | 1536×1024, RGB, opaque | `house_interior.tscn:57` floor, `321/328/335` walls | floor whole; walls `(788.35,0,747.65,1024)`, `(797.73,0,738.27,1024)` | Tiling material on separate floor/wall meshes; no recolouring. |
| `The Guest_ Fungal Spirit Sprite Sheet.png` | 1214×1295, RGBA, 35.3% opaque | `guest.tscn:14` `Guest/Sprite2D` | `Rect2(16.53,33.07,176.37,762.40)` | Layered character cutout; preserve pale wood/fungal detail. |
| `Whispers of the Hollow Character Sheets.png` | 1536×1024, RGB, opaque | `village.tscn:6639,6655` (Rowan, Seamstress) | `(272.64,298.33,49.78,86.38)`, `(1335.42,306.39,45.83,78.14)` | Character cutouts with depth; source portraits stay intact. |

## Reference-only sheets (8; not loaded at runtime)

| Source file | Size / alpha | Verdict | Allowed use |
|---|---|---|---|
| `door asset.png` | 1536×1024, RGBA, 100% opaque | Unused; the in-game door is the Rustic Iron-Braced one | Art reference only. |
| `Fantasy Village Path Tileset Atlas.png` | 1312×1199, RGB, opaque | Unused in 2D; already reused in the 3D project's lanes | Existing crops only; do not re-cut from original. |
| `Mycelgrove Hollow Asset Sheet.png` | 1536×1024, RGBA, 93.5% opaque | Well/bridge/flower-bed reference sheet | Art guidance for geometry; not a texture until a crop is approved. |
| `Mycelgrove Hollow River Assets Map.png` | 1312×1199, RGB, opaque | Unused; 2D map is drawn procedurally | Reference for river dressing. |
| `Mycelgrove Hollow Tileset Guide.png` | 1536×1024, RGB, opaque | Guide sheet, no tileset built from it | Reference only. |
| `Mycelgrove Hollow_ A Storybook Village Map.png` | 1312×1199, RGB, opaque | Unused; map UI is procedural | Reference only; the 3D project already keeps a copy. |
| `Rustic Enchanted Furniture Sprite Sheet.png` | 1536×1024, RGBA, 22.5% opaque | Unused; only the Medieval furniture sheet is loaded | Reference for extra furniture later. |
| `The Guest_ A Bioluminescent Forest Entity.png` | 1214×1295, RGBA, 99.9% opaque | Concept art, not the in-game Guest sprite | **Art direction only** — never use as a replacement texture for the loaded Guest sprite. |

## File organisation for future conversions

- Originals: `Hollow_2D/assets/<original filename>` — untouched.
- Backups: `Backups/<date>_pre_conversion/` — created before any conversion.
- 3D counterparts: `Hollow_3D/assets/models/from_2d/<slug>/<slug>.glb`.
- New textures: `Hollow_3D/assets/from_2d/textures/<original filename>` (a copy,
  never a modification of the original).
- Each model folder gets a `README.md` naming the exact source sheet, the
  crop rectangle used and what geometry was added.

Example mapping: `Pixel-Art Forest Village Asset Sheet.png` crop
`(0,391.90,252.47,344.62)` → `assets/models/from_2d/forest_house_front/`.

## Verification checklist for the first conversion

1. The original sheet is byte-identical (compare hash/size before and after).
2. The cropped texture shows the original colours, outlines and details.
3. Transparency/alpha-cut works — no white or black halo.
4. Front facade matches the source art when viewed head-on.
5. Added sides, roof, back and foundation are **separate geometry**, not a
   recolour or replacement of the art.
6. The GLB imports into Godot 4.7.2 and displays correctly in a test scene.
7. No gameplay scene or script changed.
8. The user approves before any second asset is converted.

**First asset chosen and built (2026-11-28):** `forest_house_front` from
`Pixel-Art Forest Village Asset Sheet.png` crop `(0,391.9027,252.46786,344.6233)`.
The prefab and cropped texture live in `assets/models/from_2d/forest_house_front/`
and `assets/from_2d/textures/`; `tests/asset_conversion_smoke.tscn` has 47 checks (all four mesh faces carrying full filled art, no transparent gaps, roof with copied thatch, painted chimney/smoke, wood depth behind the art).
The source sheet's SHA-256 is unchanged (`454A17D6…E4E3AE4E3AE`) and matches the
dated backup. **Awaiting approval before any second conversion.**
