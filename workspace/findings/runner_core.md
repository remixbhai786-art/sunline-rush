# runner-core Findings (Steps 3–6 Endless Runner Core)

## Owned Files Modified / Created
- `scripts/autoload/game_state.gd`: Preserved all existing `Screen` enum names (`TITLE`, `TRACK_PREVIEW`, `SHOWROOM`, `UPGRADES`, `MISSIONS`, `SETTINGS`, `PAUSE`) and added `PLAYING`, `GAME_OVER`. Added `run_stats_changed`, `powerup_changed`, `near_miss_triggered`, `game_over_triggered`, `play_action_requested(action: String)`, `is_run_active`, `last_run_stats`, `last_run_summary`, `reset_preview_to_equipped()` on leaving `SHOWROOM`, and `SETTINGS` return-screen tracking back to `PAUSE` during active runs.
- `scripts/world/hero_rig.gd`: Preserved Title/Showroom diorama rig and hoverboard spotless. Added gameplay-only hidden props (`ShieldBubble`, `SolarJetpack` w/ dual flickering exhaust flames, `MagnetHalo`, `Air Sneakers` sole glow rings) and full `update_run_anim()` locomotion (`run`, `jump`, `fall`, `roll`, `jetpack`, `stumble`, `caught`, hoverboard carving stance, landing squash-and-stretch, invuln blink) + `set_lane_instant()` immediate visual launch & spring bank impulse.
- `scripts/game/fx_pool.gd`: Pooled `gl_compatibility`-safe VFX (`CPUParticles3D` coin sparkles, ballast dust puffs, power-up starbursts, jetpack exhaust trail, expanding shock rings, 14-shard shield shatter burst, and 26 peripheral speed-line streaks).
- `scripts/game/chaser_rig.gd`: Stylized Transit Inspector + floating hover-bot drone (cyan scanner on streak -> coral-red on stumble alert). Surges close on run start/stumbles, drops back on clean streaks, locks to grab pose on caught.
- `scripts/game/chunk_streamer.gd`: Endless 7-chunk (`36 m` each) pooled rail corridor reusing `WorldBuilder` materials & multi-part R160 metro trains, gantries, billboards, lamps, trees, and skyline slices. Spawns static/moving R160 trains, climbable inclined ramps (`+Z` foot `0.095 m` -> `-Z` top `3.23 m`), low jump barriers, high roll-under barriers (`1.18 m` clear gap), coin arcs/lines/rooftops, Jetpack sky-rail coins (`9.00 m`, above `7.05 m` beams), and 4 sculpted power-ups (`magnet`, `jetpack`, `sneakers`, `double_x`) with guaranteed safe-lane invariant.
- `scripts/game/game_session.gd`: Complete endless runner loop with zero-latency `_input` swipe detection (`28 px` threshold, no lift wait) + double-tap hoverboard + keyboard (`A/D`/Arrows/`W`/`S`/`Space`/`H`/`E`/`Shift`/`1` revive/`R` restart/`Esc`/`P` pause). Includes `0.15s` input buffer, `0.10s` coyote time, fast-fall slam-roll (`-28 m/s`), speed ramp `16 → 34 m/s`, rooftop running & ramp climbing, Magnet pull physics, Jetpack sky-rail flight & safe landing clear, Super Sneakers mega-jump (`4.55 m` onto train roofs), 2x Multiplier, Hoverboard shield save (`30s`, shatter burst, obstacle clear, `1.65s` invuln), near-miss combo detector (`+25 * combo`), `45 ms` hitstop, trauma camera shake, dynamic FOV kick `66°→82°`, batched stat flushing (zero disk IO inside `_input`), `SaveStore` persistence, revive-with-key, and `AudioBus.play_coin(combo_step)` + `AudioBus.set_ducked(true/false)` integration.
- `scripts/world/main_world.gd`: Preserves Title/Showroom diorama untouched, toggles diorama vs `GameSession` cleanly on `PLAYING`/`PAUSE`/`GAME_OVER`/in-run `SETTINGS`, exposes `get_game_session()`, and keeps `main.tscn` untouched.

## Bot API (`main_world.get_game_session()` / group `"game_session"`)
- `get_bot_observation() -> Dictionary`: `{active, game_over, paused, lane, target_lane, x, y, vel_y, ground_y, on_ground, rolling, speed, distance, score, coins, multiplier, combo, near_misses, powerups_collected, stumble_heat, chaser_dist, invuln_time, boards, hoverboard_active, magnet_time, jetpack_time, sneakers_time, double_x_time, keys, waves_spawned, fairness_violations, obstacles, coins_ahead, powerups_ahead, last_lane_shift_us, death_reason}`
- `inject_action(action: String) -> int`: executes `"left"`, `"right"`, `"jump"`, `"roll"`, `"hoverboard"`, `"revive"`, `"restart"`, `"pause"`, `"resume"` and returns microseconds elapsed.
- `step_simulation(dt: float)` exposed for deterministic headless soaking.

