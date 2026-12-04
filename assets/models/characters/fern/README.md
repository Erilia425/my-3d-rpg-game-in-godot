# Fern — Stage 1 model (not integrated)

Status: **Stage 1 only**. The existing Fern billboard, quest, dialogue, schedule and `LittleMade` child are untouched. This GLB is not placed in any scene yet.

## Source of truth

`Hollow_2D/assets/fern image.png` (1024×1536, RGBA). Original file was not edited.

Exact crop used by `village.tscn:6225`: `Rect2(36.303833, 857.5364, 88.446655, 151.65674)`.

## New texture copies (all cropped from the original sheet)

| File | Source rect | Used for |
|---|---|---|
| `fern_face.png` | (435, 90, 495, 145) | face card |
| `fern_hair_front.png` | (425, 45, 503, 100) | front hair card |
| `fern_torso_front.png` | (425, 115, 503, 175) | front cloak/tunic card |
| `fern_hair_side_l.png` / `_r.png` | (792, 49, 867, 115) | left/right hair cards |
| `fern_torso_side_l.png` / `_r.png` | (792, 105, 867, 175) | left/right cloak cards |
| `fern_hair_back.png` | (670, 640, 770, 730) | back hair card |
| `fern_torso_back.png` | (670, 720, 770, 830) | back cloak card |

Side `_r` files are mirrored copies of the same original crop. No artwork was painted, recoloured or regenerated.

## Model

`fern_3d.glb`: 18 meshes, 278 polygons, 12 materials (9 textured with the crops above, 3 neutral geometry colours sampled from the sprite). Childlike proportions, oversized hair, small face, layered cloak, straps/belt from the original art. Limb nodes are named `ArmL/R`, `HandL/R`, `LegL/R`, `BootL/R` to match `npc.gd` walk-part collection.

UVs are per-part planar coordinates in [0,1]; no world-projected UVs; no overlapping UVs among meshes sharing a texture. PNG alpha is linked into the shader and materials use alpha cut.

Backing volumes for torso and limbs are simple neutral geometry, not claimed as original artwork.
