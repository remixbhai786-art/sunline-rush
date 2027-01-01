# SUNLINE RUSH — Decepticon-Style OPPLAN

> Engine: **Godot 4.8-stable (`gl_compatibility` / OpenGL ES 3.0)** — Native 3D PBR + Shaders + Android APK target (`minSdk 28`, `targetSdk 36`).
> Multi-Agent Workflow: Modeled on `BitterSecurity/Decepticon` — **OPPLAN on disk + Fresh Context specialists + Read-Only Detector QA gate**.
> **Scope Limit for This Session:** **Complete ONLY Section A (Steps 1 & 2)** to shippable indie-studio polish, frame-by-frame verified with zero bugs/errors. Do NOT begin Step 3+.

## Section Chart (4 Sections · 10 Steps Total)

| Section | Step | Title | Status | Specialist | Gate / Evidence |
|---------|------|-------|--------|------------|-----------------|
| **A. Foundation & Visual Showcase** *(DONE)* | **1** | Engine Setup, Decepticon Workspace & Art Bible | `PASSED` | `soundwave_planner` + Orchestrator | Godot 4.8 verified, 16 3D skills installed, `art_direction.md`, `project.godot`, autoloads, CI runner |
| **A. Foundation & Visual Showcase** *(DONE)* | **2** | 3D Golden-Hour Diorama, Articulated Hero & Working Shell UI | `PASSED` | `godot_3d_artist` + `godot_ui_engineer` + `detector_qa` | Round 3 Detector `PASSED` across all 12 `720×1280` frames; `31 passed, 0 failed`; `3 shaders compiled`; 0 errors/warnings |
| **B. Core Runner Loop & Feel** *(NEXT)* | **3** | Character Rig, Procedural Locomotion & Touch/Key Controls | `LOCKED` | — | Run/jump/roll/lane-bank, input buffering, coyote time |
| **B. Core Runner Loop & Feel** *(NEXT)* | **4** | Endless Chunk Streamer, Moving Trains & Obstacles | `LOCKED` | — | Fair spawn solver, ramps, barriers, tunnels, overpasses |
| **B. Core Runner Loop & Feel** *(NEXT)* | **5** | Collision, Chaser Inspector & Game Feel | `LOCKED` | — | Near-miss sparks, stumble, hitstop, shake, FOV boost |
| **C. Power-Ups, Progression & Audio** | **6** | Coins, Power-Ups & Hoverboards | `LOCKED` | — | Coin arcs, Magnet, Jetpack sky-lane, Sneakers, 2x, Shield |
| **C. Power-Ups, Progression & Audio** | **7** | Procedural Music, Foley & Dynamic Mix | `LOCKED` | — | Bus layout, footsteps, rail clack, pitch-climb coins, ducking |
| **C. Power-Ups, Progression & Audio** | **8** | Live Missions, Daily Rewards & Rust GDExtension Core | `LOCKED` | — | Native Rust chunk/math module + events + combos |
| **D. Polish & Android Release** | **9** | Mobile Performance Profiling & Soak QA | `LOCKED` | — | MultiMesh, LOD, shader prewarm, 60 FPS target |
| **D. Polish & Android Release** | **10** | Android APK Export (`minSdk 28 / targetSdk 36`) & Verification | `LOCKED` | — | Export templates, signed APK, icon, smoke test |

## Rules & Non-Slop Guard Rails
- Every specialist starts with a fresh context and reads `workspace/OPPLAN.md` + `workspace/references/art_direction.md`.
- Every specialist writes concise evidence to `workspace/findings/<task>.md`.
- `detector_qa` (read-only) inspects **every rendered PNG frame** via `view_file` and rejects any flat/boxy/clipped/overlapping/low-contrast output as `BLOCKED`.
- No Step 3 gameplay runner code until the user approves Steps 1 & 2! (Clicking `PLAY` in Step 2 smoothly zooms the 3D camera onto the rails into a live **Track Ready / Interactive Camera & Lane Preview** with real working lane-shift arrows/swipes + animated approaching environment preview and working Pause/Home button so **every button genuinely works** without leaving Step 2 unfinished!)
