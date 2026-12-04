#!/usr/bin/env bash
#
# check-wrapper.sh — make sure steam-on-m1-wine's steamwebhelper wrapper is
# still installed in the prefix.
#
# When Steam updates itself it puts Valve's steamwebhelper.exe back. Without
# the wrapper (which runs Steam's web UI without the GPU) the Steam window is
# black. launch-steam.sh checks this when Steam starts; this script covers an
# update that happens while Steam is open.
#
#   check-wrapper.sh          check now and reinstall the wrapper if needed
#   check-wrapper.sh --wait   wait for Wine to exit, then check (steam-cx.sh
#                             starts this in the background on every launch,
#                             and ./cx stop runs the plain check)
#
# Results go to $WINE_CX_DIR/wrapper-check.log.
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=cx-config.sh
source "$HERE/cx-config.sh"
export WINEPREFIX WINE_APP
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
LOG="$WINE_CX_DIR/wrapper-check.log"
CEF="$WINEPREFIX/drive_c/Program Files (x86)/Steam/bin/cef"
WRAPPER="$STEAM_ON_M1_WINE/wrapper/steamwebhelper.exe"
MODE="${1:-}"

log()     { mkdir -p "$WINE_CX_DIR"; printf '%s %s\n' "$(date '+%F %T')" "$*" >>"$LOG"; }
say()     { [[ "$MODE" == --wait ]] || printf '%s\n' "$*"; }
notify()  { [[ "$MODE" == --wait ]] && osascript -e "display notification \"$1\" with title \"Wine CX\"" >/dev/null 2>&1; return 0; }
wine_up() { pgrep -qf 'wineserver|wine64-preloader'; }

if [[ "$MODE" == --wait ]]; then
    # Give Wine up to 2 minutes to start, then wait until it exits (Steam closed).
    for _ in $(seq 24); do wine_up && break; sleep 5; done
    while wine_up; do sleep 15; done
    sleep 3
fi

if [[ ! -f "$WRAPPER" ]]; then
    log "ERROR: compiled wrapper not found at $WRAPPER"
    say "Compiled wrapper not found at $WRAPPER (run scripts/06-install-wrapper.sh in steam-on-m1-wine)."
    exit 1
fi

ref="$(md5 -q "$WRAPPER")"
broken=()
for d in "$CEF"/cef.win*; do
    [[ -d "$d" ]] || continue
    [[ "$(md5 -q "$d/steamwebhelper.exe" 2>/dev/null)" == "$ref" ]] || broken+=("$(basename "$d")")
done

if (( ${#broken[@]} == 0 )); then
    log "ok: wrapper intact"
    say "Wrapper intact."
    exit 0
fi

log "wrapper overwritten in: ${broken[*]}; reinstalling"
if (cd "$STEAM_ON_M1_WINE" && bash scripts/06-install-wrapper.sh) >>"$LOG" 2>&1; then
    log "ok: wrapper reinstalled"
    say "Steam had overwritten the wrapper (${broken[*]}); reinstalled."
    notify "Steam updated itself; the steamwebhelper wrapper was reinstalled."
    exit 0
fi
log "ERROR: could not reinstall the wrapper"
say "Could not reinstall the wrapper, see $LOG" >&2
notify "Could not reinstall the steamwebhelper wrapper. See wrapper-check.log."
exit 1
