#!/usr/bin/env bash
#
# steam-cx.sh — launch Steam through steam-on-m1-wine, using Wine CX.app
# instead of Wine Stable.app. If Steam is already running, it only brings
# Wine CX back to the front (launch-steam.sh would kill Steam and any game).
#
# Configuration (environment variables, or $WINE_CX_DIR/config; see cx-config.sh):
#   STEAM_ON_M1_WINE  your steam-on-m1-wine clone       (default: ~/steam-on-m1-wine)
#   WINE_CX_DIR       build.sh work folder              (default: ~/Games/wine-cx)
#   WINE_APP          the app to run                    (default: $WINE_CX_DIR/Wine CX.app)
#   WINEPREFIX        the Steam prefix                  (default: ~/.wine-steam)
#   WINEMSYNC         1 = Mach-based sync (CrossOver's default), 0 = off  (default: 1)
#
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=cx-config.sh
source "$HERE/cx-config.sh"
export WINE_APP WINEPREFIX WINEMSYNC

# Already running: bring Wine CX's windows to the front instead of restarting.
if pgrep -qf 'Steam\\Steam\.exe'; then
    WINE_APP_NAME="$(basename "$WINE_APP")" /usr/bin/osascript -l JavaScript -e '
        ObjC.import("AppKit");
        const name = $.NSProcessInfo.processInfo.environment.objectForKey("WINE_APP_NAME").js;
        const apps = $.NSWorkspace.sharedWorkspace.runningApplications;
        for (let i = 0; i < apps.count; i++) {
            const a = apps.objectAtIndex(i);
            const exe = a.executableURL.isNil() ? "" : a.executableURL.path.js;
            if (exe.includes("/" + name + "/")) { a.unhide; a.activateWithOptions(3); }
        }' >/dev/null 2>&1 || true
    echo "Steam is already running: brought it to the front (to restart it: ./cx stop, then launch again)."
    exit 0
fi

# CrossOver's Wine reports the Windows user name as "crossover" by default.
# Keep the real one, so an existing prefix (created by Wine Stable) still finds
# its user folder, Steam login and settings.
export CX_REPORT_REAL_USERNAME=1
export MVK_CONFIG_LOG_LEVEL="${MVK_CONFIG_LOG_LEVEL:-1}"

# Options set with ./cx
STATE="$WINE_CX_DIR/state"
# avx: Rosetta runs AVX/AVX2, but only advertises it to games with this variable.
if [[ -f "$STATE/avx" || "${CX_AVX:-0}" == 1 ]]; then
    export ROSETTA_ADVERTISE_AVX=1
fi
# dxvk/dx9: drop dxgi/d3d11 from WINEDLLOVERRIDES so the registry applies
# (DXVK for games, Wine's DirectX for Steam itself). Needs the launch-steam.sh
# patch, checked below.
if [[ -f "$STATE/dxvk" || -f "$STATE/dx9" ]]; then
    export STEAM_WINEDLLOVERRIDES="bcrypt=b;ncrypt=b;gameoverlayrenderer,gameoverlayrenderer64=d"
fi
# cmdctrl: stored in the prefix by ./cx cmdctrl. steam-on-m1-wine (v0.8+) has its
# own switch for the same registry keys, MAC_CMD_AS_CTRL; keep it from overriding cx.
unset MAC_CMD_AS_CTRL
# retina: a virtual desktop at 2x, matching the Retina pixel size.
if [[ -f "$STATE/retina" && -z "${WINE_VIRTUAL_DESKTOP+x}" ]]; then
    b="$(osascript -e 'tell application "Finder" to get bounds of window of desktop' 2>/dev/null || true)"
    w="$(echo "$b" | awk -F', ' '{print $3}')"; h="$(echo "$b" | awk -F', ' '{print $4}')"
    if [[ -n "$w" && -n "$h" ]]; then export WINE_VIRTUAL_DESKTOP="$((w * 2))x$((h * 2))"; fi
fi

launcher="$STEAM_ON_M1_WINE/scripts/launch-steam.sh"
[[ -f "$launcher" ]] || { echo "steam-on-m1-wine not found at $STEAM_ON_M1_WINE (set STEAM_ON_M1_WINE)" >&2; exit 1; }
[[ -x "$WINE_APP/Contents/Resources/wine/bin/wine" ]] || { echo "Wine not found at $WINE_APP (run build.sh first)" >&2; exit 1; }
[[ -d "$WINEPREFIX/drive_c" ]] || { echo "no Wine prefix at $WINEPREFIX (install Steam with steam-on-m1-wine first)" >&2; exit 1; }

# A git pull in steam-on-m1-wine drops the launch-steam.sh patch. Put it back
# before every launch: without it DXVK loads into Steam itself (black window).
if [[ -f "$STATE/dxvk" || -f "$STATE/dx9" ]]; then
    if ! STEAM_ON_M1_WINE="$STEAM_ON_M1_WINE" WINE_CX_DIR="$WINE_CX_DIR" bash "$HERE/cx" ensure-launcher; then
        echo "steam-cx.sh: Steam was not launched. dxvk/dx9 is on, and without the launch-steam.sh" >&2
        echo "patch Steam's window would stay black. Run ./cx update-steam, or turn dxvk/dx9 off." >&2
        exit 1
    fi
fi

# Chromium leaves lock files in Steam's htmlcache when Steam crashes, and the
# next launch then opens no window. launch-steam.sh purges them for users/$USER
# only; a prefix that was ever opened as CrossOver's "crossover" user keeps a
# second htmlcache, so purge every user's.
for cache in "$WINEPREFIX"/drive_c/users/*/AppData/Local/Steam/htmlcache; do
    [[ -d "$cache" ]] || continue
    find "$cache" -maxdepth 2 \( -name 'Singleton*' -o -name '*.lock' -o -name 'CrashpadMetrics*.pma' \) \
        -delete 2>/dev/null || true
done

# launch-steam.sh also re-installs the steamwebhelper wrapper, which Steam
# updates overwrite (a black Steam window is the symptom).
cd "$STEAM_ON_M1_WINE"
rc=0
bash "$launcher" --detach || rc=$?

# Steam can also update itself while it is open. When Wine exits, check the
# wrapper again, so the next launch does not open a black window.
if [[ "${CX_WRAPPER_WATCH:-1}" == 1 ]]; then
    pkill -f 'check-wrapper.sh --wait' 2>/dev/null || true
    nohup bash "$HERE/check-wrapper.sh" --wait >/dev/null 2>&1 &
    disown
fi
exit "$rc"
