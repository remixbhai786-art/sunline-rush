# Liquid Glass UI & Motion Upgrade (`glass_ui_upgrade.md`)

**Status:** `COMPLETE` (compile-checked, smoke-tested, and visually previewed in OpenGL ES 3.0)

## Owned Files Updated
- `shaders/liquid_glass.gdshader` — Godot 4.8 `gl_compatibility`-safe Liquid Glass `canvas_item` shader (18 uniforms, 9-tap ring frosted blur with 1-tap `LOW` fallback, bevel refraction, 2-tap bevel-only chroma hint, hairline top-left sunlit ice specular rim + tinted bounce edge, GLES3-safe `dd*dd` diagonal sheen sweep, `parent_alpha` fade preservation, zero `discard`).
- `tests/build_theme.gd` & regenerated `res://ui/theme.tres` — replaced heavy flat dark-navy cartoon bevels with modern obsidian-violet frost palette (`#16132B`), full-capsule `999px` pill CTAs, luminous specular rims, diffused drop shadows, and 4x supersampled SDF slider knobs.
- `scripts/ui/hud_root.gd` — complete HUD overhaul with single shared `BackBufferCopy(COPY_MODE_VIEWPORT)`, container-safe `GlassPanel` wrapper, `CapsuleSheen` pure-`_draw()` gloss sweeps, TweenFX-inspired anti-drift motion engine (`offset_transform_*`), live `LOW/MED/HIGH` glass quality scaling, soft audio feedback, and all 8 screens.
- *(Untouched: `scenes/ui/hud_root.tscn` already configures `HudRoot` as `PRESET_FULL_RECT` with `mouse_filter = 2`.)*

## Aesthetic Modern Palette (WCAG Verified vs Golden-Hour 3D Scene)
- **Glass Frost:** `#16132B` (`@ 0.72–0.74` modals/drawer, `@ 0.62` HUD pills, `@ 0.58` dock shell) with Ice `#F8FAFC` (**5.31–14.47:1** CR) and Mist `#D8E0EE`.
- **Primary `PLAY` / `PLAY AGAIN` / `RESUME`:** Electric Aqua-Mint `#2EE6B8` w/ Obsidian `#0B1924` (**11.14:1**).
- **Secondary (`GEAR`, `CREW` on Game Over, `SETTINGS` on Pause):** Coral-Peach `#FF8E72` w/ Deep Plum `#1A1024` (**8.19:1**).
- **Rewards / Upgrades / `GOALS` / `RESTART`:** Champagne Gold `#F7CB56` w/ Deep Plum `#1A1328` (**11.67:1**).
- **`REVIVE (1 KEY)`:** Iris-Violet `#5D4BE6` w/ Ice `#F8FAFC` (**5.55:1**).
- **Danger / Reset / Close `X`:** Coral-Rose `#C93B4E` w/ Warm Ice `#FFF8F5` (**4.74:1**).
- **Equipped / Maxed / Claimed:** Opaque deep-mint `#133A36` w/ `#5EEAD4` border & ink (**8.42:1**).
- **Disabled:** Opaque slate-violet `#2D2A42` w/ `#9EA6BE` ink (**5.69:1**).

