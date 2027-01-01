# Step 2 UI/UX Findings — Sunline Rush (`720x1280` Portrait)

**Status:** `PASSED`

## Deliverables Written
- `tests/build_theme.gd` — programmatically generates and saves **`res://ui/theme.tres`** via `ResourceSaver.save`.
  - Uses `LilitaOne.ttf` for display titles & chunky CTAs, and `Rubik.ttf` variable-font `FontVariation` (`wght` = `600`, `700`, `800` via `TextServerManager.get_primary_interface().name_to_tag("wght")`) so body/metric text never falls back to default Light `300`.
  - Chunky rounded `StyleBoxFlat` styles with `6px–7px` bottom bevel lips collapsing to `2px` on press (`+4px` label push), hard `shadow_size = 0` graphic offset shadows, cream `3px` focus ring, custom circular `HSlider` grabber icons, and rounded `ProgressBar` fills.
  - WCAG-verified palette: Play Green `#22C55E` / `#0B192C` (`7.75:1`), Orange `#FF7A1A` / `#141E36` (`6.35:1`), Gold `#FBBF24` / `#141E36` (`9.92:1`), Cyan `#22D3EE` / `#0B192C` (`9.77:1`), Danger Red `#C82333` / `#FFF5E4` (`5.19:1`), Navy card `#141E36` / Cream `#FFF5E4` (`15.32:1`) & Muted `#A9B8D4` (`8.27:1`).
- `scripts/ui/hud_root.gd` + `scenes/ui/hud_root.tscn` — root `HudRoot` (`Control`, `PRESET_FULL_RECT`, `mouse_filter = MOUSE_FILTER_IGNORE`).
  - Zero external emoji/symbol tofu: TTF `cmap` check caught missing `✕ ◄ ► ↺ ↻ ♫ ★` glyphs in both fonts, so all icons are rendered via an inner `UiIcon` procedural vector `_draw()` control (coin, key, hoverboard, trophy, speaker on/off, gear, play, crew, bolt, pause, home, chevrons, tangent CCW/CW turntable arrows, close X, magnet, jetpack, sneaker, x2 starburst, sun emblem, runner bust swatches, angled board swatches).
  - Juicy press/pop-in Tweens using Godot 4.8 `offset_transform_enabled` + `offset_transform_scale` / `pivot_offset_ratio = Vector2(0.5, 0.5)` so container layouts never fight animations.
  - All 7 screens + Top Resource Bar + floating Toast notification pill implemented and connected to `GameState`, `SaveStore`, and `AudioBus` (with `unconnected == 0`).
  - `DisplayServer.get_display_safe_area()` is guarded behind `OS.has_feature("mobile")` (with `28px` top / `24px` bottom baseline margins) after visual screenshot QA caught desktop X11/Xvfb screen coords pushing bottom UI up by ~230px.

## Verification Summary
1. `godot4 --headless --path /home/antigravity/SunlineRush --script res://tests/build_theme.gd` — exited `0`, `res://ui/theme.tres` loads cleanly with zero errors/warnings on subsequent startup.
2. `verify_ui.gd` (headless `720x1280` `SubViewport`): **298 passed, 0 failed** across all 7 screens (322 button slots checked for connections, bounds, `>=56px` height, `PlayButton >= 340x72`, zero overlaps, safe margins, Showroom 4-runner/3-board tabs, live lane shifting, skin purchase/equip, upgrade + hoverboard pack purchase, mission claim, quality/slider/mute/reset-confirm/cancel, and toast display).
3. `xvfb-run` + `opengl3` visual capture (`720x1280`) inspected across all 8 screens (`01_title.png` .. `08_pause.png`): crisp typography, strong figure-ground contrast, generous unobstructed center 3D windows (Title `y=270..1030`, Track Preview `y=100..1120`, Showroom `y=95..830`), zero clipping, zero tofu.

## Notes
- Untouched outside scope: `scenes/main.tscn`, `scripts/world/*`, `shaders/*`. (During a quick `godot4 --headless --quit` check, transient `WorldBuilder` script errors from parallel in-progress world work were observed; zero errors came from `ui/theme.tres`, `hud_root.gd`, or `hud_root.tscn`.)
- `hud_root.tscn` is ready for integration inside `main.tscn` (`CanvasLayer` or top-level `Control`).
