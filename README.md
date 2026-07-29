# herdr-mac-app

A tiny macOS wrapper around the [Herdr](https://github.com/andreabriffa02/herdr) terminal multiplexer. It's a native `.app` bundle you can pin to the Dock — clicking it opens Terminal and runs `herdr` in a new window.

## What it is

Under the hood it's an AppleScript applet:

```applescript
tell application "Terminal"
    activate
    do script "herdr"
end tell
```

Compiled into `Herdr.app` with a custom icon.

## Requirements

- macOS (uses `osacompile`, `sips`, `iconutil`, `PlistBuddy`, `codesign` — all shipped with the OS).
- `herdr` on your login shell's `PATH`. If it isn't, launching the app will still work but Terminal will print `command not found`.

## Install

```sh
git clone https://github.com/andreabriffa02/herdr-mac-app.git
cd herdr-mac-app
make install
```

That builds `Herdr.app` into `./dist/`, copies it to `~/Applications/Herdr.app`, and refreshes LaunchServices, Dock and Finder so the icon shows up immediately.

To install system-wide instead:

```sh
INSTALL_DIR=/Applications ./scripts/install.sh
```

### Add to the Dock

Open Finder → Go → **Go to Folder…** (⇧⌘G) → `~/Applications`, then drag `Herdr` onto the Dock.

## Build only (no install)

```sh
make build
# → produces ./dist/Herdr.app
```

## Uninstall

```sh
make uninstall
```

## Repository layout

```
.
├── assets/
│   └── herdr-logo.png        # source icon (512×512 PNG)
├── src/
│   └── Herdr.applescript     # the AppleScript that runs `herdr`
├── scripts/
│   ├── build.sh              # compile + icon + Info.plist + ad-hoc sign
│   └── install.sh            # build, then copy into ~/Applications
├── Makefile
├── .gitignore
└── README.md
```

### How the icon is built

`scripts/build.sh` generates a full `.iconset` from `assets/herdr-logo.png` (16 → 1024 px), turns it into `Herdr.icns` with `iconutil`, and drops it into the bundle as `applet.icns`. The default `Assets.car` that `osacompile` writes is removed so macOS falls back to `CFBundleIconFile` — otherwise the stock AppleScript icon takes precedence on modern macOS.

## Notes on signing

The bundle is **ad‑hoc signed** (`codesign --sign -`). First launch may show a Gatekeeper prompt; click Open once and macOS will remember. For a proper Developer ID signed / notarized build, sign the produced `Herdr.app` in `./dist/` yourself.

## Customising the command

Edit `src/Herdr.applescript` and rebuild. For example, to invoke a specific binary path:

```applescript
tell application "Terminal"
    activate
    do script "/opt/homebrew/bin/herdr"
end tell
```

Then `make install`.
