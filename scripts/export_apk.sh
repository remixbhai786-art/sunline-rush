#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="/home/antigravity/SunlineRush"
PRESET_NAME="Android"
OUT_APK="${1:-$PROJECT_DIR/build/SunlineRush-debug.apk}"
GODOT_BIN="${GODOT_BIN:-/home/antigravity/.local/bin/godot4}"
ANDROID_SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/opt/android-sdk}}"
TEMPLATES_DIR="${HOME}/.local/share/godot/export_templates/4.8.stable"
DEFAULT_KEYSTORE="${HOME}/.local/share/godot/keystores/debug.keystore"
EDITOR_SETTINGS="${HOME}/.config/godot/editor_settings-4.8.tres"

echo "=== Sunline Rush Android APK Export ==="
echo "Project:   $PROJECT_DIR"
echo "Preset:    $PRESET_NAME"
echo "Output:    $OUT_APK"

if [[ ! -x "$GODOT_BIN" ]]; then
  echo "ERROR: godot4 binary not found at $GODOT_BIN" >&2
  exit 1
fi

if [[ ! -f "$TEMPLATES_DIR/android_debug.apk" || ! -f "$TEMPLATES_DIR/version.txt" ]]; then
  echo "ERROR: Godot 4.8.stable Android export templates missing in $TEMPLATES_DIR" >&2
  exit 1
fi

TEMPLATE_VER="$(tr -d '[:space:]' < "$TEMPLATES_DIR/version.txt")"
echo "Godot:     $("$GODOT_BIN" --version)"
echo "Template:  $TEMPLATE_VER ($TEMPLATES_DIR)"

# Pick the latest installed build-tools directory containing apksigner and aapt2
BUILD_TOOLS_DIR="$(find "$ANDROID_SDK/build-tools" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -n 1)"
if [[ -z "$BUILD_TOOLS_DIR" || ! -x "$BUILD_TOOLS_DIR/apksigner" || ! -x "$BUILD_TOOLS_DIR/aapt2" ]]; then
  echo "ERROR: Android build-tools (apksigner/aapt2) not found under $ANDROID_SDK/build-tools" >&2
  exit 1
fi
APKSIGNER="$BUILD_TOOLS_DIR/apksigner"
AAPT2="$BUILD_TOOLS_DIR/aapt2"
echo "Tools:     $BUILD_TOOLS_DIR"

if [[ -f "$EDITOR_SETTINGS" ]]; then
  echo "Settings:  $EDITOR_SETTINGS"
  grep -E "^export/android/(java_sdk_path|android_sdk_path|debug_keystore|debug_keystore_user)\s*=" "$EDITOR_SETTINGS" || true
fi

if [[ ! -f "$DEFAULT_KEYSTORE" ]]; then
  echo "WARNING: Default debug keystore not found at $DEFAULT_KEYSTORE" >&2
fi

mkdir -p "$(dirname "$OUT_APK")"
rm -f "$OUT_APK"

echo "--- Running headless Godot export ---"
EXPORT_LOG="$(mktemp -t sunline_apk_export.XXXXXX.log)"
trap 'rm -f "$EXPORT_LOG"' EXIT

"$GODOT_BIN" --headless --path "$PROJECT_DIR" --export-debug "$PRESET_NAME" "$OUT_APK" 2>&1 | tee "$EXPORT_LOG"

if [[ ! -s "$OUT_APK" ]]; then
  echo "ERROR: Output APK was not created or is empty: $OUT_APK" >&2
  exit 1
fi

echo "--- Verifying APK integrity ---"
ls -lh "$OUT_APK"
APK_BYTES="$(stat -c%s "$OUT_APK")"
echo "Size:      $APK_BYTES bytes ($(awk -v b="$APK_BYTES" 'BEGIN{printf "%.2f MiB", b/1048576}'))"

unzip -tq "$OUT_APK"
echo "ZIP check: OK"

echo "--- Verifying APK signature ---"
"$APKSIGNER" verify --verbose --print-certs "$OUT_APK"

echo "--- Checking APK manifest & badging ---"
BADGING="$("$AAPT2" dump badging "$OUT_APK")"
echo "$BADGING" | grep -E "^(package:|minSdkVersion:|sdkVersion:|targetSdkVersion:|application-label:|native-code:|launchable-activity:|uses-gl-es:|uses-feature:)" || true

# Check AndroidManifest orientation and SDK tags directly via xmltree
echo "--- Checking AndroidManifest.xml (SDK + orientation) ---"
"$AAPT2" dump xmltree "$OUT_APK" --file AndroidManifest.xml | grep -E "minSdkVersion|targetSdkVersion|screenOrientation|android:label|package=" | head -n 20 || true

echo "--- Checking native ABIs inside APK ---"
unzip -l "$OUT_APK" | grep -E "lib/[^/]+/libgodot_android\.so" || true

echo "--- Checking excluded dev paths in APK assets ---"
DEV_LEAKS="$(unzip -l "$OUT_APK" | grep -E "assets/(workspace|tests|build)/" || true)"
if [[ -n "$DEV_LEAKS" ]]; then
  echo "WARNING: Found excluded dev paths inside APK:" >&2
  echo "$DEV_LEAKS" >&2
else
  echo "Dev leaks: NONE"
fi

echo "=== APK Export & Verification COMPLETE ==="