## Screens Implemented (Zero `< LEFT` / `RIGHT >`, Zero `"TRACK PREVIEW"`)
1. **`TITLE`**: Frosted top resource pills (Coins, Keys, Hoverboards, Best, Mute, Settings), floating luminous `SUNLINE RUSH` aurora crest + glass-wing ribbons, glowing `999px` Aqua-Mint `PLAY` pill with capsule sheen & breathing pulse, frosted 3-tile dock (`CREW`, `GEAR`, `GOALS` w/ coral-rose claimable badge).
2. **`SHOWROOM`**: Unobstructed top 64% live 3D turntable, floating glass `↺/↻` pills, frosted bottom drawer (`RUNNERS | BOARDS | BACK`), staggered `24px` sub-cards with 1:1 `SaveStore.SKINS` vector portraits, working `BUY / EQUIP / EQUIPPED` capsule CTA.
3. **`PLAYING`** *(also maps legacy `Screen.TRACK_PREVIEW`)*: Minimal top glass HUD (Pause, Score + `xN` multiplier + distance, popping Coins pill), left-edge active Power-Up timer pills (Magnet, Jetpack, Sneakers, 2x Score, Shield) with urgent pulse `< 2.5s`, bottom-right Hoverboard activation glass pill, subtle 2.5s fading swipe-only hint (`SWIPE TO MOVE · JUMP · ROLL`), and floating `NEAR MISS +25` / `COMBO xN` popups.
4. **`GAME_OVER`**: Frosted summary card with `NEW BEST!` badge, reason subtitle, hero score, 3-stat strip (Coins, Distance, Near Miss / Best), conditional `REVIVE (1 KEY)` iris-violet pill, glowing `PLAY AGAIN` aqua-mint pill, `HOME` / `CREW` pills.
5. **`UPGRADES`**: Frosted modal with header coin pill, staggered Magnet/Jetpack/Sneakers/Score X2 rows w/ capsule level pips, Hoverboard pack quick-buy.
6. **`MISSIONS`**: Frosted modal with header coin pill, 3-stat strip, consistent `"%d / %d"` slash spacing across all progress bars and toasts, pulsing gold `CLAIM` pills.
7. **`SETTINGS`**: Frosted modal with soft SDF sliders (`MASTER`, `SFX`, `MUSIC`), live `LOW / MED / HIGH` Liquid Glass quality toggle, `SOUND / HAPTICS / SHAKE` toggles, separated `RESET PROGRESS` with inline confirmation strip.
8. **`PAUSE`**: Frosted modal with `RESUME`, `RESTART`, `SHOWROOM`, `SETTINGS`, `MAIN MENU`.

## Verification
- `tests/build_theme.gd` → exit `0`, regenerated `res://ui/theme.tres`.
- `tests/compile_shaders.gd` → compiled 4 shaders (incl. `liquid_glass.gdshader`), `0` SHADER ERROR.
- `godot4 --headless --quit-after 10` → exit `0`, `0` SCRIPT ERROR / SHADER ERROR.
- Scratch `ui_smoke.gd` cycling all 8 screens + signals + quality switches + slash spacing + legacy string grep → `fails=0`.
- OpenGL ES 3.0 (`xvfb-run --rendering-driver opengl3`) visual preview checked on `TITLE`, `SHOWROOM`, and `GAME_OVER` (`720x1280`): verified frosted blur, specular rims, refraction, capsule pills, portrait parity, and clean spacing. Micro-polished `crew` icon silhouette, `sun_c` height (`56px`), and `GoalsBadge` inset right after inspecting previews.

## Round 2 QA Fixes (from #17)
1. **[HIGH] Single reusable combo pill (`NearMissComboPill`):** Replaced per-event spawning in `_on_near_miss_triggered()` with one dead-centered `CenterContainer` + `PanelContainer` pill in `_popup_layer` (`scale 1.22 -> 1.0` pop + reset fade timer + auto-hidden outside `PLAYING`). Verified 5x rapid spam leaves `child_count == 1`.
2. **[MED] Swipe hint hide on `elapsed >= 2.5s`:** Force-hides `_swipe_hint_pill` inside `_on_run_stats_changed()` whenever `elapsed >= 2.5` (works in deterministic sim runs and real time), and guards `_trigger_swipe_hint()` on `RESUME` in `_apply_screen()`.
3. **[MED] Missions progress bar readability:** Wrapped `"%d / %d"` inside a crisp centered dark-violet mini-pill (`#120E24 @ 0.92`, tinted rim) so partial fills like `1 / 2` never straddle the aqua-to-dark boundary.
4. **[LOW] Polish & copy:** Changed Game Over `NEAR MISS` → `NEAR MISSES`; bumped Pause card bottom padding `28 -> 38px`; boosted `TitleEmblemBg` sun rays/orb rim/wing contrast and `SUNLINE` / `RUSH` outline sharpness (`7 / 6px`).
- Re-verified: `compile_shaders.gd` (4/4 OK), `ui_smoke.gd` (`fails=0`, incl. combo reuse, swipe-hint hide at `elapsed=3.0`, combo hide on `GAME_OVER`).
