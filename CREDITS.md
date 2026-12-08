# Credits

**User clarification (2026-12-08):** only free / public-domain assets are intended for this project; all third-party assets should already be public domain. This note does not override a contradictory upstream `LICENSE` / `PROPRIETARY` notice shipped inside the repository, and it does not verify provenance for material not listed below. Verified CC0 + MIT credits are included; conflicts are retained rather than silently relicensing anything.

## Original project

**Mycelgrove Hollow** (repository title: **rpg game**) — original project code, writing, generated and painted art, synthesised audio, recipes, lore-integrated scenes, and original tools created for this project.

Original material in this repository remains the copyright of its original author(s); no additional game-content license is asserted here. No existing attribution or license notice has been removed.

Art and audio shipped in the project that are labelled original, generated, painted, synthesised, carried over from the companion **Hollow 2D** project, or created by the project authors are credited here as **Original / generated / companion Hollow 2D**. The separately verified third-party assets below retain their own licenses.

---

## Original expansion art

- `assets/icons/items/gun.svg`, `GunUpgradeStation`, `PlayerRanged._build_gun`, and `Webley Mk IV Revolver` are original simplified project additions; no external model, scan, generated image, or third-party art was copied.
- Historical reference for an original simplified revolver illustration: [The Royal Navy during the Second World War A8363](https://commons.wikimedia.org/wiki/File:The_Royal_Navy_during_the_Second_World_War_A8363.jpg), photographer **Pelman, L (Lt), Royal Navy official photographer**, **Imperial War Museums**, **public domain**, verified Wikimedia Commons. The historical **Webley Mk IV** British World War II service revolver / .38 calibre name is accurate; no claim of a verified in-game historical provenance is added.

---

## Third-party assets

### Poly Haven — CC0

The following CC0 equirectangular HDRI sky panoramas are shipped in `assets/sky/`. Source: [Poly Haven](https://polyhaven.com/); license: [Poly Haven license](https://polyhaven.com/license). Credit is not legally required for CC0, but attribution is appreciated.

| Shipped file | Poly Haven asset | Use in game | Creator / provider |
|---|---|---|---|
| `qwantani_dawn_puresky_2k.hdr` | [Qwantani Dawn (Pure Sky)](https://polyhaven.com/a/qwantani_dawn_puresky) | clear day | Greg Zaal; Jarod Guest processing; edited sky-only version |
| `qwantani_night_puresky_2k.hdr` | [Qwantani Night (Pure Sky)](https://polyhaven.com/a/qwantani_night_puresky) | night | Greg Zaal; Jarod Guest processing; edited sky-only version |
| `kloofendal_43d_clear_puresky_2k.hdr` | [Kloofendal 43d Clear (Pure Sky)](https://polyhaven.com/a/kloofendal_43d_clear_puresky) | shipped; currently unused | Greg Zaal; edited sky-only version |
| `kloofendal_misty_morning_puresky_2k.hdr` | [Kloofendal Misty Morning (Pure Sky)](https://polyhaven.com/a/kloofendal_misty_morning_puresky) | fog surge | Greg Zaal; edited sky-only version |
| `kloofendal_overcast_puresky_2k.hdr` | [Kloofendal Overcast (Pure Sky)](https://polyhaven.com/a/kloofendal_overcast_puresky) | rain / mist days | Greg Zaal; edited sky-only version |

### Fantasy Ruins Pack — Ron Kapaun / 3TD Studios — CC0

- Asset: **Fantasy Ruins Pack**, also called **3TD Fantasy Ruins Pack**.
- Original creator: **Ron Kapaun**, **3 Tier Digital Studios / 3TD Studios**.
- Original source: [OpenGameArt: 3TD Fantasy Ruins Pack](https://opengameart.org/content/3td-fantasy-ruins-pack), originally released November 6, 2014.
- Original pack file: `Fantasy Ruins Pack.zip`; shipped source copy: `assets/source_packs/3d/Fantasy Ruins Pack.zip`.
- A second identical/source copy is shipped as `assets/source_packs/3d/Fantasy Ruins Pack (1).zip`.
- License: **CC0 / Public Domain**. No attribution is required; attribution is appreciated. Full license: [Creative Commons Zero 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
- Bundled notice inside original source: `FantasyRuins_Ready/3TD_CC0_License_EULA.pdf`.
- Shipped converted pieces in `assets/models/ruins/`: `cathedral_ruin`, `ruin_arch`, `speaking_stones`, `temple_ruin`, plus extracted textures.
- Conversion note: original DAE references to machine-specific texture paths were rewritten; pieces were converted to GLB with Blender 4.5; scaling/position changes do not change asset licensing.
- Nothing in this folder is saveable.

### Kenney Nature Kit 2.1 — Kenney — CC0

- Asset: [Nature Kit](https://kenney.nl/assets/nature-kit), version **2.1**.
- Creator/provider: **Kenney**, [kenney.nl](https://kenney.nl); created/distributed April 29, 2020; original creation timestamp in bundled notice 29-04-2020.
- License: **Creative Commons Zero, CC0**; [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Credit is not mandatory but appreciated: **Credit Kenney or www.kenney.nl**.
- Shipped source-only pack: `assets/source_packs/3d/Nature Kit (2.1).zip`.
- Bundled notice: `License.txt`. Support/source links in bundled notice: [Kenney donate](http://support.kenney.nl), [requests](http://request.kenney.nl), [Patreon](http://patreon.com/kenney/), [KenneyNL on X](http://twitter.com/KenneyNL).
- No Nature Kit content is loaded into the game from this source pack; no attribution requirement applies, but credit is included.

### Town RPG Pack — Luis Zuno (@ansimuz) — CC0

- Asset: **Town RPG Pack**, source pack `town_rpg_pack.zip`.
- Original creator: **Luis Zuno**, [@ansimuz](https://ansimuz.com), **Ansimuz**.
- Original source/store: [ansimuz.itch.io](https://ansimuz.itch.io); free downloads also listed at [ansimuz.com](https://ansimuz.com).
- License: **CC0 / Creative Commons Zero 1.0**; [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Copyright / attribution notice in bundled license: **“Artwork created by Luis Zuno (@ansimuz).”** Attribution is requested/appreciated but not required.
- Shipped source-only pack: `assets/source_packs/2d/town_rpg_pack.zip`.
- Bundled notice: `license.txt`.
- No content from this source pack is loaded into the game from `assets/source_packs/2d/town_rpg_pack.zip`.

---

## Additional shipped source-only material / provenance status

The following shipped repository material has **not** had complete originality or third-party license verification; no credit is invented. It is **not** silently reclassified as original. Confirm provenance + attribution + license before public/release use. Nothing here has been deleted.

- `assets/source_packs/3d/modular_terrain_collections.zip` — **source-only**; repository says no licence file; source-only until license verified. No in-game content is loaded from it. Possible external matches do not prove which original pack/version/license applies.
- Loose source art in `assets/from_2d/source`, `assets/from_2d/source/downloads`, `assets/from_2d/frames`, `assets/from_2d/materials`, `assets/from_2d/sprites`, `assets/models/from_2d`, `tests`, `reference`, `fern_review`, and other source directories — verify original provenance + third-party license + attribution where applicable. Shipped in-game art not listed above is not claimed to be third-party; it is claimed only as **original / generated / companion Hollow 2D** where supported by project records.
- `assets/models/hollow_woodland_cottage.glb` — project notes say it was copied from a user-supplied Blender scene + GLB; verify underlying mesh/texture provenance + license. Other user-supplied `assets`, `assets/source_packs`, `assets/models`, `assets/from_2d`, `tests`, `downloads`, `Backups`, `shared`, `lore`, and companion-project material require source checking before release.
- Source-pack `README` notices and bundled zipped `License.txt`, `license.txt`, `3TD_CC0_License_EULA.pdf`, `CREDITS.TXT`, `ATTRIBUTIONS`, `COPYRIGHT`, `LICENSE`, `LICENCE`, or `NOTICE` files, where present, are retained; no bundled notice was removed.

---

## Third-party code / addons / development tools

These are shipped in repository or used to produce shipped content. They are not claimed as original game code. Preserve each upstream license + attribution + source notice. A **shipped repository addon is not automatically proof that its contents are licensed for reuse**.

### Godot MCP

- **Godot MCP**, `addons/godot_mcp`, `addons/godot_mcp_addon.zip`.
- License: **MIT**, [MIT license](https://opensource.org/license/mit).
- Copyright **(c) 2026 Johnny D**.
- Source/project references in addon; no code deletion or relicensing performed.
- `AGENTS` records Godot Editor MCP addon v2026.10.20.1; project-scoped tooling only; no runtime dependency or game code reference.
- Full MIT license text: `addons/godot_mcp/LICENSE`.

### Godot MCP Toolkit

- **Godot MCP Toolkit**, `addons/godot_mcp_toolkit`.
- License: **MIT**, copyright **(c) 2026 NPGameDev**.
- GDScript independently written. Preserve `addons/godot_mcp_toolkit/LICENSE` + `addons/godot_mcp_toolkit/ATTRIBUTIONS.md`.
- Attributions list references to **Coding-Solo/godot-mcp** (Solomon Elias, MIT), **tugcantopaloglu/godot-mcp** (Tugcan Topaloglu, Solomon Elias, MIT), **salvo10f/godotiq** (GodotIQ, MIT), **youichi-uda/godot-mcp-pro** (Youichi Uda / y1uda, MIT plugin component), **ee0pdt/Godot-MCP** (unnamed author in license, MIT), **tomyud1/godot-mcp** (Tomer Yud, MIT), **rayxuln/hastur-operation-plugin** (Raiix, MIT), **AndreaTerenz/WebSocket** (Andrea Terenziani, MIT). Those references are **not claimed as copied code**; `ATTRIBUTIONS.md` says no code was copied. Preserve notices if code is later adapted.
- **Branding:** Jessica Mariana Aisen created commissioned logo/hero art for Godot MCP Toolkit; copyright held by NPGameDev; logo/icons/banner/name are **not** licensed for reuse. No such brand asset is relicensed here.
- Companion `@npgamedev/godot-mcp-server` has separate attributions/licenses, not reproduced in this repo.

### Godot AI

- **Godot AI**, `addons/godot_ai`, `addons/godot_ai_workbench`.
- License: **MIT**, copyright **(c) 2025 Godot AI contributors**.
- Preserve `addons/godot_ai/LICENSE`, source notices, `addons/godot_ai_workbench`, and third-party provider/addon notices.
- Full MIT license text: `addons/godot_ai/LICENSE`.

### Orca

- **Orca**, `addons/orca`.
- License: **MIT**, copyright **(c) 2026 Minghang Chamling**.
- Preserve `addons/orca/LICENSE`, `addons/orca/native`, provider SDK, native-component, generated-icon, and other attributions/licenses. No claim is made that every bundled native/provider component inherits Orca’s top-level MIT license.
- Full MIT license text: `addons/orca/LICENSE`.

### Ziva Agent

- **Ziva Agent**, `addons/ziva_agent`, shipped native binaries + addon content.
- License: **Proprietary License**, copyright **(c) 2025–2026 Zivash, Inc.; Ziva**, all rights reserved.
- No permission is granted to copy, modify, distribute, sublicense, or use except as expressly authorized by Ziva in writing. Written permission or verified inclusion rights are required before public/full-source distribution; **nothing is deleted or relicensed here**.
- License contact: `license@ziva.sh`. License notice: `addons/ziva_agent/LICENSE.md`.
- Project scans find no secrets; proprietary licensing is separate from secret scanning.

### Blender

- **Blender** was used to convert selected CC0 Fantasy Ruins pieces to GLB and to build original generated assets. Blender itself is not shipped in this repository. Blender license + bundled component notices apply when distributing Blender; see [Blender license](https://www.blender.org/about/license/).
- `tools/make_bow_glb.gd`, `tools/make_*.py`, `tools/make_*.gd`, `tools/cut_generated_sprites.py`, and other original tools are project-generated; no third-party tool source is relicensed.

---

## Godot Engine

**Godot Engine 4.7.2** is used to build and run the game. Godot is free and open source under the permissive **MIT / Expat** license. The Godot engine’s copyright/license does not restrict licensing of original game content created with it, but redistributing Godot requires preserving Godot’s copyright + permission + warranty notice. Distributed Godot web builds must retain Godot + third-party component notices.

Source/license: [Godot Engine license](https://godotengine.org/license/); [Godot LICENSE.txt](https://github.com/godotengine/godot/blob/master/LICENSE.txt); [Godot COPYRIGHT.txt](https://github.com/godotengine/godot/blob/master/COPYRIGHT.txt); [Godot AUTHORS.md](https://github.com/godotengine/godot/blob/master/AUTHORS.md).

```text
Copyright (c) 2014-present Godot Engine contributors.
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

-- Godot Engine <https://godotengine.org>
```

Godot Engine uses third-party libraries + code snippets under their own licenses + copyright notices. Refer to `COPYRIGHT.txt` + linked source for complete list. Built-in fonts + other engine components retain their own bundled licenses. No third-party component notice is replaced by this credit.

---

## Generated + synthesised assets

Unless listed above as third-party, project audio + art listed by shipped scripts as synthesised/generated/painted/drawn/procedural/original, including `assets/audio`, `assets/audio/recorded`, `assets/audio/music`, `assets/audio/ambience`, `assets/audio/sfx`, `assets/from_2d`, `assets/icons`, `assets/models`, `assets/maps`, and UI art, are credited to the original project. `assets/audio/recorded` contains **generated placeholders**, not live recordings; replacement real recordings require checking rights + provenance. No recorded samples or ripped audio are claimed.

---

## No secrets

No API keys, SSH keys, private keys, passwords, tokens, credentials, `.env`, `user://` saves, logs, generated `.godot`, `.import`, `.export`, or engine caches are intentionally included. Source-control + release scans must verify **current tree + full Git history** before public distribution. Third-party source archives retain their own embedded notices; no embedded secret has been claimed or printed.
