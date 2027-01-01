# Step 2 — 3D Golden-Hour Subway Diorama & Articulated Hero (`step2_3d_world.md`)

**Status:** `PASSED`
**Engine:** Godot 4.8-stable (`gl_compatibility`, `720×1280` portrait, Mesa `llvmpipe` OpenGL verified)

## Files Created / Updated
- `shaders/golden_sky.gdshader` — Tuned twilight-cobalt zenith, luminous mid-band, radiant golden-apricot horizon glow down the `-Z` corridor, dual-layer sunlit drifting clouds, wispy high cirrus, and warm `LIGHT0`-aligned sun disc/halo.
- `scripts/world/world_builder.gd` — Modular static builder (`WorldBuilder`) generating:
  - 3-lane metric corridor (`x = -2.80, 0.0, +2.80`), `1.435 m` gauge, `z = -165..+35` (`200 m`), wide sub-base earth plane, trapezoid gravel ballast bed (`TextureFactory.get_ballast_material()`), and track-center crowns.
  - `MultiMeshInstance3D` chamfered wood sleepers (`0.62 m` pitch, creosote texture) + steel tie-plate clips (`1,932` instances).
  - Split dual-material steel rails (brushed steel railhead `M=0.85, R=0.25` over oxidized rust web/foot `M=0.20, R=0.82` to avoid Compatibility single-scatter blackening) + insulated third-rail shrouds.
  - Raised concrete platforms with beveled coping edges, amber tactile safety strips, retaining walls with pilasters/caps, recessed weathered brick arcade bays, parallel cable conduits, and 6 framed vibrant billboards with floodlight arms.
  - Overhead blue-slate steel catenary gantry arches every `18 m` (underside strictly `Y = 7.05 m`, clear of `z = 10.2` camera) with H-beam masts, diagonal truss bracing, gussets, ceramic insulator stacks, and slim longitudinal contact/messenger wires.
  - Curved-arm platform street lamps with glowing warm amber diffusers (`#FFE4A8`) and soft additive halos.
  - 5 R160-inspired multi-part metro trains (Solar Coral Red, Pacific Teal, Cobalt Express) with painted livery front cowlings, rounded cream roofs (`#F5EFE2`), AC pods, pantographs, recessed tinted windows with warm interior glow strips, sliding door frames, LED route banners, twin emissive headlights (`#FFF2C2`, energy `2.6`), bumpers/couplers, dual bogies with 8 flanged steel wheels, and unshaded soft contact shadow quads (`Y = 0.123 m`, safely above sleepers and below railhead). Includes 2 moving distant express trains + an elevated cross-viaduct commuter train at `z = -88 m` for live motion.
  - 3-layer stylized city skyline (foreground terracotta/sandstone/slate with podiums, setbacks, cornices, water towers, HVAC, and blinking red spire beacons; midground towers; varied far-haze horizon silhouettes spanning `x = -56..+56`).
  - Multi-lobe golden-olive urban trees on upper embankment planters and platform accent boxes.
  - Foreground red/cream diagonal chevron A-frame hazard barriers with yellow caps & pulsing amber beacons (`x = +2.80, z = -7.5` and `x = -2.80, z = -11.2`).
  - 12 spinning, bobbing embossed golden coins with chamfered torus rims & 3D star emblems (`coin_glint.gdshader`) arcing up the center lane (`z = -3.8..-22.0`).
  - 6 soaring flapping V-wing sky birds + soft backlit golden `CPUParticles3D` dust motes.
- `scripts/world/hero_rig.gd` — Articulated `1.72 m` stylized runner (`HeroRig`) with rounded shoulders, tapered jacket with side stripes/zipper/collar/hood, backpack with snug straps & badge, forward-bent articulated arms/forearms/hands, cuffed cargo joggers, chunky sneakers, expressive face/eyes/smile, collar headphones, clean baseball cap, dynamic `apply_skin()` & `apply_board()` (`SaveStore` keys), 3 distinct hoverboard silhouettes (`sunbeam`, `flare`, `prism`) with `energy_rim.gdshader` thrusters + hover cushion + contact shadow quad, idle breathing/bob, lane banking tilt, and turntable yaw support.
- `scripts/world/main_world.gd` & `scenes/main.tscn` — Root scene with `WorldEnvironment` (AgX `1.05/1.22/16.29`, `FOG_MODE_EXPONENTIAL`, `fog_sky_affect = 0.06`, `fog_density = 0.0062`, LDR-safe Glow `1.15/0.38/0.06`), `SunLight` (`(-24°, -38°, 0°)`, `#FFC18D`, `1.85`, 2-split shadows), `FillLight` (`(-20°, 148°, 0°)`, `#A8C6FF`, `0.32`, unshadowed), `Camera3D` (`near=0.20, far=260.0`), `"world_controller"` group + `rotate_showroom(delta_deg)`, `GameState` signal wiring, live `LOW`/`MEDIUM`/`HIGH` quality switching, keyboard + swipe lane shift with `AudioBus.play("whoosh")`, Showroom drag rotation, and safe `res://scenes/ui/hud_root.tscn` mounting inside `CanvasLayer` `UI` (`layer = 10`).
- **Pre-existing typing fix:** `scripts/world/texture_factory.gd:242` changed `abs(...)` to `absi(...)` to clear a Godot 4.8 strict Variant-inference parse error blocking `WorldBuilder` compilation.

## Visual Inspection & Polish Passes
Rendered OpenGL ES 3.0 (`gl_compatibility`) frames under `xvfb-run` + Mesa `llvmpipe` and inspected visually:
1. **Pass 1 → Pass 2:** Fixed reversed arm/forearm `+X` pitch sign so arms pose naturally forward instead of behind the torso; replaced clunky jacket `+` cross & protruding straps with athletic side stripes/snug straps/smile/clean cap; painted train front cowlings in full Red/Teal/Cobalt liveries; deepened sky zenith cobalt contrast (`fog_sky_affect = 0.06`, `fog_density = 0.0062`); raised/thinned overhead wires; softened golden dust motes; thickened embossed coins; added multi-tier far skyline crowns.
2. **Pass 2 → Pass 3:** Cleared train LED banner Z-offset against the tilted visor bezel and tucked hero side hair tufts cleanly beneath the baseball cap rim. Re-verified `v3_title.png` and `v3_showroom.png`.

## Verification Results
- `/home/antigravity/.local/bin/godot4 --headless --path /home/antigravity/SunlineRush --import` → **exit 0, 0 errors, 0 warnings**
- `tests/compile_shaders.gd` → **Compiled 3 shaders, 0 `SHADER ERROR`**
- `--headless --quit-after 10 res://scenes/main.tscn` → **exit 0, 0 `SCRIPT ERROR`, 0 `ERROR:`, 0 `WARNING:`**
- `xvfb-run` OpenGL ES 3.0 render check (`720×1280`) → **Rendered & inspected `TITLE` (A/B motion confirmed), `SHOWROOM` (Sol & Volt/Flare skins/boards confirmed), and `TRACK_PREVIEW` (center & left lane bank confirmed)**
- Logs: `workspace/qa/import_step2.log`, `workspace/qa/shaders_step2.log`, `workspace/qa/smoke_step2.log`
