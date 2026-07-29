#!/usr/bin/env bash
#
# Builds and installs Herdr.app into ~/Applications, then refreshes
# LaunchServices/Dock/Finder so the icon shows immediately.
#
# Usage:
#   scripts/install.sh                # install into ~/Applications
#   INSTALL_DIR=/Applications scripts/install.sh   # install system-wide
#
set -euo pipefail

REPO_ROOT="$( cd "$( dirname "${BASH_SOURCE[0]}" )/.." && pwd )"
INSTALL_DIR="${INSTALL_DIR:-$HOME/Applications}"
APP_NAME="Herdr.app"
DEST="$INSTALL_DIR/$APP_NAME"

mkdir -p "$INSTALL_DIR"

echo "==> Building"
"$REPO_ROOT/scripts/build.sh" "$REPO_ROOT/dist"

echo "==> Installing to $DEST"
rm -rf "$DEST"
cp -R "$REPO_ROOT/dist/$APP_NAME" "$DEST"

echo "==> Refreshing LaunchServices, Dock, Finder"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$DEST" 2>/dev/null || true
touch "$INSTALL_DIR"
killall Dock 2>/dev/null || true
killall Finder 2>/dev/null || true

echo
echo "Installed: $DEST"
echo "Drag it from Finder onto the Dock to pin it."