## Verification Results
- `godot4 --headless --import --quit`: registered `ChaserRig`, `ChunkStreamer`, `GameSession` cleanly.
- `godot4 --headless --quit-after 15`: exit `0`, 0 errors/warnings.
- Scratch smoke simulation (`smoke_runner.gd`):
  - Showroom exit reverted unowned `crimson` skin back to `sol`.
  - Instant lane shift latency: `right=97 us`, `left=27 us`, `inner=92 us` (`<0.1 ms`!).
  - Hoverboard activated cleanly (`3 -> 2`).
  - 300-step autonomous run: `167.1 m`, `score=1316`, `coins=12`, `max_y=3.23 m` (real ramp + rooftop climb!), `near_misses=9`, `waves=9`, `violations=0`, pause/resume verified, returned cleanly to `TITLE`.
  - Note: did not touch `scripts/ui/hud_root.gd`, `ui/theme.tres`, `tests/build_theme.gd`, `shaders/liquid_glass.gdshader`, or `scenes/main.tscn`.

## Round 2 Fixes (Addressing QA #17)
1. **Fairness & Overlap Prevention (`scripts/game/chunk_streamer.gd`)**: Implemented `_is_lane_clear_for_static()` and `_is_lane_clear_for_moving()` enforcing `_lane_moving_busy_until` + closing-time projections so oncoming trains never catch up into or overlap static trains/barriers. `pattern 1` now guarantees at least 1 non-train lane alongside ramped trains. Added `_pick_distinct_livery()` so adjacent trains don't share identical coral `EXPRESS` liveries. Extended ramp visibility in `get_bot_observation()` to `oz - hlen <= 10.0`.
2. **Solid Sloped Ramp Deck (`scripts/game/chunk_streamer.gd`)**: Fixed `_ramp_mesh` Godot CW outward triangle winding via `_tri_out()` and set `CULL_DISABLED` on `_mat_ramp_deck` so ramps render solid from every angle.
3. **Inspector & Security Drone (`scripts/game/chaser_rig.gd`)**: Pushed start chase `z` back (`2.85 -> 4.35 m`, clean streak `7.6 m`, caught `1.65 m`). Replaced clipping box vest with contoured cylindrical safety-amber bands + flat back radio pack. Rebuilt drone as a sleek multi-part forward-facing security chassis with swept twin thruster pods, glowing visor slit, and stabilizer fins (zero Saturn ring; hidden on `caught`).
4. **Copy & VFX (`scripts/game/game_session.gd`, `scripts/game/fx_pool.gd`)**: Humanized death reasons (`"HIT A PARKED TRAIN"`, `"HIT AN ONCOMING TRAIN"`, `"CLIPPED A BARRIER"`, `"HIT AN OVERHEAD SIGN"`, `"CAUGHT BY INSPECTOR"`). Thinned near-miss shock ring (`0.80..0.855`, max scale `1.48`), brightened speed lines starting at `17.5 m/s` (and on upward jumps/jetpack).
5. **Cold Latency & Frame-Time Pooling (`scripts/game/chunk_streamer.gd`, `scripts/game/game_session.gd`, `scripts/game/fx_pool.gd`)**: Pre-allocated object pools (15 metro trains `5x3`, 18 low + 18 high barriers, 8 ramps, 140 coins, 16 power-ups `4x4`), zero mid-run `queue_free()` on pickups. Added `_fx.prewarm()` + start whoosh, deferred `_sfx`/`_sfx_coin` off hotpath, and batched `lane_shifts`, `near_misses`, and `powerups_collected` out of `step_simulation()`.

## Round 2 `playtest_bot.gd` Verification
- **43 passed, 0 failed** (0 moving overlaps, 0 3-lane walls across `1412.0 m` / `57` waves / `3600` steps / `0` deaths)
- Instant lane latency: `inject_right=89 us`, `inject_left=22 us`, `touch_swipe_no_lift=22 us (internal=14 us)`
- Sim CPU frame time: `avg=0.517 ms`, `p95=0.773 ms`, **`max=3.120 ms`** (budget `16.67 ms`, down from `22.861 ms`!)
- Power-ups & verticality: `powerups=11`, `max_y=8.35 m`, `coins=255`, `near_misses=34`, `best_score=10303`
- Lifecycle: `revive_keys=5->4`, `shield_saved=true`, `crashed=true`, `best_saved=557`, `restart_clean=true`, `chaser_min=3.58 m`, `game_over_reason='CAUGHT BY INSPECTOR'`
- *(Note: occasional headless dummy-audio thread `ObjectDB` `AudioStreamWAV`/`PlaybackWAV` exit notice is benign dummy-driver shutdown; zero scene/node leaks.)*
