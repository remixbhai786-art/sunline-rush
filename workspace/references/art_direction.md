# SUNLINE RUSH — Art Direction Bible (`art_direction.md`)

> **Target Engine:** Godot 4.8-stable · `gl_compatibility` (OpenGL ES 3.0 / RGBA8 LDR pipeline)
> **Display Target:** Portrait `720×1280` (`9:16`), `stretch/mode="canvas_items"`, `stretch/aspect="expand"`
> **Creative Pillars:** Sun-drenched golden-hour energy, chunky graphic silhouettes, tactile stylized PBR (zero plastic cubes), instant figure-ground readability. **100% original IP** — inspired by the joyful kinetic energy of sunlit urban rail runners and street-skate cel-modernism without copying any trademarked brands, logos, or characters.

---

## 0. Verified Reference Sources

Every constraint below is anchored to live documentation and real-world engineering measurements verified on 2026-12-31:

| Domain | Verified Fact Used Here | Source |
|---|---|---|
| Track gauge | Standard gauge = `1,435 mm` (`1.435 m`) | [Standard-gauge railway](https://en.wikipedia.org/wiki/Standard-gauge_railway) |
| Metro car proportions | NYC R160: `18.352 m` L × `2.979 m` W × `3.665 m` H (`W:H ≈ 1:1.23`), floor `1.146 m`, 4 double-door sets (`1.27 m` wide) per side | [R160 subway car](https://en.wikipedia.org/wiki/R160_(New_York_City_Subway_car)) |
| Sleeper / tie geometry | Concrete/wood ties: `2.59 m` L × `0.25 m` W × `0.13 m` D; spacing `0.48–0.50 m` (wood) / `0.61 m` (concrete) | [Railroad tie](https://en.wikipedia.org/wiki/Railroad_tie) |
| Golden-hour light temp | Sun near horizon: `~3,500 K` during golden hour, dipping to `~2,000 K` at sunset edge | [Golden hour (photography)](https://en.wikipedia.org/wiki/Golden_hour_(photography)) |
| Measured PBR baselines | Raw aluminum (`#F5F6F6`, M=1.0), stainless steel (`#D6D1CB`, M=1.0), concrete (`#BDBDBD`, R=0.5 raw/dry matte higher), brick (`#8C5746`, R=1.0), fresh asphalt (`#3A3938`, R=0.5), gold (`#FFE496`, M=1.0) | [Physically Based API](https://api.physicallybased.info/v2/materials) |
| Godot 4.8 Compatibility limits | RGBA8 LDR, 24-bit non-reverse-Z depth, **NO** native contact shadows / SSR / SSIL / SDFGI / volumetric fog / particle trails / TAA / FXAA / DoF; **YES** to Glow (simplified), Depth/Height Fog, Tonemapping (AgX/ACES), SSAO, Decals (`8/surface`), ReflectionProbe (`2/mesh`), MSAA 3D | [Godot 4.8 Renderers](https://docs.godotengine.org/en/4.8/tutorials/rendering/renderers.html) |
| Godot 4.8 Compat glow & metals | Compatibility forces `GLOW_BLEND_MODE_SCREEN` and ignores `glow_levels/*`, `glow_normalized`, `glow_strength`, `glow_blend_mode`, `glow_mix`, `glow_map*`. Single-scattering makes high-roughness high-metallic surfaces darken unnaturally | [Environment class](https://docs.godotengine.org/en/4.8/classes/class_environment.html) · [BaseMaterial3D class](https://docs.godotengine.org/en/4.8/classes/class_basematerial3d.html) |
| Mobile UI touch targets | Minimum interactive touch target `48×48 dp` (maps to `≥ 64–72 px` in `720×1280` reference canvas); inset critical HUD inside display cutouts | [Android Accessibility 48dp](https://support.google.com/accessibility/android/answer/7101858?hl=en) · [Android Display Cutouts](https://developer.android.com/develop/ui/views/layout/display-cutout) |
| UI contrast floors | ≥ `4.5:1` for gameplay/body text, ≥ `3.0:1` for large display text & key icons | [XAG 102 Contrast](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/102) |

---

## 1. Color Palette & 60-30-10 Visual Hierarchy

**Anti-Slop Rule:** Never put full-saturation colors on the track bed, ballast, retaining walls, or far skyline. Reserve high saturation (`HSV S ≥ 0.75`) strictly for interactive gameplay objects, trains, runner, coins, hazards, and primary UI CTAs so threats pop within `< 150 ms` of eye contact.

### 1.1 Golden-Hour Sky & Atmosphere
| Role | Hex | sRGB `Color()` | Notes |
|---|---|---|---|
| Sky Zenith | `#2A4F8C` | `(0.165, 0.310, 0.549)` | Deep warm-leaning Rayleigh twilight blue |
| Sky Mid-Band | `#6A78A8` | `(0.416, 0.471, 0.659)` | Cool-lavender transition band (holds saturation) |
| Sky Horizon Haze | `#FFB06B` | `(1.000, 0.690, 0.420)` | Peach-amber Mie scattering glow (match fog!) |
| Horizon Low Apricot | `#FF8C4E` | `(1.000, 0.549, 0.306)` | Thin glowing horizon band behind far towers |
| Sun Disc Core | `#FFF0C2` | `(1.000, 0.941, 0.761)` | Warm golden-white (`sun_angle_max = 18°` soft halo) |
| Sun Key Light (`~3,500 K`) | `#FFC18D` | `(1.000, 0.757, 0.553)` | Verified blackbody hue for golden hour |
| Ground Bounce | `#5E4641` | `(0.369, 0.275, 0.255)` | Warm dusty terracotta bounce in `ProceduralSkyMaterial` |
| Ambient Shadow Fill | `#546896` | `(0.329, 0.408, 0.588)` | Cool cornflower-slate skylight in shadows |

### 1.2 60% Dominant Base — Track Corridor, Ballast & Walls (Low Saturation: `S = 0.10–0.29`)
| Surface | Hex | Notes |
|---|---|---|
| Gravel Ballast Base | `#5E5751` | Warm dark grey-brown; keeps bright coins (`4.07:1` CR) & railheads distinct |
| Gravel Ballast Highlight | `#7A7269` | Procedural noise patch variation across track bed |
| Sunlit Concrete (Walkways/Platforms) | `#8E847A` | Warm sunlit limestone-grey (`L` mid, never chalky `#FFFFFF`) |
| Concrete Curb / Coping | `#A89D91` | Chamfered edge catch-light along track borders |
| Safety Tactile Strip (Platform Edge) | `#D49B2A` | Muted amber-ochre warning line (never neon yellow) |
| Dark Timber / Concrete Sleeper | `#3D3530` | Creosote brown-charcoal (`4.06:1` CR against steel railhead) |
| Railhead (Polished Top Steel) | `#9AA3AD` | Bright warm-cool steel glint (`metallic=0.85, roughness=0.25`) |
| Rail Web & Foot (Oxidized Rust) | `#6E4332` | Matte iron-oxide rust (`metallic=0.20, roughness=0.82`) |
| Side Retaining Wall Concrete | `#7C746D` | Desaturated taupe concrete with vertical pilaster bays |
| Red-Brick Tunnel / Arcade Wall | `#7E4C3E` | Weathered kiln-brick desaturated from measured `#8C5746` |
| Catenary Arch Painted Steel | `#465063` | Muted blue-slate framing; never competes with train liveries |

### 1.3 30% Secondary — Hero Metro Trains & Layered Skyline

**3 Distinct Vibrant Metro Train Liveries** (each pairs a **cream roof `#F5EFE2`**, **dark graphite undercarriage `#262A34`**, **recessed dark tinted windows `#1A2736`**, and **brushed aluminum door frames `#CFD6DE`** so trains read unmistakably against both concrete `#8E847A` and sky zenith `#2A4F8C`, CR = `7.06:1` cream roof vs sky!):

| Livery Name | Primary Body | Accent Stripe | Lower Skirt / Trim | Roof | Undercarriage |
|---|---|---|---|---|---|
| **A. Pacific Teal** (`Coastline`) | `#0D8FA6` | `#FFBE3B` (sun stripe) | `#1B3B52` | `#F5EFE2` | `#262A34` |
| **B. Solar Coral** (`Sunset Express`) | `#D94B38` | `#FFF2D1` (cream ribbon) | `#7D231C` | `#F5EFE2` | `#262A34` |
| **C. Cobalt Express** (`Metro North`) | `#2A5ED4` | `#FF8C24` (tangerine chevron) | `#182B5C` | `#F5EFE2` | `#262A34` |

**Layered City Skyline (Atmospheric Perspective — decreasing contrast & warming toward fog):**
| Depth Layer | Facade Base | Shadow Side | Trim / Cornice | Lit Window Accent |
|---|---|---|---|---|
| **Foreground** (`12–28 m` from track) | `#C87B5B` (terracotta) / `#D9B88F` (sandstone) / `#5E6F8E` (slate glass) | `#4F4B5E` | `#E3D4BF` | `#FFD48A` (sparingly, 15% panes) |
| **Midground** (`32–75 m`) | `#827B8E` / `#9E8382` / `#68738E` | `#57556B` | `#B59E9A` | `#FFCA7A` (low emission `0.35`) |
| **Far Haze Silhouette** (`80–160 m`) | `#B5918D` / `#A88D96` | `#8F7B8A` | None (silhouette only) | None (blends into `#FFB06B` fog) |

### 1.4 10% Focal & Accents — Hero Skins, Hoverboards, Coins, Hazards & UI

**Hero Character Skins (4 Unlockable Original Skins — High contrast vs trains & ballast):**
| # | Skin Name | Hair / Hat / Visor | Jacket / Top | Pants / Shorts | Sneakers | Accent / Prop |
|---|---|---|---|---|---|---|
| 1 | **Sol** *(Default — Street Runner)* | `#1F2430` dark hair + `#FF5E3A` backward snapback & visor | `#FFF5E4` cream track jacket w/ `#FF5E3A` raglan sleeves | `#233B6B` cobalt cargo joggers | `#FFFFFF` + `#22C55E` neon sole | `#00D4FF` over-ear headphones |
| 2 | **Kira** *(Neon Skater)* | `#FF2E88` magenta bob + `#141E36` goggles | `#FFE033` solar yellow cropped bomber | `#1D273B` charcoal tech-shorts + leggings | `#FF2E88` + `#FFF5E4` | `#00F0FF` wrist tape & bag |
| 3 | **Milo** *(Transit Tech)* | `#261C18` fade + `#22C55E` safety-mint beanie | `#18A979` mint-teal utility vest over `#1E2633` hoodie | `#D9B382` khaki cargos | `#FF7A1A` + `#1E2633` | `#FFD02E` carabiner & tape |
| 4 | **Vex** *(Golden Ace)* | `#F5F2EB` platinum streak + `#FFD02E` visor shades | `#221F3B` royal plum-indigo varsity w/ `#FFD02E` sleeves | `#181A24` obsidian tapered joggers | `#FFD02E` + `#FFF5E4` | `#FF7A1A` holographic scarf |

**Hoverboards (3 Distinct Unlockable Boards):**
| # | Board Name | Deck Base | Grip / Graphic Stripe | Thruster / Underglow | Silhouette Role |
|---|---|---|---|---|---|
| 1 | **Sunboard Classic** | `#FF7A1A` (sunset orange) | `#FFF5E4` sunburst chevron + `#141E36` grip | `#00E5FF` twin rear jets | Rounded twin-tip street cruiser |
| 2 | **Vortex Wing** | `#0D8FA6` (pacific teal) | `#FFE033` twin racing stripes + `#1B2838` grip | `#FF2E88` angled wingtip glow | Swept delta-wing hydro skimmer |
| 3 | **Apex Gold** | `#F59E0B` (anodized gold) | `#1A1E2E` carbon center + `#FFF5E4` pinstripe | `#22C55E` pulse strip + amber plasma | Twin-rail racing rocket deck |

**Gameplay Pickups & Hazards:**
- **Coin Gold:** Core `#FFD02E` · Inner Rim `#FFF099` · Shadow Groove `#C77A06` (`metallic = 0.90, roughness = 0.22`, subtle warm self-glow `0.25`; CR vs ballast = `4.07:1`).
- **Hazard Barriers (High-Visibility Striped):** `#E83838` signal red alternating with `#FFF5E4` cream chevrons (`CR = 3.85:1`, reinforced by shape + dark steel A-frame legs `#2B303A` + amber top beacon `#FFAE19`).
- **Speed Boost / Ramp Arrow:** `#00E5FF` electric cyan on `#14233C` dark pad.

**UI Brand & Button Palette (WCAG Verified Contrast):**
| Element | Fill Color | Bottom Bevel Lip | Text / Icon Color | Verified CR |
|---|---|---|---|---|
| **Primary CTA — `PLAY` Green** | `#22C55E` | `#15803D` | `#0B192C` deep ink *(or `#FFFFFF` ONLY on `#15803D` face)* | **7.75:1** *(vs `#0B192C`)* |
| **Secondary CTA — Shop/Action Orange** | `#FF7A1A` | `#B84304` | `#141E36` deep ink *(or `#FFFFFF` ONLY on `#C2410C`)* | **6.35:1** *(vs `#141E36`)* |
| **Premium / Unlock — Gold** | `#FBBF24` | `#B45309` | `#141E36` deep ink | **9.92:1** |
| **Selected / Equip — Cyan** | `#22D3EE` | `#0E7490` | `#0B192C` deep ink | **9.77:1** |
| **Dark Modal Card Base** | `#141E36` *(94% alpha)* | `#0B1222` (outer border `#2A3B63`) | `#FFF5E4` primary cream | **15.32:1** |
| **Card Muted Label / Subtitle** | on `#141E36` | — | `#A9B8D4` slate-blue | **8.27:1** |
| **HUD Pill Background** | `#111A2E` *(82% alpha)* | `#2B3E68` (2px rim) | `#FFF5E4` digits | **16.05:1** |

> **Never** pair white text directly on `#22C55E` (only `2.28:1` CR!) or `#FBBF24`! Either use dark navy ink `#0B192C` / `#141E36`, or darken the fill face to `#15803D` (`5.02:1`) / `#C2410C` (`5.18:1`) with a `2–3 px` dark outline on bold display titles.

---

## 2. Camera Framing & Real-World Metric Proportions

Godot `Camera3D` defaults to `keep_aspect = KEEP_HEIGHT`, meaning `fov` is **vertical FOV (`vFOV`)**. On `720×1280` portrait (`aspect = 0.5625`), horizontal FOV is tightly compressed:
$$\text{hFOV} = 2 \arctan\!\big(\tan(\tfrac{\text{vFOV}}{2}) \times 0.5625\big)$$

### 2.1 Camera Presets (Portrait `720×1280`, `near = 0.20`, `far = 260.0`)
| State | `vFOV` | Derived `hFOV` | Position `(X, Y, Z)` relative to Runner `(0,0,0)` | Look-At Target | Pitch | Horizon (% from Top) | Framing Intent |
|---|---|---|---|---|---|---|---|
| **Title Hero** | `56°` | `33.3°` | `(1.85, 1.95, 5.20)` | `(0.00, 1.55, -2.50)` | `-2.9°` | `~44.8%` | Low heroic 3/4 view; runner ≈ `28–30%` frame height in lower-center; sky zenith clean above for title emblem; angled trains frame left/right |
| **Track Launch / Ready** | `70°` | `43.0°` | `(px * 0.48, 4.95, 10.20)` | `(px * 0.30, 1.35, -14.00)` | `-8.5°` | `~37.9%` | All 3 lanes (`8.40 m` corridor) visible right at `z = 0` (`W@11.3m = 8.93 m`); runner feet sit at `~75%` from top (safe above bottom thumb zone) |
| **Showroom (Characters / Boards)** | `44°` | `25.6°` | `(0.85, 1.55, 4.80)` | `(0.00, 0.92, 0.00)` | `-7.4°` | `~33.3%` | Telephoto-flattering zero-distortion turntable; `1.72 m` hero fills `~42%` of frame height inside `18%–62%` top window above bottom selector deck |

- **24-bit Depth Precision Guard (Compatibility):** Compatibility lacks reverse-Z (`24-bit` standard Z-buffer). **Do NOT** set `near < 0.15` or `far > 320` or sleepers, rail clips, and contact-shadow quads will Z-fight at distance.

### 2.2 Metric Track, Train & Clearance Dimensions (`1 unit = 1 meter`, `-Z` forward)
| Asset / Metric | Dimension | Real-World Basis & Gameplay Margin |
|---|---|---|
| **Active Lanes** | 3 lanes centered at `X = -2.80, 0.00, +2.80` (`2.80 m` spacing) | Total active corridor width = `8.40 m`; platforms start at `|X| = 4.60 m` |
| **Rail Gauge** | `1.435 m` (`±0.7175 m` from lane center) | Exact real-world standard gauge |
| **Rail Profile** | `0.16 m` tall (`0.08 m` foot, `0.03 m` web, `0.065 m` railhead top at `Y = 0.21 m`) | Distinct polished head vs rusted web/foot |
| **Railroad Ties (Sleepers)** | `2.25 m` L × `0.24 m` W × `0.10 m` D, spaced every `0.62 m` | Scaled cleanly from real `2.59×0.25×0.13 m` @ `0.61 m` concrete tie spacing |
| **Ballast Bed** | Top surface `Y = 0.05 m`, sloped shoulder `±4.55 m` wide | Sunken below railhead (`0.16 m` step) for crisp cast shadows |
| **Metro Train Car (Stylized R160)** | `2.40 m` W × `3.05 m` H × `14.50 m` L (roof top `Y = 3.26 m` incl. rails) | `W:H = 1:1.27` (matches real R160 `1:1.23`); rail overhang `0.48 m`/side; length compacted for arcade sightlines |
| **Inter-Train Lateral Clearance** | `0.40 m` clear gap (`2.80 - 2.40`) | Clean daylight sliver prevents adjacent train roofs visually merging |
| **Hero Character Height** | `1.72 m` standing (head `0.26 m`, shoulders `0.44 m`, width `0.50 m`) | Fits inside `1.435 m` rail gauge & reads crisp against `3.05 m` train cars |
| **Low Barrier / Hurdle** | `2.15 m` W × `1.05 m` H (clear gap below `0.45 m` for roll-under variant) | Clear jump clearance over `1.05 m`; roll-under bar sits `1.20–1.55 m` |
| **Catenary Cross-Beam Underside** | `Y = 7.05 m` (masts at `|X| = 4.95 m`) | Allows `0.78+ m` headroom above rooftop jump apex (`3.26 + 1.72 + 1.29 = 6.27 m`) |
| **Tunnel / Overpass Portal** | `10.2 m` clear inner span, `7.20 m` arch crown | Wide enough to frame all 3 lanes + curb walkways with zero camera clip |
| **Sidewalk Platform Height** | `Y = 1.05 m` (matches metro floor `1.146 m`!) | Iconic station framing flanking the 3-lane track trench |

---

## 3. Lighting & Atmosphere for Godot 4.8 (`gl_compatibility`)

### 3.1 Exact Renderer Rules
- **Supported & Use:** `DirectionalLight3D` (`2048×2048` shadow atlas, already in `project.godot`), `ProceduralSkyMaterial`, `FOG_MODE_EXPONENTIAL`, `TONE_MAPPER_AGX`, simplified `Glow`, `Adjustments` (saturation/contrast), `Decal` (contact shadows), `ReflectionProbe` (`1` box probe centered on player corridor), `MultiMeshInstance3D` (sleepers/rails/windows/trees).
- **Disabled / Do NOT Rely On:** `VolumetricFog`, `SDFGI`, `VoxelGI`, `SSIL`, `SSR`, `PCSS`, `Light projector textures`, native `Contact Shadows` (`Forward+` only), `Particle trails`, `glow_levels/*`, `glow_blend_mode`, `glow_strength`, `glow_mix`.

### 3.2 Sun & Sky Rig
- **Key `DirectionalLight3D` (`Sun`):**
  - Rotation: `(-24°, -38°, 0°)` — **low golden-hour 3/4 cross-light** (`24°` elevation casts dramatic long diagonal shadows across ballast/sleepers and gives crisp warm-lit vs cool-shadow planes on every train & building without burying track hazards in flat backlight!).
  - Color: `#FFC18D` (`3,500 K` verified golden hour).
  - Energy: `1.85` (tuned for AgX exposure `1.05`; verify no clipped cream roofs).
  - Shadows: `shadow_enabled = true`, `directional_shadow_mode = SHADOW_ORTHOGONAL` *(or `PARALLEL_2_SPLITS`)*, `directional_shadow_max_distance = 75.0`, `shadow_bias = 0.04`, `shadow_normal_bias = 1.2`, `directional_shadow_fade_start = 0.8`.
- **Optional Rim Backlight (NO shadows!):** Cheap unshadowed `DirectionalLight3D` (`shadow_enabled = false`, rotation `(-18°, 148°, 0°)`, color `#FFE3A3`, energy `0.32`) to give crisp backlit golden edge separation on the runner & train roofs.
- **`WorldEnvironment` Sky (`ProceduralSkyMaterial`):**
  - `sky_top_color = #2A4F8C`, `sky_horizon_color = #FFB06B`, `sky_curve = 0.14`
  - `ground_bottom_color = #3A2E2E`, `ground_horizon_color = #B57B5D`, `ground_curve = 0.08`
  - `sun_angle_max = 18.0`, `sun_curve = 0.08`
  - `ambient_light_source = AMBIENT_SOURCE_SKY`, `ambient_light_sky_contribution = 0.78`, `ambient_light_color = #546896`, `ambient_light_energy = 0.72` (lifts shadows into cool slate-blue instead of muddy black!).

### 3.3 Exponential Fog, Tonemapping & Restrained Glow
- **Fog (`FOG_MODE_EXPONENTIAL`):**
  - `fog_enabled = true`
  - `fog_light_color = #FFA966` (matched directly to horizon amber `#FFB06B` slightly softened for atmospheric haze)
  - `fog_light_energy = 0.90`
  - `fog_density = 0.0082` *(check at `120 m` far skyline: `1 - e^(-0.0082×120) ≈ 63%` haze blend — far towers melt smoothly into sunset while `0–45 m` gameplay lanes stay razor-sharp!)*
  - `fog_sun_scatter = 0.35`, `fog_sky_affect = 0.25` *(keep sky zenith crisp blue, don't wash sky out)*
- **Tonemap:**
  - `tonemap_mode = TONE_MAPPER_AGX` *(4.8 docs: preserves vivid hue integrity on bright oranges/yellows/greens instead of turning neon hues chalky white!)*
  - `tonemap_exposure = 1.05`, `tonemap_agx_contrast = 1.22`, `tonemap_agx_white = 16.29`
  - `adjustment_enabled = true`, `adjustment_contrast = 1.06`, `adjustment_saturation = 1.12`
- **Restrained Compatibility Glow (LDR-safe):**
  - `glow_enabled = true`
  - `glow_hdr_threshold = 1.15` *(only true emissive headlights, coins, neon strips & sun disc bloom — never white clothing or concrete!)*
  - `glow_intensity = 0.38`, `glow_bloom = 0.06`
  - *(Do NOT configure `glow_levels/*`, `glow_blend_mode`, or `glow_strength` — Compatibility ignores them and always uses screen blend.)*

### 3.4 Grounding Contact Shadow Trick (`gl_compatibility` Mandatory)
Because Godot 4.8 Compatibility has **no native contact shadows** and dynamic shadow maps soften/detach under hovering boards or feet:
- **Runner & Hoverboard:** Attach a flat radial-gradient soft multiply/alpha quad (`1.15 × 1.15 m`, `Y = ground_y + 0.025`, `render_priority = 1`, `shading_mode = UNSHADED`, `alpha = 0.42` dark indigo `#151B2E` fading to `0` at edge). Scale up & fade alpha smoothly with jump height `h` (`scale = 1.0 + h * 0.25`, `alpha = clamp(0.42 - h * 0.14, 0.10, 0.42)`) — gives crisp spatial landing readability!
- **Metro Trains & Barriers:** Bake a dark soft-ellipse contact-shadow strip quad (`2.85 × 15.2 m` under each car at `Y = 0.075 m`, **strictly `≥ 0.02 m` above ballast** to prevent 24-bit Z-fighting!). Alternatively use a `Decal` node (supported up to `8/surface` in Compatibility) for sloped ramps.

---

## 4. Procedural PBR Material Spec (Zero Plastic Cubes)

> **Godot 4.8 Single-Scattering Rule:** Compatibility skips metallic multiscattering, so **never** combine `metallic > 0.7` with `roughness > 0.6` (it renders unnaturally black!). Split metal into **bare/polished steel** vs **dielectric oxide/rust**!
> **No External Bloat Needed:** Generate seamless `256×256`–`512×512` procedural `NoiseTexture2D` (`FastNoiseLite`, `seamless = true`) for `albedo_texture` grit, `roughness_texture`, and `as_normal_map = true` (`bump_strength = 1.2–3.5`)!

| Material | `metallic` | `roughness` | Extra PBR Features | Procedural Texture / Detail Recipe |
|---|---|---|---|---|
| **Steel Railhead** | `0.85` | `0.25` | `specular = 0.70`, `rim_enabled = true` (`0.15`) | Anisotropic lengthwise brushed-streak `NoiseTexture2D` (`scale` stretched 1:8 along rail) subtle roughness jitter `0.20–0.32` |
| **Oxidized Rail Web/Foot** | `0.20` | `0.82` | Dielectric rust layer (avoids single-scatter blacking) | Patchy rust albedo `#6E4332` ↔ `#4F3830` with `bump_strength = 2.0` |
| **Gravel Ballast** | `0.00` | `0.92` | `normal_enabled = true`, `ao_enabled = true` | High-frequency Voronoi/Cellular `FastNoiseLite` (`type = TYPE_CELLULAR`) seamless `512×512` normal map (`bump_strength = 3.2`) + multi-tone `#5E5751`–`#7A7269` grit |
| **Creosote / Concrete Tie** | `0.00` | `0.88` | Subtle `normal_enabled = true` | Elongated wood-grain/pitted concrete `NoiseTexture2D` (`bump_strength = 1.6`) |
| **Sunlit Concrete (Platforms/Curbs)** | `0.00` | `0.84` | Expansion-joint grooves in albedo+normal | Subtle blotchy aggregate noise + painted dark joints every `2.0 m` + edge grime strip near track |
| **Painted Train Aluminum** | `0.28` | `0.35` | `clearcoat_enabled = true`, `clearcoat = 0.65`, `clearcoat_roughness = 0.14` | Satin-gloss enameled transit livery! Corrugated lower-panel horizontal normal ridges + subtle metallic sheen |
| **Train Cream Roof** | `0.05` | `0.62` | Matte-satin weathering | Slight center dust streak (`#E5DDD0`) so bright rooftops don't bloom |
| **Train Tinted Windows** | `0.10` | `0.08` | `clearcoat = 0.80`, subtle sky reflection via `ReflectionProbe` | Dark indigo glass `#1A2736` catching golden horizon streaks |
| **Brick Arcade Wall** | `0.00` | `0.93` | Mortar recession normal map | Procedural running-bond brick `ImageTexture` + mortar `#A1988E` (`bump_strength = 2.6`) |
| **Emissive Headlights / Windows** | `0.00` | `0.15` | `emission_enabled = true` | Train headlights: `#FFF2C2`, `emission_energy_multiplier = 2.6` (triggers subtle glow!). Distant building warm panes: `#FFD48A`, energy `0.65–1.10`. Lamps: `#FFE4A3`, energy `2.0` |
| **Runner Fabric / Jacket** | `0.00` | `0.78` | `rim_enabled = true` (`rim = 0.35, rim_tint = 0.5`) | Matte cotton/nylon look with crisp golden silhouette rim! |
| **Runner Sneakers / Vinyl** | `0.00` | `0.36` | `clearcoat = 0.35` | Clean material contrast against matte pants (`0.84`) |
| **Gold Coins** | `0.90` | `0.22` | `emission_enabled = true`, `#FFB800`, energy `0.28` | Embossed star/sunline ring normal detail on front & back faces |

---

## 5. Stylized Mobile UI Spec (`720×1280` Portrait)

> **Design Language:** Chunky arcade street-transit cards — crisp dark navy cards with cream display text, candy-bright beveled action buttons with a solid bottom 3D lip (`no muddy drop-blur blobs!`), zero thin wireframes.

### 5.1 Typography Hierarchy (Bold Geometric Rounded Sans)
Use **clean, open-license bold fonts** bundled locally in `res://assets/fonts/` (e.g., `Fredoka`, `Rubik Black/Bold`, `Nunito ExtraBold`, or `Outfit ExtraBold` — fallback gracefully if Godot built-in font is used during blockout, never skinny serif!):
| Token | Role | Size (`720×1280`) | Weight | Outline / Shadow |
|---|---|---|---|---|
| `DISPLAY_XL` | `SUNLINE RUSH` title emblem | `64–74 px` *(skewed `-4°` slight italic energy)* | ExtraBold/Black | `5 px` `#0B1222` outline + `4 px` hard Y shadow `#0B1222` |
| `HEADING_LG` | Modal headers (`SHOP`, `MISSIONS`, `SETTINGS`) | `34–38 px` uppercase | Black | `2 px` `#0B1222` outline |
| `BTN_PRIMARY` | `PLAY`, `BUY`, `EQUIP` | `28–32 px` uppercase | ExtraBold | Subtle `2 px` hard bottom lip offset (`#0B192C` or tint shadow) |
| `HUD_METRIC` | Score / Coins / Multiplier | `24–28 px` tabular digits | ExtraBold | `2 px` `#0B1222` outline |
| `BODY_MD` | Card names, upgrade titles, mission lines | `20–22 px` | Bold | None (clean high contrast `#FFF5E4` on `#141E36`) |
| `META_SM` | Badges, locked labels, tiny sub-captions | `15–16 px` minimum *(never `< 14 px`!)* | SemiBold | `#A9B8D4` on `#141E36` (`8.27:1` CR) |

### 5.2 Chunky Beveled Button Anatomy (`StyleBoxFlat`)
- **Normal State:**
  - `corner_radius = 18 px` (pill `PLAY` CTA: `26 px`)
  - `border_width_left/top/right = 2 px` (`#FFFFFF` at 30% alpha inner sheen or `#0B1222` ink outline)
  - **`border_width_bottom = 6 px`** in darker **Bevel Lip** shade (e.g., `#15803D` under `#22C55E` face; `#B84304` under `#FF7A1A`; `#B45309` under `#FBBF24`)
  - `content_margin_top = 12 px`, `content_margin_bottom = 18 px` (offsets label slightly up to center on the raised face!)
  - Hard drop shadow: `shadow_color = Color(0.04, 0.07, 0.14, 0.45)`, `shadow_size = 0`, `shadow_offset = Vector2(0, 4)`
- **Hover / Focus State (Gamepad & Desktop Parity):**
  - Distinct **bright cream outer border ring** (`3 px` `#FFF5E4`), `scale = Vector2(1.04, 1.04)` via `offset_transform_scale` (so `Container`s never jitter!), subtle lighten `+8%`. Never rely on color alone for focus!
- **Pressed State:**
  - **`border_width_bottom = 2 px`** (collapses the 3D lip!), `content_margin_top = 16 px`, `content_margin_bottom = 14 px` (text physically pushes down `4 px`!), `scale = Vector2(0.96, 0.96)`.
- **Touch Target Minimum:** Every tappable button/icon ≥ **`72×72 px`** in `720×1280` canvas (`~50+ dp` comfortably beating Android's `48 dp` minimum!).

### 5.3 Screen Layout & Safe Zones (`720×1280`)
- **Safe Area Margins:** Wrap critical HUD in a full-rect `MarginContainer` reacting to `DisplayServer.get_display_safe_area()` on mobile (`size_changed`), plus baseline breathing pad: `top ≥ 40 px`, `bottom ≥ 36 px`, `left/right ≥ 24 px`.
- **Top HUD Bar (Height `56–64 px`):** Dark translucent pills (`#111A2E` @ 82% alpha, `border_width = 2 px` `#2B3E68`, `corner_radius = 28 px`):
  - Left: **Coin Pill** (gold embossed disc icon + tabular count)
  - Center/Next: **Gems / Keys Pill** (cyan diamond icon + count)
  - Right: **Settings / Pause Icon Button** (`56×56 px` visual pill with `≥ 72 px` hit area)
- **Title Screen Overlay:**
  - `y = 6–23%`: Clean **SUNLINE RUSH** emblem + compact ribbon tagline (zero clutter over horizon buildings!)
  - `y = 24–68%`: **UNOBSTRUCTED 3D HERO DIORAMA** (sky, trains, animated runner, drifting sun motes)
  - `y = 70–84%`: Primary **`PLAY`** wide beveled green pill (`280×86 px`)
  - `y = 85–95%`: 4-icon bottom utility bar (`HEROES`, `BOARDS`, `UPGRADES`, `MISSIONS`) — equal-width rounded cards with crisp icons + `15 px` short uppercase labels
- **Modal Backdrop & Sheets:**
  - Dim backdrop: `#0A1020` @ `58%` alpha (blocks clicks behind modal via `mouse_filter = STOP`; disables background `focus_behavior_recursive` + `mouse_behavior_recursive` per Godot 4.8 pattern).
  - Sheet Card: `corner_radius = 28 px`, `#141E36` @ `94%`, `border_width_all = 3 px` `#2A3B63`, `border_width_bottom = 8 px` `#0B1222`, inner pad `22 px`, clear top-right circular `X` close button (`56 px` red-coral `#E83838` w/ `#FFF5E4` icon).
  - Showroom drawer docks to bottom `36%` (`y = 64–96%`) so the live 3D rotating hero sits cleanly unobscured in `y = 14–62%`!

---

## 6. Anti-Box Multi-Part Silhouette Checklist

**`detector_qa` Gate:** Reject any foreground/hero asset built as a bare untextured cube/cylinder/sphere! Every item below requires its distinct sub-parts and beveled/tapered breaks in silhouette:

| Asset | Required Multi-Part Geometry |
|---|---|
| **Metro Train Car** *(never a colored brick!)* | 1) Tapered beveled **aerodynamic front cab** with recessed dark windshield + dual wipers + amber LED destination banner (`SUNLINE`) + twin warm emissive headlights + red tail markers + cowcatcher skirt/bumper; 2) **Lower corrugated skirt** + recessed steel **bogies** (4 wheels per truck, axle bar, side springs) + front coupler hook; 3) **Indented dark tinted window band** separated by **4 pairs of double sliding doors** (aluminum seam frames, window panes, vertical grab bar strip); 4) **Curved/beveled cream roof** (`#F5EFE2`) with 2–3 raised **AC chiller pods**, vent louver slats, and folded pantograph bar. |
| **Catenary Arch / Gantry** | 1) Twin concrete **pedestal plinths** + steel bolted baseplates; 2) Tapered **H-beam/lattice vertical masts** with diagonal cross-bracing struts; 3) Corner **triangular gusset brackets**; 4) Overhead horizontal **truss cross-beam** (`Y = 7.05 m`) with hanging **ceramic insulator discs** + registration arms + sagged thin contact wire high overhead. |
| **Track Assembly (Rails & Ties)** | 1) **Ballast trapezoid bed** with sloped gravel shoulders (never a flat rectangle!); 2) Individual beveled **sleepers/ties** spaced every `0.62 m`; 3) Metallic **tie plates + rail clip fasteners** at rail intersections; 4) **Profiled rail** (distinct wide foot + thin rusted web + rounded shiny steel railhead); 5) Optional low amber-insulated **third-rail shroud** along outer curb edge. |
| **Trackside Lamp Post** | 1) Stepped octagonal/chamfered **base plinth**; 2) Tapered fluted **pole shaft** with mid-collar ring; 3) Graceful **curved gooseneck / angled cantilever arm**; 4) **Hooded luminaire head** (dark metal cap + recessed emissive warm diffuser `#FFE4A3` + subtle additive cone glow sprite). |
| **Skyline Buildings** | 1) **Ground podium / storefront awning** with dark colonnade base; 2) **Stepped setback main tower** (at least 2 silhouette tiers); 3) **Vertical pilasters / recessed window bays** (alternating lit/unlit window shader or grid atlas); 4) **Cornice / parapet crown** + rooftop props (**water tower on stilts**, **HVAC boxes**, **radio spire with tiny blinking red beacon**). |
| **Trackside Billboards & Signage** | 1) Twin **H-beam steel stanchions** + cross-bracing; 2) Cantilevered **maintenance catwalk** w/ thin safety rail; 3) **Beveled dark outer frame** surrounding graphic panel; 4) **2–3 angled overhead floodlight arms**; 5) **Original crisp vector artwork** (e.g., `SUNLINE TRANSIT`, `SOLAR FIZZ`, `BEAT WAVE FM`, `APEX BOARDS` — zero copyrighted logos!). |
| **Urban Trees** | 1) **Flared root base** + tapered slightly bent **bark trunk**; 2) `2–3` diverging **primary branch limbs**; 3) **Clustered multi-lobe low-poly/faceted canopy** (`5–7` overlapping irregular puffs in 2–3 sunlit golden-olive greens: `#4B7A3B` shadow, `#6D9C42` mid, `#A7C957` sun-kissed crown — **never a single lollipop sphere!**). |
| **Runner Character (`1.72 m`)** | 1) Stylized **head** + sculpted **hair tuft / cap with curved brim** + **over-ear headphones** / visor prop; 2) **Neck** + tapered **torso jacket** with **distinct collar, center zipper strip, waist hem**, and **angled crossbody messenger sling/backpack**; 3) Articulated **shoulders, upper/lower arms, cuffs, hands**; 4) **Pelvis, upper/lower legs, cuffed ankles**; 5) **Chunky stylized high-top sneakers** (upper shoe + toe cap + **contrasting thick colored sole** + lace bar). Idle breathing + dynamic lean/arm-swing pose! |
| **Hoverboards (3 Unique)** | Beveled rounded/tapered **deck slab** (not a rectangle!) with upturned **kicktail**, recessed **grip-tape top pad**, **2–4 underside side stabilizer fins**, **twin sculpted rear thruster nacelles**, and **emissive plasma/underglow strip** tuned per board livery. |
| **Hazard Barriers** | Angled steel **A-frame sawhorse legs** with crossbars & rubber feet + thick **red/cream diagonal chevron board** + recessed reflector tabs + **twin rounded amber warning beacons** on top rail. |
| **Collectible Coins** | Thick **chamfered octagonal/24-seg cylinder disc** (`Ø 0.56 m`) with **raised outer rim bevel** and **recessed inner star/sunline emblem** on both faces (tilted slightly with bob + spin animation). |
