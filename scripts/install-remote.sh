#!/usr/bin/env bash
#
# Standalone remote installer for Herdr.app.
# Downloads the AppleScript + icon from GitHub, builds Herdr.app, and installs
# it into ~/Applications (or $INSTALL_DIR).
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/andreabriffa02/herdr-mac-app/main/scripts/install-remote.sh | bash
#
# Env vars:
#   REPO         GitHub owner/repo   (default: andreabriffa02/herdr-mac-app)
#   REF          Branch/tag/commit   (default: main)
#   INSTALL_DIR  Install directory   (default: $HOME/Applications)
#
set -euo pipefail

REPO="${REPO:-andreabriffa02/herdr-mac-app}"
REF="${REF:-main}"
INSTALL_DIR="${INSTALL_DIR:-$HOME/Applications}"
APP_NAME="Herdr.app"
DEST="$INSTALL_DIR/$APP_NAME"
RAW="https://raw.githubusercontent.com/$REPO/$REF"

if [[ "$OSTYPE" != darwin* ]]; then
  echo "error: this installer only runs on macOS (got OSTYPE=$OSTYPE)" >&2
  exit 1
fi

for tool in osacompile sips iconutil codesign curl; do
  command -v "$tool" >/dev/null 2>&1 || { echo "error: missing $tool" >&2; exit 1; }
done
[[ -x /usr/libexec/PlistBuddy ]] || { echo "error: missing /usr/libexec/PlistBuddy" >&2; exit 1; }

BUILD="$(mktemp -d -t herdr-remote.XXXXXX)"
trap 'rm -rf "$BUILD"' EXIT

echo "==> Downloading sources from $REPO@$REF"
curl -fsSL "$RAW/src/Herdr.applescript"   -o "$BUILD/Herdr.applescript"
curl -fsSL "$RAW/assets/herdr-logo.png"   -o "$BUILD/herdr-logo.png"

APP_PATH="$BUILD/$APP_NAME"

echo "==> Compiling AppleScript"
osacompile -o "$APP_PATH" "$BUILD/Herdr.applescript"

echo "==> Building icon set"
ICONSET="$BUILD/Herdr.iconset"
mkdir -p "$ICONSET"
SRC_LOGO="$BUILD/herdr-logo.png"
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
iconutil -c icns "$ICONSET" -o "$BUILD/Herdr.icns"

echo "==> Installing icon + patching Info.plist"
cp "$BUILD/Herdr.icns" "$APP_PATH/Contents/Resources/applet.icns"
rm -f "$APP_PATH/Contents/Resources/Assets.car"

PL=/usr/libexec/PlistBuddy
INFO="$APP_PATH/Contents/Info.plist"
set_or_add() {
  local key="$1" val="$2"
  "$PL" -c "Set :$key $val"        "$INFO" 2>/dev/null || \
  "$PL" -c "Add :$key string $val" "$INFO"
}
set_or_add CFBundleIconFile    applet
set_or_add CFBundleName        Herdr
set_or_add CFBundleDisplayName Herdr
set_or_add CFBundleIdentifier  com.local.herdr

"$PL" -c "Set :LSUIElement true"      "$INFO" 2>/dev/null || \
"$PL" -c "Add :LSUIElement bool true" "$INFO"

echo "==> Ad-hoc signing"
touch "$APP_PATH" "$INFO" "$APP_PATH/Contents/Resources/applet.icns"
codesign --force --deep --sign - "$APP_PATH" >/dev/null

echo "==> Installing to $DEST"
mkdir -p "$INSTALL_DIR"
rm -rf "$DEST"
cp -R "$APP_PATH" "$DEST"

echo "==> Refreshing LaunchServices, Dock, Finder"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$DEST" 2>/dev/null || true
touch "$INSTALL_DIR"
killall Dock 2>/dev/null || true
killall Finder 2>/dev/null || true

echo
echo "Installed: $DEST"
echo "Drag it from Finder onto the Dock to pin it."
