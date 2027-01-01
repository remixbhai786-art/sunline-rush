# Free CC0 3D Models Audit — Sunline Rush

> **Scope:** Read-only evaluation of free CC0 `.glb`/`.gltf` packs (no login/attribution traps) vs. Sunline Rush's existing procedural Godot 4.8 `gl_compatibility` meshes.
> **Current project baseline:** `assets/` = **404 KB** (fonts + SVG only), `scripts/` = **524 KB** (`6,792` LOC world/game GDScript), `shaders/` = **40 KB**, `ui/` = **128 KB** (~**1.09 MB** total, zero external 3D blobs!).

---

## Verdict: **KEEP PROCEDURAL**

Our procedural meshes already outperform generic CC0 asset packs on **gameplay metric fit, skin/hoverboard dynamism, cohesive golden-hour art direction, `gl_compatibility` mobile speed, and APK size**. Dropping in external packs would *regress* character skinning/Showroom parity, break exact train-roof ramp heights (`3.23 m`), clash artistically across kits, and bloat the APK.

*(If extra street-level background clutter is ever desired in a future update, **only** cherry-picking ~5–8 props from `KayKit-City-Builder-Bits-1.0` below is clean, CC0, directly downloadable, and lightweight.)*

---

## 1. Side-by-Side Comparison Matrix

