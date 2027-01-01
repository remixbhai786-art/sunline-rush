# Sunline Rush — Full QA & AI Playtest Sign-Off (Round 2)

**Verdict:** `PASSED` — **0 HIGH defects, 0 MED defects** across shaders, unit/UI checks, 1412m+ autonomous AI playtest bot soak, and all 14 rendered `720×1280` OpenGL ES 3.0 frames.

## Suite Results (`set -o pipefail`, exit `0`)
| Check | Script / Driver | Result | Log |
|---|---|---|---|
| Shaders (incl. `liquid_glass.gdshader`) | `tests/compile_shaders.gd` | **4 / 4 compiled** (0 `SHADER ERROR`) | `workspace/qa/r2_shaders.log` |
| Unit, Economy, UI & Legacy-Control Audit | `tests/test_runner.gd` | **39 passed, 0 failed** | `workspace/qa/r2_tests.log` |
| Autonomous AI Playtest Bot & Soak | `tests/playtest_bot.gd` | **43 passed, 0 failed** | `workspace/qa/r2_bot.log` |
| Visual Capture (OpenGL ES 3.0 `720×1280`) | `tests/capture_full_qa.gd` | **14 / 14 frames captured** (0 `SCRIPT ERROR`) | `workspace/qa/r2_capture.log` |

## Playtest Bot Telemetry (`playtest_bot.gd`)
- **Instant swipe/action latency (`< 1 ms` gate):**
  - `inject_right = 130 us`
  - `inject_left = 26 us`
  - `touch_swipe_no_lift = 31 us` (internal `_last_lane_shift_us = 22 us`)
- **Autonomous soak (3600 fixed steps @ `1/60s`):**
  - Distance: `1412.0 m` (`57 waves`, `0 deaths`)
  - Best score: `10303`, Coins picked up: `255`, Near-misses: `34`
  - Power-ups grabbed: `11` (`jetpack`, `sneakers`, `double_x` in R2 seed; `magnet` also verified in R1 soak + R2 `09_playing_powerup.png`)
  - Max height: `8.35 m` (Jetpack sky-lane + ramp/train rooftop climb)
  - Fairness violations: **`0`**, Independent 3-lane walls: **`0`**, Moving-train static overlaps: **`0`**
- **Sim CPU step budget (`60 FPS = 16.67 ms`):**
  - `avg = 0.593 ms`, `p95 = 0.869 ms`, `max = 8.859 ms`
- **Full game lifecycle verified:**
  - Showroom unowned skin/board revert on exit: `PASS`
  - Fast-fall slam-roll mid-air jump cancel: `PASS`
  - Pause freezes distance / Resume restores run: `PASS`
  - Stumble #1 -> Inspector closes (`3.58 m`) -> Stumble #2 -> `'CAUGHT BY INSPECTOR'`: `PASS`
  - Revive (`keys 5 -> 4`), Hoverboard Shield Save (`true`), Direct Crash -> Game Over (`best_saved = 557`), Clean Restart: `PASS`

## Round 1 → Round 2 Fixes Verified
- `@runner-core`:
  - Moving-train overlap fix (`0` overlaps, `0` 3-lane walls over `1412 m`).
  - Ramp deck winding/normals fixed — solid sloped deck with glowing cyan rails & chevrons renders cleanly in `05`/`06`.
  - Inspector pushed back (`4.35 m`), jacket vest clipping resolved, drone upgraded to forward-facing multi-part unit and hidden on Game Over.
  - Clean Game Over copy (`"CLIPPED A BARRIER"` in `14`), distinct adjacent train liveries (`05`/`06`), sharper speed-line streaks (`07`), slimmer near-miss shock ring (`08`/`09`).
  - Pre-pooled entities & `_fx.prewarm()` cut cold swipe from `3434 us -> 130 us` and max sim step from `22.861 ms -> 8.859 ms`.
- `@glass-ui`:
  - Single reusable `NearMissComboPill` (`07`: `COMBO x6 +150`, `08`: `COMBO x8 +200`, `09`: `COMBO x43 +1075`) — zero pill overlap.
  - Swipe hint force-hidden at `elapsed >= 2.5s` (`07`–`09` completely unobstructed).
  - Missions progress labels (`1 / 1`, `1 / 2`, `3 / 3`, `0 / 1`) wrapped in crisp dark-frost mini-pills (`11`).
  - `NEAR MISSES` plural copy (`14`), Pause card bottom padding (`13`), stronger Title sun emblem contrast (`01`).

## Non-Blocking LOW Notes
1. Hover-bot drone rear silhouette in `05`/`06` is clean and intentional but slightly boxy (optional future bevel polish).
2. Exit-time `WARNING: 2–7 ObjectDB instances were leaked at exit` (harmless at shutdown; does not fail tests or impact runtime).
3. Headless audio uses dummy driver; verify real speaker balance/volume on Android hardware after installing the APK.
