# Step 2 — Decepticon 3D Polish Pass (`step2_3d_polish.md`)

**Status:** `PASSED`
**Engine:** Godot 4.8-stable (`gl_compatibility`, `720×1280` portrait, Mesa `llvmpipe` OpenGL ES 3.0 verified)

## Defect Fixes Completed

1. **[HIGH #1] Hero Rig Rebuild (`scripts/world/hero_rig.gd`):**
   - **Cap & headphones:** Rebuilt baseball cap with smooth oval crown, separate dark outer sweatband torus (`+0.015 m` radial clearance — zero Z-fighting), custom curved visor brim with accent edge piping, zero front sticker box, and sculpted neck over-ear headphones (half-torus headband + cushioned cups with glowing `accent` rings).
   - **Face & visor:** Replaced dead-stare eyes & flat slit mouth with a sculpted wrap-around sport sunglasses/visor (glossy cobalt-indigo sky-tinted lens `#1A3864` w/ clearcoat + rim sheen + matching `accent` top/bottom frame & temple arms), subtle eyebrows, and warm confident asymmetric smirk.
   - **Jacket, sleeves & backpack:** Built custom lofted oval tapered athletic bomber torso with layered chest color-block yoke, thin accent chest piping, flush recessed center zipper seam, padded stand-up collar & hood, smooth raglan sleeves (zero bulbous shoulder spheres), chamfered rounded-corner backpack with glowing diamond emblem, and contoured shoulder straps tucked cleanly over the shoulder crest (zero chest sliver poke-through).
   - **Stance, hoverboard & animation:** Slim tapered joggers with zero knee-ball overlaps, staggered athletic surf stance planted inside the deck footprint with articulated knee pivots (`TRACK_PREVIEW` forward `~13.5°` crouch w/ `26°` knee bend & flat counter-rotated sneakers), raised `BOARD_BASE_Y = 0.295 m` (always clears railhead `0.218 m` & podium `0.230 m`), integrated beveled side thruster nacelles with metallic intake rings & glowing `energy_rim.gdshader` rear nozzles, and vivid idle animation (`±0.088 m` vertical bob, board roll/pitch sway, breathing, head glance, arm sway).

2. **[HIGH #2] Showroom Coin Arc, Turntable Podium & Coins (`main_world.gd`, `world_builder.gd`, `coin_glint.gdshader`):**
   - Hidden `GoldenCoins` root whenever `current_screen == SHOWROOM` (`visible = false`); visible in `TITLE` and `TRACK_PREVIEW`.
   - Added sleek metallic circular **Showroom Turntable Podium Ring** (`ShowroomPodium`, flush at `Y = 0.230 m` supported down to sleepers, dark slate deck, metallic bevel bezel, glowing cyan ring, rotating inner gold/cyan chevron ticks) shown only in `SHOWROOM` with hero contact shadow lifted cleanly onto podium surface.
   - Refined coin geometry (`Ø 0.39 m` sleek beveled rim + embossed center 4-point star/diamond crest on both faces, shifted `z_start` to `-4.8 m`), rewrote `coin_glint.gdshader` (`#FFD83D`, `METALLIC = 0.56`, warm golden ambient bounce so shaded faces never read muddy brown), and boosted spin rate to `2.8 rad/s` (`3.8 rad/s` in `TRACK_PREVIEW`).

3. **[HIGH #3] Preview vs Equipped Separation (`main_world.gd`):**
   - Added `_sync_hero_equipment(screen)` and `SaveStore.changed` hook: `preview_skin_id`/`preview_board_id` only apply while `current_screen == SHOWROOM`. Exiting Showroom or entering `TITLE` / `TRACK_PREVIEW` / modals strictly reapplies `SaveStore.get_selected_skin()` and `SaveStore.get_selected_board()`. Guarded `_on_preview_skin_changed` / `_on_preview_board_changed` to `SHOWROOM` only.

4. **[HIGH #4] Visible Life & Dust Bounds (`world_builder.gd`):**
   - Boosted moving express train speeds (`far_left_express: 18.0`, `far_right_express: 21.0`) and `CrossTownTrain` (`14.5`, starting `x = -12.0`).
   - Clamped `GoldenDustMotes` (`CPUParticles3D`) strictly below `Y = 4.2 m` (`y = 1.80, extents.y = 1.05, gravity.y = -0.02`, zero stray white sky pixels).
   - Enlarged & swept soaring V-wing birds (`scale 1.22–1.55`, speed `0.82–1.12`).

5. **[HIGH #6 & #7] Catenary Photobomb & Center Sky Wire (`world_builder.gd`):**
   - Removed foreground `18.0` and `-6.0` catenary gantries; started gantries cleanly at `z = -18.0` with compact ceramic insulators flush under the truss.
   - Started longitudinal overhead contact wires at `z = -18.0` and replaced the single dead-center black wire at `X = 0` with twin thinner offset lighter metallic-grey (`#788496`) wires at `X = ±0.34`.

6. **[MED #8] Train LED Marquees, Wipers & Fascia (`texture_factory.gd`, `world_builder.gd`):**
   - Added `TextureFactory.get_train_led_material(route_text, accent_hex)` using a crisp `5×7` dot-matrix bitmap renderer on dark glass (`256×48`) displaying legible **`EXPRESS`**, **`SUNLINE`**, and **`METRO 01`** on forward-facing `QuadMesh` marquees mounted strictly proud of the tilted visor bezel.
   - Anchored twin wiper blades cleanly to dark pivot hubs at windshield bottom edge.
   - Added beveled upper brow fairing cap, red lower corner tail-marker LEDs, ribbed angled cowcatcher bumper skirt, and multi-part coupler knuckle.

7. **[MED #13] Billboards, Faceted Trees, Grounded Viaduct & Sky Exposure (`texture_factory.gd`, `world_builder.gd`, `golden_sky.gdshader`, `main_world.gd`):**
   - Upgraded `TextureFactory.get_graffiti_billboard_material(0..3)` to crisp `512×256` geometric sunburst transit poster art with bold lettering (`SUNLINE EXPRESS`, `SOLAR RUSH`, `METRO LINE 01`, `APEX BOARDS`) mounted in separate beveled metal frame rails on a recessed `QuadMesh`, plus catwalk safety rail and twin angled floodlight arms.
   - Replaced olive spheres on trees with flat-shaded low-poly faceted puff meshes across lush sunlit greens (`#3F7035`, `#5E943D`, `#8FC44F`) with flared bark trunks & branches.
   - Grounded distant elevated viaduct (`z = -88 m`) using darker concrete (`#635E64` / `#777175`), underside shadow soffit, parapet rail, and thicker tapered support piers with hammerhead caps descending to ground (`x = ±5.6, ±13.5, ±26.0`).
   - Darkened right-side foreground cream/sandstone building facade albedo (`#D9B88F` → `#B99771`), terracotta (`#B26A4F`), slate (`#4E5E7A`), cornice (`#C4B198`), toned `golden_sky.gdshader` `haze_glow` (`0.78` → `0.62`), and `tonemap_exposure` (`1.05` → `1.02`).

## Verification Results
- `/home/antigravity/.local/bin/godot4 --headless --path /home/antigravity/SunlineRush --import` → **exit 0, 0 errors, 0 warnings**
- `tests/compile_shaders.gd` → **Compiled 3 shaders, 0 `SHADER ERROR`**
- `--headless --quit-after 12 res://scenes/main.tscn` → **exit 0, 0 `SCRIPT ERROR`, 0 `ERROR:`, 0 `WARNING:`**
- Visual OpenGL ES 3.0 check (`xvfb-run` + Mesa `llvmpipe`, `720×1280`):
  - Full 12-frame capture completed via `tests/capture_frames.gd` + targeted 3-frame re-capture after final HeroRig micro-polish (tinted cobalt visor lens, eliminated chest strap sliver, seamless waist hem).
  - Visually inspected `01`, `02`, `03`, `04`, `04b`, `08`, `09`, `10` confirming every defect resolved cleanly.
