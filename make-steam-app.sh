#!/usr/bin/env bash
#
# make-steam-app.sh — create "Steam CX.app" in ~/Applications, a small app you
# can keep in the Dock. It runs steam-cx.sh from this folder: it opens Steam
# with Wine CX, or brings Steam back to the front if it is already running.
#
# Run it again if you move this folder. Uses the same configuration as
# steam-cx.sh (environment or $WINE_CX_DIR/config). STEAM_CX_APP changes where
# the app goes (default: ~/Applications/Steam CX.app). Log: /tmp/steam-cx-app.log
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=cx-config.sh
source "$HERE/cx-config.sh"
APP="${STEAM_CX_APP:-$HOME/Applications/Steam CX.app}"
STEAM_DIR="$WINEPREFIX/drive_c/Program Files (x86)/Steam"
[[ -f "$HERE/steam-cx.sh" ]] || { echo "steam-cx.sh not found next to this script" >&2; exit 1; }

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cat >"$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Steam CX</string>
  <key>CFBundleDisplayName</key><string>Steam CX</string>
  <key>CFBundleIdentifier</key><string>com.pedrosimoess.steam-cx</string>
  <key>CFBundleExecutable</key><string>launcher</string>
  <key>CFBundleIconFile</key><string>Steam</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

# The launcher keeps the paths of this run, quoted for the shell.
{
    printf '#!/bin/bash\n# Steam CX launcher, created by make-steam-app.sh\n'
    printf 'export WINE_CX_DIR=%q\n' "$WINE_CX_DIR"
    printf 'STEAM_CX=%q\n' "$HERE/steam-cx.sh"
    cat <<'LAUNCHER'
LOG=/tmp/steam-cx-app.log
printf '\n== %s Steam CX.app ==\n' "$(date '+%F %T')" >>"$LOG"
exec /bin/bash "$STEAM_CX" >>"$LOG" 2>&1
LAUNCHER
} >"$APP/Contents/MacOS/launcher"
chmod +x "$APP/Contents/MacOS/launcher"

# Icon from Steam's own 256 px tray icon, when Steam is installed in the prefix.
if [[ -f "$STEAM_DIR/public/steam_tray.ico" ]]; then
    tmp="$(mktemp -d)"
    sips -s format png "$STEAM_DIR/public/steam_tray.ico" --out "$tmp/steam.png" >/dev/null
    mkdir "$tmp/Steam.iconset"
    for s in 16 32 128 256; do
        sips -z "$s" "$s" "$tmp/steam.png" --out "$tmp/Steam.iconset/icon_${s}x${s}.png" >/dev/null
    done
    for s in 16 32 128; do
        d=$((s * 2))
        sips -z "$d" "$d" "$tmp/steam.png" --out "$tmp/Steam.iconset/icon_${s}x${s}@2x.png" >/dev/null
    done
    iconutil -c icns "$tmp/Steam.iconset" -o "$APP/Contents/Resources/Steam.icns"
    rm -rf "$tmp"
else
    echo "Steam not found in $WINEPREFIX: the app gets no icon (run this again after installing Steam)."
fi
touch "$APP"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP" >/dev/null 2>&1 || true
plutil -lint "$APP/Contents/Info.plist" >/dev/null
echo "Created $APP (runs $HERE/steam-cx.sh)"
