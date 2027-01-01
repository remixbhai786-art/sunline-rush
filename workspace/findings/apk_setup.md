# Sunline Rush — Android APK Export & Rust GDExtension Readiness

> Updated: 2026-12-31 (UTC) · Engine: `Godot 4.8.stable.official.6b1d9928d` (`gl_compatibility`)

## 1. Verified Toolchain & Export Templates

| Component | Path / Version | Status |
| --- | --- | --- |
| Godot 4.8 binary | `/home/antigravity/.local/bin/godot4` (`4.8.stable.official.6b1d9928d`) | OK |
| Export templates | `/home/antigravity/.local/share/godot/export_templates/4.8.stable/` (`version.txt = 4.8.stable`) | OK |
| Template APKs | `android_debug.apk` (121 MB, `unzip -t` OK), `android_release.apk` (103 MB, `unzip -t` OK), `android_source.zip` (199 MB) | OK |
| OpenJDK 21 | `/usr/lib/jvm/java-21-openjdk-amd64` (`openjdk 21.0.13.0.3`; `java`, `keytool`, `jarsigner` present) | OK |
| Android SDK root | `/opt/android-sdk` (`ANDROID_HOME=/opt/android-sdk`, writable) | OK |
| SDK `platforms` | `android-34`, `android-35`, `android-36` (API 36 base SDK rev 2) | OK |
| SDK `build-tools` | `33.0.2`, `34.0.0`, `35.0.0`, **`36.1.0` (installed via `sdkmanager` during apk-prep)** | OK |
| SDK `cmdline-tools` | `cmdline-tools/latest` (`sdkmanager`, `avdmanager`, `apkanalyzer`, `d8`, `r8`, etc.) | OK |
| SDK `platform-tools` | `platform-tools` `37.0.1` (`adb`, `fastboot`, `sqlite3`, etc.) | OK |
| SDK `licenses` | Accepted (`android-sdk-license`, etc.) | OK |
| Debug keystore | `/home/antigravity/.local/share/godot/keystores/debug.keystore` (PKCS12, alias `androiddebugkey`, 2048-bit RSA SHA384withRSA, valid until May 2054) | OK |

### Note on `build-tools;36.1.0`
Godot `4.8.stable` hard-checks for `build-tools/36.1.0` during Android export and initially failed with:
`Unable to find Android SDK package 'build-tools/36.1.0'.`
Installed `build-tools;36.1.0` cleanly via `sdkmanager --sdk_root=/opt/android-sdk "build-tools;36.1.0"`. Subsequent runs passed all SDK tool checks (`aapt`, `aapt2`, `apksigner`, `zipalign`). Note `/home/antigravity/.android/debug.keystore` was **not** created separately because Godot already has and references `/home/antigravity/.local/share/godot/keystores/debug.keystore`.

### Note on `editor_settings-4.8.tres`
Verified `/home/antigravity/.config/godot/editor_settings-4.8.tres` already points to JDK 21, `/opt/android-sdk`, and Godot's debug keystore:
- `export/android/java_sdk_path = "/usr/lib/jvm/java-21-openjdk-amd64"`
- `export/android/android_sdk_path = "/opt/android-sdk"`
- `export/android/debug_keystore = "/home/antigravity/.local/share/godot/keystores/debug.keystore"`
- `export/android/debug_keystore_pass` is stored in Godot editor settings (not copied into `export_presets.cfg` — zero secrets in project files).

## 2. Android NDK & Rust GDExtension Readiness

| Component | Status |
| --- | --- |
| Android NDK (`/opt/android-sdk/ndk`) | **NOT installed** (intentionally skipped to avoid downloading large NDK blobs unless needed) |
| `rustc` / `cargo` | Installed: `rustc 1.100.0`, `cargo 1.100.0` (`/opt/cargo/bin`) |
| `rustup` targets | Only `x86_64-unknown-linux-gnu` installed (`aarch64-linux-android` & `armv7-linux-androideabi` **NOT installed**) |
| `cargo-ndk` | **NOT installed** |
| Template `config.gradle` NDK version | `29.0.14206865` (if native code is ever added later) |

If an optional Rust GDExtension is later added for Android:
1. Install NDK `29.0.14206865` (or match template) via `sdkmanager "ndk;29.0.14206865"`.
2. Add targets: `rustup target add aarch64-linux-android armv7-linux-androideabi`.
3. Install `cargo install cargo-ndk`.
4. Build `.so` libraries per ABI and wire via `.gdextension`.

Until then, the pure-GDScript `gl_compatibility` APK requires **no NDK**.

## 3. `export_presets.cfg` & Direct APK vs Gradle Build

Created `/home/antigravity/SunlineRush/export_presets.cfg` (preset `"Android"`, `runnable=true`):
- Package ID: `com.sunlinerush.game`
- App name: `Sunline Rush`
- Version: `code=1`, `name="1.0.0"`
- Orientation: portrait (driven by `project.godot` `display/window/handheld/orientation=1`)
- Renderer: `gl_compatibility` (OpenGL ES 3.0 from `project.godot`)
- ABIs: `arm64-v8a=true`, `armeabi-v7a=true`, `x86=false`, `x86_64=false`
- Immersive & edge-to-edge: `screen/immersive_mode=true`, `screen/edge_to_edge=true`
- Dev exclusion filter: `exclude_filter="workspace/*,tests/*,build/*,*.md"` (prevents QA PNGs/tests/docs from bloating the APK)
- Signing: `package/signed=true`, keystore fields empty in `export_presets.cfg` so Godot reads editor settings (no secrets committed).
- Output path: `build/SunlineRush-debug.apk`

