# shellcheck shell=bash
# cx-config.sh — shared settings, sourced by cx, steam-cx.sh, check-wrapper.sh
# and make-steam-app.sh (not run on its own).
#
# Paths come from, in order: the environment, then $WINE_CX_DIR/config, then
# the defaults below. The config file holds KEY=value lines (# starts a comment
# line, ~ is your home folder). It is read, never executed. Example:
#
#   STEAM_ON_M1_WINE=~/Games/steam-on-m1-wine
#   WINEPREFIX=~/Games/my-steam-prefix

WINE_CX_DIR="${WINE_CX_DIR:-$HOME/Games/wine-cx}"
CX_CONFIG="$WINE_CX_DIR/config"
CX_CONFIG_KEYS=" STEAM_ON_M1_WINE WINEPREFIX WINE_APP WINEMSYNC "

cx_read_config() {
    local line key val skip='^[[:space:]]*(#.*)?$' re='^[[:space:]]*([A-Z_][A-Z0-9_]*)[[:space:]]*=[[:space:]]*(.*)$'
    [[ -f "$CX_CONFIG" ]] || return 0
    while IFS= read -r line || [[ -n "$line" ]]; do
        [[ "$line" =~ $skip ]] && continue
        if ! [[ "$line" =~ $re ]]; then
            printf 'cx: ignoring a line in %s: %s\n' "$CX_CONFIG" "$line" >&2; continue
        fi
        key="${BASH_REMATCH[1]}"; val="${BASH_REMATCH[2]}"
        if [[ "$CX_CONFIG_KEYS" != *" $key "* ]]; then
            printf 'cx: unknown setting in %s: %s\n' "$CX_CONFIG" "$key" >&2; continue
        fi
        [[ -n "${!key+x}" ]] && continue          # the environment wins
        val="${val%"${val##*[![:space:]]}"}"      # trailing spaces
        if [[ "$val" == \"*\" || "$val" == \'*\' ]]; then val="${val:1:${#val}-2}"; fi
        # shellcheck disable=SC2088  # a literal ~ from the file, expanded here
        if [[ "$val" == "~" || "$val" == "~/"* ]]; then val="$HOME${val:1}"; fi
        printf -v "$key" '%s' "$val"
    done <"$CX_CONFIG"
}
cx_read_config

STEAM_ON_M1_WINE="${STEAM_ON_M1_WINE:-$HOME/steam-on-m1-wine}"
WINEPREFIX="${WINEPREFIX:-$HOME/.wine-steam}"
WINE_APP="${WINE_APP:-$WINE_CX_DIR/Wine CX.app}"
WINEMSYNC="${WINEMSYNC:-1}"
