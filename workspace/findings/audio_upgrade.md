# Audio Upgrade — Procedural Stereo SFX & Adaptive Music Loop

File updated: [audio_bus.gd](file:///home/antigravity/SunlineRush/scripts/autoload/audio_bus.gd) (Godot 4.8, GDScript 2.0, zero external assets).

## Bus Graph & Mixing Hygiene
- `Master` (bus `0`) — `AudioEffectHardLimiter` (`ceiling_db = -1.0`, `pre_gain_db = 0.0`, `release = 0.12`) guards against stacked peaks.
- `SFX` → `Master` — 10-player voice pool (`POOL_SIZE = 10`, `PROCESS_MODE_ALWAYS`), prefers idle players before stealing oldest round-robin slot.
- `MusicDuck` → `Master` — dedicated ducking bus sitting between `Music` and `Master` so ducking never overwrites the user's Music slider. Holds an `AudioEffectLowPassFilter` (`FILTER_12DB`, `resonance = 0.55`), bypassed when open and swept smoothly in log-Hz space when ducked.
- `Music` → `MusicDuck` — looping `ambient_groove` player (`PROCESS_MODE_ALWAYS`).
- `apply_settings()` squares `0..1` volume sliders (`g * g`) via `AudioServer.set_bus_volume_linear()` and mutes cleanly at `<= 0.0001` (no `-inf dB`).
- `_exit_tree()` kills active duck tweens and stops/clears all players and filter references (zero ObjectDB leaks).
- Buses are created dynamically in `_setup_buses()`; no `default_bus_layout.tres` edits were made.

## Public API
All existing signatures preserved, plus two new methods:
- `start_music() -> void`
- `apply_settings() -> void`
- `play(sfx_name: String, pitch_jitter: float = 0.04) -> void` (resets `volume_db = 0.0` on reused pooled players)
- `play_coin(combo_step: int = 0) -> void` — climbs C-major/Lydian pentatonic offsets `[0, 2, 4, 7, 9, 12, 14, 16]` semitones with subtle high-frequency volume trim (`-0.22 dB/step`) and tiny `±0.006` jitter.
- `set_ducked(ducked: bool) -> void` — idempotent smooth tween (`TWEEN_PAUSE_PROCESS`) dipping `MusicDuck` to `-11.0 dB` and sweeping LPF log-cutoff `18000 Hz → 820 Hz` (`0.26s` down / `0.36s` up, disables filter once open).

## Sound Palette (Stereo 24 kHz, 16-bit PCM, Soft-Knee Limiter)
All melodic cues share the sunlit **C Major / F Lydian / A Minor** palette with deterministic RNG seed (`0x51A9E126`). Total WAV RAM: **1.29 MB**.

| Name | Status | Character | Dur | Peak | RMS | Stereo Width |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| `click` | Preserved | Soft warm marimba/wood-tap, high-cut envelope | 0.07s | -10.5 dB | -24.7 dB | 0.012 |
| `tab` | Preserved | Feather-light upward wooden tick | 0.06s | -12.4 dB | -27.6 dB | 0.019 |
| `launch` | Preserved | Silken Cmaj9 chord shimmer + airy breath | 0.68s | -7.5 dB | -23.5 dB | 0.220 |
| `whoosh` | Preserved | Filtered stereo-pan swipe noise sweep | 0.19s | -10.8 dB | -23.8 dB | 0.300 |
| `coin` | Preserved | Golden marimba-bell double-ping (`E5 → B5`) | 0.28s | -9.4 dB | -23.3 dB | 0.133 |
| `upgrade` | Preserved | Rising Cmaj7 bell arpeggio | 0.62s | -8.2 dB | -22.0 dB | 0.193 |
| `error` | Preserved | Polite muted double wood-knock | 0.21s | -10.5 dB | -23.5 dB | 0.000 |
| `jump` | New | Bouncy spring-lift chirp + air lift | 0.18s | -10.5 dB | -23.3 dB | 0.012 |
| `land` | New | Cushioned sneaker thump + heel brush | 0.13s | -9.4 dB | -23.2 dB | 0.000 |
| `roll` | New | Descending fabric slide swoosh | 0.24s | -11.4 dB | -24.3 dB | 0.387 |
| `near_miss` | New | Stereo air-zip rush + `G5/D6` sparkle | 0.26s | -9.1 dB | -24.7 dB | 0.356 |
| `powerup` | New | Lush rising triad bloom (`Fmaj → G6 → Cmaj9`) | 0.72s | -8.0 dB | -23.3 dB | 0.228 |
| `board_on` | New | Elastic magnetic pop + detuned hover hum | 0.42s | -8.9 dB | -20.9 dB | 0.239 |
| `shield_break` | New | Glassy crystalline shimmer + soft relief sub-pop | 0.50s | -8.9 dB | -23.9 dB | 0.215 |
| `stumble` | New | Muted bass thump + low scuff | 0.24s | -8.0 dB | -20.9 dB | 0.013 |
| `whistle` | New | Brief playful dual-note inspector pea-whistle | 0.42s | -13.2 dB | -22.9 dB | 0.013 |
| `gameover` | New | Warm resolving cadence (`Am7 → Fmaj7 → Cmaj9`) | 1.22s | -8.4 dB | -23.4 dB | 0.168 |
| `ambient_groove` | Preserved | 126 BPM 4-bar sunlit lo-fi Rhodes (`Fmaj9–G6/9–Em7–Am9`), pluck bass, kalimba, brushed 16th shaker, soft kick/snap | 7.62s | -3.3 dB | -22.6 dB | 0.188 |

## Verification
- `/home/antigravity/.local/bin/godot4 --headless --quit-after 3 --path /home/antigravity/SunlineRush`: exit `0`, zero errors/warnings.
- Scratch DSP harness (`verify_audio.gd`):
  - Verified bus graph (`Master ← SFX`, `Master ← MusicDuck (fx=1) ← Music`), `Master` limiter present, pool size `10`.
  - Zero NaN/Inf, zero clipping (max SFX peak `-7.5 dB`, music peak `-3.3 dB`).
  - `ambient_groove` loop seam delta: `0.0008` (`LOOP_FORWARD`, `loop_end == frame_count`); all SFX seam deltas: `0.0000`.
  - `set_ducked(true)` converged to `-11.00 dB`, `820.0 Hz`, `fx_enabled=true`; `set_ducked(false)` restored `0.00 dB`, `18000.0 Hz`, `fx_enabled=false`.
  - Mute at slider `0.0` sets `music_muted=true` without `-inf dB`.
  - Full synthesis time (desktop headless, phasor-accelerated): `1589.1 ms` (down from `2732.7 ms` at 32 kHz trig synthesis).
  - Zero ObjectDB leaks at exit.

## Honest Caveats / Follow-ups
- Headless verification confirms DSP bounds, seam continuity, bus routing, and tween convergence, **not** subjective ear listening on phone speakers; tune `music_volume` or shaker brightness after a real device playtest if needed.
- On lower-end Android devices, ~1.6s desktop synthesis may take longer at cold boot; if splash feel matters, `ambient_groove` can be generated lazily or baked to `.ogg`.
- Callers (`game_session.gd` / `hud_root.gd`) should invoke `AudioBus.set_ducked(true)` on `PAUSE`/`GAME_OVER` and `set_ducked(false)` when resuming/restarting, and `AudioBus.play_coin(combo_step)` on coin streaks.