### Critical Godot 4.8 Direct Export vs Gradle Build Finding
- With **direct template export** (`gradle_build/use_gradle_build=false`), Godot 4.8 **rejects** custom `gradle_build/min_sdk` / `gradle_build/target_sdk` overrides (`"Min SDK" can only be overridden when "Use Gradle Build" is enabled.`).
- The prebuilt `4.8.stable` `android_debug.apk` template already ships with:
  - `compileSdkVersion = 36`
  - `targetSdkVersion = 36`
  - `minSdkVersion = 24` (Android 7.0+; covers all API 28–36 devices)
- `~/.gradle/` has **no** pre-cached Gradle distribution or Maven repository (`android_source.zip` uses `gradle-8.14.5-bin.zip`, `kotlinVersion='2.1.21'`). Therefore `use_gradle_build=false` is configured as default for fast, deterministic, **zero-internet-flakiness** headless APK exports.
- To enforce strict `minSdkVersion=28` in the manifest instead of template `24`:
  1. Unpack the Android build template (`godot4 --headless --path /home/antigravity/SunlineRush --install-android-build-template` — creates `res://android/build/`).
  2. Set `gradle_build/use_gradle_build=true`, `gradle_build/min_sdk="28"`, `gradle_build/target_sdk="36"` in `export_presets.cfg`.
  3. Ensure network access to download Gradle 8.14.5 + Maven deps on first build.

## 4. Export Script

Created executable `/home/antigravity/SunlineRush/scripts/export_apk.sh`:
- Runs `godot4 --headless --path /home/antigravity/SunlineRush --export-debug "Android" "$OUT_APK"` (defaults to `/home/antigravity/SunlineRush/build/SunlineRush-debug.apk`; accepts optional output path argument).
- Verifies non-empty output file, file size, `unzip -tq` integrity, `apksigner verify --verbose --print-certs` (using latest installed `build-tools/36.1.0`), `aapt2 dump badging`, `AndroidManifest.xml` SDK/orientation tags via `aapt2 dump xmltree`, embedded `lib/*/libgodot_android.so` ABIs, and confirms zero `assets/(workspace|tests|build)/` leaks.

## 5. Final APK Export & Verification Status

Both previous blockers were resolved (`textures/vram_compression/import_etc2_astc=true` in `project.godot`, plus `workspace/.gdignore`), and `/home/antigravity/SunlineRush/scripts/export_apk.sh` ran cleanly (exit `0`) after `@qa-playtester` Round 2 sign-off:

| Check | Result |
| --- | --- |
| Output APK | `/home/antigravity/SunlineRush/build/SunlineRush-debug.apk` |
| File size | `56,254,358` bytes (`53.65 MiB`) |
| SHA-256 | `4ec9d1c15bfb95a9f8e65507a77e0819a94030f40ba0a5d82703b4532ad1d5b1` |
| Package & version | `com.sunlinerush.game`, `versionCode=1`, `versionName="1.0.0"`, label `"Sunline Rush"` |
| SDK levels | `minSdkVersion=24`, `targetSdkVersion=36`, `compileSdkVersion=36` (approved offline template) |
| Orientation & flags | `screenOrientation=1` (portrait), `--fullscreen --edge_to_edge --xr-mode off` |
| Renderer metadata | `org.godotengine.rendering.method="gl_compatibility"`, `org.godotengine.editor.version="4.8.stable"` |
| Native ABIs | `arm64-v8a`, `armeabi-v7a` (`libc++_shared.so` + `libgodot_android.so` for both) |
| ZIP integrity (`unzip -tq`) | `No errors detected in compressed data` |
| Alignment (`zipalign -c -v 4`) | `Verification successful` |
| Signature (`apksigner verify`) | **Verified** (APK Signature Scheme **v2 & v3**, RSA-2048, `CN=Godot`, SHA-256 `c58d9211...dc80`) |
| Packed game assets | `46` entries under `assets/` (compiled `.gdc` scripts including `audio_bus`, `chaser_rig`, `chunk_streamer`, `fx_pool`, `game_session`, `hud_root`, plus `liquid_glass.gdshader`, `hud_root.scn`, `theme.tres.remap`, `icon.svg`) |
| Dev-path leak check | `NONE` (zero `assets/(workspace\|tests\|build)/` entries) |

### Honest Caveats / Untested Items
- **No physical Android device / emulator attached** in this remote VM (`adb` daemon absent), so runtime installation, touch gesture feel, OpenGL ES 3.0 mobile shader perf, and speaker audio loudness were **not** tested on hardware yet.
- Benign Godot template warning during `aapt2 dump xmltree`: missing `res/mipmap-anydpi-v26/themed_icon.xml` reference (standard `res/mipmap-*/icon.webp` and `res/mipmap-anydpi-v26/icon.xml` are present).
- This is a **debug-signed** APK (`--export-debug`); store distribution requires a release keystore (`--export-release`) and optional strict `minSdkVersion=28` via Gradle (`use_gradle_build=true`) if desired.
