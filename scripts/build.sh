#!/usr/bin/env bash
#
# Builds Herdr.app into ./dist/ from src/Herdr.applescript + assets/herdr-logo.png.
# Requires macOS (osacompile, sips, iconutil, PlistBuddy, codesign).
#
# Usage: scripts/build.sh [OUTPUT_DIR]
#   OUTPUT_DIR defaults to ./dist
#
set -euo pipefail

REPO_ROOT="$( cd "$( dirname "${BASH_SOURCE[0]}" )/.." && pwd )"
SRC_SCRIPT="$REPO_ROOT/src/Herdr.applescript"
SRC_LOGO="$REPO_ROOT/assets/herdr-logo.png"
OUT_DIR="${1:-$REPO_ROOT/dist}"
APP_PATH="$OUT_DIR/Herdr.app"
BUILD_TMP="$(mktemp -d -t herdr-build.XXXXXX)"
trap 'rm -rf "$BUILD_TMP"' EXIT

if [[ "$OSTYPE" != darwin* ]]; then
  echo "error: this build must run on macOS (got OSTYPE=$OSTYPE)" >&2
  exit 1
fi

for cmd in osacompile sips iconutil codesign /usr/libexec/PlistBuddy; do
  if ! command -v "${cmd%% *}" >/dev/null 2>&1 && [[ ! -x "$cmd" ]]; then
    echo "error: required tool not found: $cmd" >&2
    exit 1
  fi
done

[[ -f "$SRC_SCRIPT" ]] || { echo "error: missing $SRC_SCRIPT" >&2; exit 1; }
[[ -f "$SRC_LOGO"   ]] || { echo "error: missing $SRC_LOGO"   >&2; exit 1; }

mkdir -p "$OUT_DIR"
rm -rf "$APP_PATH"

echo "==> Compiling AppleScript into $APP_PATH"
osacompile -o "$APP_PATH" "$SRC_SCRIPT"

echo "==> Building icon set from $SRC_LOGO"
ICONSET="$BUILD_TMP/Herdr.iconset"
mkdir -p "$ICONSET"
sips -z 16   16   "$SRC_LOGO" --out "$ICONSET/icon_16x16.png"      >/dev/null
sips -z 32   32   "$SRC_LOGO" --out "$ICONSET/icon_16x16@2x.png"   >/dev/null
sips -z 32   32   "$SRC_LOGO" --out "$ICONSET/icon_32x32.png"      >/dev/null
sips -z 64   64   "$SRC_LOGO" --out "$ICONSET/icon_32x32@2x.png"   >/dev/null
sips -z 128  128  "$SRC_LOGO" --out "$ICONSET/icon_128x128.png"    >/dev/null
sips -z 256  256  "$SRC_LOGO" --out "$ICONSET/icon_128x128@2x.png" >/dev/null
sips -z 256  256  "$SRC_LOGO" --out "$ICONSET/icon_256x256.png"    >/dev/null
sips -z 512  512  "$SRC_LOGO" --out "$ICONSET/icon_256x256@2x.png" >/dev/null
sips -z 512  512  "$SRC_LOGO" --out "$ICONSET/icon_512x512.png"    >/dev/null
sips -z 1024 1024 "$SRC_LOGO" --out "$ICONSET/icon_512x512@2x.png" >/dev/null
iconutil -c icns "$ICONSET" -o "$BUILD_TMP/Herdr.icns"

echo "==> Installing icon into app bundle"
cp "$BUILD_TMP/Herdr.icns" "$APP_PATH/Contents/Resources/applet.icns"
# osacompile writes an Assets.car that overrides CFBundleIconFile on modern macOS.
rm -f "$APP_PATH/Contents/Resources/Assets.car"

echo "==> Patching Info.plist"
PL=/usr/libexec/PlistBuddy
INFO="$APP_PATH/Contents/Info.plist"
set_or_add() {
  local key="$1" val="$2"
  "$PL" -c "Set :$key $val"           "$INFO" 2>/dev/null || \
  "$PL" -c "Add :$key string $val"    "$INFO"
}
set_or_add CFBundleIconFile    applet
set_or_add CFBundleName        Herdr
set_or_add CFBundleDisplayName Herdr
set_or_add CFBundleIdentifier  com.local.herdr

# LSUIElement=true keeps Herdr from adding a running-app slot to the Dock while
# its launcher script executes. The pinned Herdr icon stays put; only Terminal
# appears as a running app.
"$PL" -c "Set :LSUIElement true"          "$INFO" 2>/dev/null || \
"$PL" -c "Add :LSUIElement bool true"     "$INFO"

echo "==> Ad-hoc signing"
touch "$APP_PATH" "$INFO" "$APP_PATH/Contents/Resources/applet.icns"
codesign --force --deep --sign - "$APP_PATH" >/dev/null

echo "==> Done: $APP_PATH"
