# Step 2 UI/UX Polish Findings — Sunline Rush (`720x1280` Portrait)

**Status:** `PASSED`

## Owned Files Updated
- `tests/build_theme.gd` + regenerated `res://ui/theme.tres`
- `scripts/ui/hud_root.gd`
- *(Untouched: `scripts/world/*`, `shaders/*`, `scenes/main.tscn`, `scenes/ui/hud_root.tscn` verified clean with no structural edits needed.)*

## Defects Fixed (8/8)
1. **[HIGH #5] Opaque Disabled State & Active `EQUIPPED` Bar (`build_theme.gd`, `hud_root.gd`)**
   - Updated `Button` disabled stylebox to fully opaque slate (`#344156` fill, `#485975` 2px rim, solid opaque `#1E2738` 4px bottom lip, `#8B9BB6` text).
   - Replaced `modulate` alpha fading on `LEFT`/`RIGHT` in Track Preview with real `.disabled = true/false` + crisp `#8B9BB6` icon/label tint (zero ballast bleed-through) and guarded `_attach_juicy()` against pressing disabled buttons.
   - Added opaque `EquippedButton` variation (`#1A382B` fill, `#22C55E` border, `#14532D` 4px lip, `#86EFAC` label) with centered `UiIcon("check")` + label HBox (`_set_equipped_badge_content()`) for Showroom `EQUIPPED`, Upgrades `MAXED`, and Missions `CLAIMED` (eliminating all button alpha `modulate` overrides).
2. **[HIGH #6] Shippable Title Logo & Copy (`hud_root.gd`)**
   - Replaced boxy speed-streak `PanelContainer`s and off-left sun sticker with custom `TitleEmblemBg` (`_draw()`) rendering an optically centered radiant golden sun crest behind `SUNLINE` (tightened below top pills) and razor-sharp symmetrical tapered chevron speed-streak wings flanking `RUSH` (orange/gold left, cyan/green right).
   - Replaced `"GOLDEN-HOUR 3D RUNNER · STEP 2 BUILD"` with `"GOLDEN-HOUR EXPRESS"` and `"Step 2 Preview · Endless Run Unlocked in Step 3"` with `"SWIPE OR TAP TO SWITCH LANES"`.
3. **[MED #9] 1:1 Showroom Card Portrait Parity & Preview Reset (`hud_root.gd`)**
   - Extended `UiIcon` with `set_skin_data(skin_dict)` reading exact `SaveStore.SKINS` keys (`jacket`, `accent`, `pants`, `cap`, `skin`, `shoes`) so all 4 runner cards (`SOL BLAZE`, `VOLT RUNNER`, `GOLDLINE ACE`, `NOVA PHANTOM`) match their 3D models 1:1 (exact cap color + sheen rim, front patch, dark glossy sport sunglasses with sky reflection, raglan accent sleeves, jacket + zipper + straps, pants hem + shoe accent, skin tone, subtle halo rim so dark caps pop).
   - Added defense-in-depth preview reset inside `_on_screen_changed()` when exiting `SHOWROOM`, restoring `GameState.set_preview_skin(selected_skin)` and `set_preview_board(selected_board)`.
4. **[MED #10] Modal Dim Backdrop Z-Order & Currency Header (`hud_root.gd`)**
   - Reordered `_build_root_layout()` layers to `_safe_area` → `_top_bar_host` → all modals (`UPGRADES`, `MISSIONS`, `SETTINGS`, `PAUSE`) → `_toast_pill`.
   - Raised backdrop dim opacity to `Color(0.03, 0.05, 0.12, 0.72)` with `mouse_filter = MOUSE_FILTER_STOP` so top bar controls cannot be tapped behind open modals and glowing hoverboards do not poke brightly underneath.
   - Added live coin balance pills inside `UPGRADES` and `MISSIONS` modal headers synced in `_refresh_resources()`.
5. **[MED #11] High-Contrast Goals Progress Bar Text (`hud_root.gd`)**
   - Raised progress bars to `26px` height / `15px` label. Full/high fills (`prog >= goal or ratio >= 0.6`) render crisp `#0B192C` dark ink (`outline = 0`) over bright `#FBBF24` gold / `#22C55E` green; lower/mid fills (incl. `1/2` boundary) render `#FFF5E4` cream with `outline_size = 5` in `#0B1222`.
6. **[MED #12] Top HUD Safe Margin, Crisp Mini-Icons & Notification Dot (`hud_root.gd`)**
   - Raised `SAFE_TOP_MIN` from `28` to `42` px (`y >= 42` for all top bar pills), balanced horizontal pill spacing (`separation = 10`, Coin `134`, Key `88`, Board `90`, Best `112`, Mute `58`, Settings `58`).
   - Redrew crisp vector `UiIcon` shapes for `key` (chunky vertical cyan key + highlight), `board` / `board_swatch` (sleek angled deck + swept cyan tail fins + plasma glow), `jetpack` (bright orange-red twin canisters, silver bridge, specular streaks, layered flames), `x2` (outlined 10-point starburst seal with padded cream center + `LilitaOne` `x2`), and `pause` (larger `40x40` outlined bars beside `PAUSED`).
   - Extracted `_update_goals_badge()` and invoked on both `SaveStore.changed` and `screen_changed`.
7. **[LOW/MED #14] Settings Divider & Smooth Slider Thumb (`build_theme.gd`, `hud_root.gd`)**
   - Added crisp `2px` `#2E4370` horizontal divider + spacers creating `76px` visual separation between safe toggles (`SOUND`, `HAPTICS`, `SHAKE`) and destructive `RESET PROGRESS`.
   - Upgraded `_make_circle_icon()` in `build_theme.gd` to 4x supersampled SDF anti-aliasing downsampled via `Image.INTERPOLATE_LANCZOS` with smooth `#FFF5E4` cream face, `#FBBF24` gold border, and crisp `#0B1222` outer hairline (eliminating jagged brown ring).
8. **[LOW #15] Compact `TRACK PREVIEW` Top Pill (`hud_root.gd`)**
   - Changed center pill from `SIZE_EXPAND_FILL` to `SIZE_SHRINK_CENTER` (`236px` wide, verified at runtime) flanked by expanding left/right spacers so `PAUSE` hugs left, compact `TRACK PREVIEW [L][C][R]` centers cleanly, and `CREW` hugs right.

## Verification Results
- `godot4 --headless --path /home/antigravity/SunlineRush --script res://tests/build_theme.gd` → exit `0`, saved `res://ui/theme.tres`.
- `godot4 --headless --quit --path /home/antigravity/SunlineRush` → exit `0`, zero errors / zero warnings.
- `godot4 --headless --path /home/antigravity/SunlineRush --script res://tests/test_runner.gd` → **Results: 31 passed, 0 failed**.
- `xvfb-run` OpenGL ES 3.0 visual verification (`720x1280`):
  - Full 10-screen capture + programmatic assertions (`UI_VERIFY_FAILED=0`, `GOALS_BADGE visible=true text=2`, `RESET_GAP_PX=76.0`, `TRACK_PREVIEW_PILL_W=236.0`, `PREVIEW_AFTER_LEAVE skin=sol board=sunbeam`, zero dev strings).
  - Second 3-frame micro-polish capture verified sun crest clearance below top pills, centered `[✓] EQUIPPED` / `[✓] CLAIMED` emerald badges, live `850` header coin pill update, and razor-sharp `1/1` / `1/2` / `0/3` progress text.
- Note: Existing `workspace/qa/frames/` were left untouched so parallel 3D runs are not raced; orchestrator/QA can recapture cleanly when ready.