| Pack / Source | License / Traps | Format & VM Direct Download | Measured Size & Poly Budget | Style & Rig Match vs Sunline Rush | Verdict |
|---|---|---|---|---|---|
| **Existing Sunline Rush Procedural** (`world_builder.gd`, `hero_rig.gd`, `chunk_streamer.gd`, `chaser_rig.gd`) | 100% original IP (zero traps) | Pure GDScript + procedural `NoiseTexture2D` | **~1.09 MB total project**; tiny draw calls, fast `gl_compatibility` | **Exact fit:** R160 trains (`2.40×3.05×14.50 m`, `3.23 m` ramp match), 3 liveries, LED marquees (`EXPRESS`/`SUNLINE`/`METRO 01`), **4 dynamic skins** (`sol`/`cobalt`/`goldline`/`crimson`), **3 hoverboards**, **7 anim states**, 1:1 Showroom portraits | **KEEP** |
| **`KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0`** ([GitHub](https://github.com/KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0)) | **CC0-1.0** verified in `LICENSE.txt` (optional credit, no login) | `.gltf`/`.bin` + Godot addon layout. **HTTP 200** (direct `git clone`/`gh api`) | **1.74 MB** whole `.gltf`+`.bin`+`19.9 KB` shared atlas (`~257` tris median per KayKit benchmark) | Chunky diorama city blocks (`building_A..H`, `watertower`, `bench`, `dumpster`, `firehydrant`, `trafficlight_A..C`, `car_taxi`). **No trains/runners/hoverboards.** Slight toy-style gap vs tall NYC skyline | **Optional props only** (cherry-pick `watertower`, `bench`, `dumpster`, `firehydrant`, `car_taxi` ~`200 KB`) |
| **`kayquer/kit-cidade-lowpoly`** ([GitHub](https://github.com/kayquer/kit-cidade-lowpoly)) | **CC0-1.0** verified in `LICENSE` (no login) | 207 flat-color `.glb` models, no textures. **HTTP 200** | **11.9 MB** (`models/`), `≤1,500 tris`/model (`predio_alto.glb` 78 KB, `estacao_trem.glb` 96 KB, `arvores_mata.glb` 18 KB) | Flat untextured city-builder aesthetic (Brazilian street/residential style, Portuguese filenames). Not visually superior to our lit-window buildings, viaducts & faceted trees | **SKIP** (sidegrade at best) |
| **`KenneyNL/Starter-Kit-City-Builder`** ([GitHub](https://github.com/KenneyNL/Starter-Kit-City-Builder)) | **MIT** template / **CC0** Kenney models | `.glb` models inside Godot project. **HTTP 200** | Tiny (few dozen KB/model; flat/colormap) | Only 4 small boxy buildings + 2 trees + road tiles; too toy-like for Sunline Rush's dramatic skyline | **SKIP** |
| **`KayKit-Character-Pack-Adventures-1.0`** ([GitHub](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0)) | **CC0-1.0** verified in `LICENSE.txt` | `.gltf` + 76 clips, **HTTP 200** | `~6,500 tris`/char, 1 tex/char | Fantasy medieval theme (Knights/Mages/Rogues) — **wrong genre** & breaks 4 street-runner skins + hoverboard/jetpack rig | **SKIP** |
| **Kenney Packs:** [`train-kit`](https://kenney.nl/assets/train-kit) (100 files), [`city-kit-commercial`](https://kenney.nl/assets/city-kit-commercial) (50 files), [`retro-urban-kit`](https://kenney.nl/assets/retro-urban-kit) (120 files), `mini-characters` (40 chars, v2.0 Nov 2026) | **CC0** (verified via `TMHSDigital` catalog + GameDev.net news) | Zip (`glTF`/`FBX`); **`kenney.nl` returns `HTTP 403` to non-browser `curl`** (browser required!) | Ultra-light (~7 KB median, ~52–166 tris/prop in Nature/Dungeon benchmarks) | Trains are vintage/toy rail stock (no R160 metro match); retro/commercial blocks are ultra-blocky compared to our detailed multi-part facades. Scale varies across kits | **SKIP** (blocked on VM + visual downgrade vs current) |
| **Quaternius Packs:** [`Downtown City MegaKit`](https://quaternius.com/packs/downtowncitymegakit.html) (315 pcs, May 2026), [`Stylized Nature MegaKit`](https://quaternius.com/packs/stylizednaturemegakit.html) (116 pcs), [`Ultimate Modular Men`](https://quaternius.com/packs/ultimatemodularcharacters.html) (11 chars) | **CC0** (free partial tier = ~60–70% of MegaKit; paid `Source` tier has Godot shaders/blend) | **Blocked on VM:** routes via itch.io (browser session required). `.glTF`/`.FBX`/`.OBJ` | **Heavy:** ~`3,600` tris/tree, ~`13,700` tris/base char, **~2 MB/model** (`~20×` Kenney triangle density!) | *Downtown City MegaKit* **does** match NYC/Boston stylized vibes for background buildings — best pack aesthetically if user manually downloads via browser — **but** modular kit requires hand-assembling facades, risking mobile draw-call/VRAM/APK bloat | **Manual future option** (browser download, background buildings only) |
| **OpenGameArt** | Mixed (CC0 & CC-BY) | Search returned **no** matching CC0 `.glb`/`.gltf` subway/city runner packs | N/A | Mostly legacy `.obj`/`.blend` with mixed styles/attribution rules | **SKIP** |
| **Sketchfab / CGTrader "Subway Surfers"** | **NOT CC0** (IP/trademarked fan rips, login gates) | Mixed | N/A | Legal risk + login trap | **REJECT** |

---

## 2. Exact Downloadable URLs (Verified `HTTP 200`, True CC0, No Login)
Only listed in case the user explicitly asks to sprinkle optional background props later:
1. **`KayKit City Builder Bits 1.0`** (`CC0-1.0`, Godot addon, `1.74 MB` GLTF+bin+single atlas):
   - Repo: `https://github.com/KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0`
   - Best candidate files (inside `addons/kaykit_city_builder_bits/Assets/gltf/`): `watertower.gltf`, `bench.gltf`, `dumpster.gltf`, `firehydrant.gltf`, `trafficlight_A.gltf`, `car_taxi.gltf` (+ matching `.bin` + `citybits_texture.png`).
2. **`kayquer/kit-cidade-lowpoly`** (`CC0-1.0`, `<=1,500 tris`, flat-color `.glb`, `11.9 MB` full / ~`300 KB` subset):
   - Repo: `https://github.com/kayquer/kit-cidade-lowpoly`
   - Sample files: `models/residencial/predio_alto.glb` (78 KB), `models/comercial/predio_misto.glb` (88 KB), `models/transporte/estacao_trem.glb` (97 KB).
3. *(Browser-only, NOT VM-fetchable)* **`Quaternius Downtown City MegaKit`** (`CC0` free tier, NYC/Boston modular facades): `https://quaternius.com/packs/downtowncitymegakit.html`.

---

## 3. Why Not Swap Core Assets Right Now
1. **Dynamic skinning & Showroom parity:** `hero_rig.gd` procedurally builds 15+ articulated pivots driven live by `SaveStore.SKINS` (4 color-swapped street runners) and `SaveStore.BOARDS` (3 hoverboards) matching `hud_root.gd`'s 1:1 vector portraits. Swapping to any external rigged `.gltf` breaks that pipeline.
2. **Exact gameplay collision alignment:** `chunk_streamer.gd` aligns inclined ramps (`0.095 m → 3.23 m`), metro roofs (`3.26 m`), roll-under gaps (`1.18 m`), and catenary beams (`7.05 m`) to exact procedural dimensions.
3. **APK & `gl_compatibility` budget:** Keeping **0 KB** of imported 3D meshes keeps the Android APK lean and frame times predictable on OpenGL ES 3.0 mobile GPUs.
4. **Cohesive style:** Mixing flat-color Kenney/kayquer assets with procedural PBR ballast, dot-matrix LED trains, and custom golden-hour lighting creates an immediate "asset-flip" style seam.

*Sources verified on 2026-12-31 via `gh api`, `google_search`, `google:browse`, and `curl -sIL`; measured triangle counts cross-referenced against [`TMHSDigital/Free-Game-Dev-Assets/catalog/3d/README.md`](https://github.com/TMHSDigital/Free-Game-Dev-Assets/blob/main/catalog/3d/README.md).*
