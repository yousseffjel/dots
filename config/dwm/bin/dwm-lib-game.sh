#!/usr/bin/env bash
# dwm-lib-game.sh — game mode, SOURCED (mode 644, so dmenu never lists it) by
# dwm-power, which provides get/set_profile/notify/red. Never run on its own.
#
# WHAT IT IS. power-profiles-daemon knows three profiles and has no fourth
# slot, so "game" is a bundle this desktop applies on top of them, and takes
# off again exactly as it found things:
#
#   profile     performance (where a profile service answers; a desktop
#               without one skips this step and still gets the rest)
#   picom       stopped. A fullscreen game is composited like any window —
#               unredir-if-possible is off since the slock white-screen bug
#               (config/picom/picom.conf) — so this is the largest win here.
#   idle lock   off (dwm-lock inhibit): a controller gives X no input, and
#               slock would take the game over after LOCK_SECS.
#   focus mode  on (dunst paused): no pop-ups over the game.
#   night light off, for colour. Its idle dim never fires without the timers.
#
# WHO TURNS IT ON. Super+Shift+p's menu, dwm-power game on|off|toggle, and
# GameMode's start/end hooks (config/gamemode/gamemode.ini): a game Lutris
# runs with GameMode enters it on launch and leaves it on exit. The hooks
# pass --auto, and an --auto off never undoes a mode YOU turned on, so the
# laptop you set up before opening Lutris stays set up when the game ends.
#
# STATE. $XDG_STATE_HOME/dots/game-mode/state, key=value lines: what to put
# back, who turned it on, and the session key (dwm-lib-session.sh). A state
# left by an earlier login is stale — the next login re-armed the timers and
# restarted picom itself — and is dropped, not restored from.
#
# ORDER. The notification goes out BEFORE dunst is paused (a paused dunst
# would hold it until focus mode ends) and AFTER it is resumed on the way
# out. The bar's bell block (signal 12) shows GAME while it is on.

GAME_DIR="${XDG_STATE_HOME:-${HOME:-/nonexistent}/.local/state}/dots/game-mode"
GAME_STATE="$GAME_DIR/state"
GAME_BIN="${BASH_SOURCE[0]%/*}"

# shellcheck source=dwm-lib-session.sh
source "$GAME_BIN/dwm-lib-session.sh"

# game_state <key> — one value from the state file.
game_state() {
    sed -n "s/^$1=//p" "$GAME_STATE" 2>/dev/null | head -n1
}

# game_is_on — true while a state from THIS session exists. A stale one
# (another login) is removed here, so every caller sees "off".
game_is_on() {
    [[ -f "$GAME_STATE" ]] || return 1
    local key
    key="$(session_key)"
    if [[ -n "$key" && "$(game_state session)" != "$key" ]]; then
        rm -f "$GAME_STATE"
        return 1
    fi
    return 0
}

game_bar() { pkill -RTMIN+12 -x dwmblocks >/dev/null 2>&1 || true; }

game_tool() { command -v "$1" >/dev/null 2>&1; }

# game_on [auto] — enter game mode. Already on: a word for a key press,
# silence for a hook.
game_on() {
    local by="${1:-manual}" prev picom=0 paused=false night=off
    if game_is_on; then
        [[ "$by" == auto ]] || notify "Game mode" "Already on (since $(game_state since))"
        return 0
    fi
    # prev is what to go back to: empty when there is no service, when it
    # is performance already, or when the switch was refused.
    prev="$(get 2>/dev/null || true)"
    [[ "$prev" == performance ]] && prev=""
    if [[ -n "$prev" ]] && ! set_profile performance quiet; then prev=""; fi
    if pgrep -x picom >/dev/null 2>&1; then
        picom=1
        pkill -x picom >/dev/null 2>&1 || true
    fi
    if [[ "$("$GAME_BIN/dwm-nightlight" status 2>/dev/null)" == on* ]]; then
        night=on
        "$GAME_BIN/dwm-nightlight" off >/dev/null 2>&1 || true
    fi
    "$GAME_BIN/dwm-lock" inhibit >/dev/null 2>&1 || true
    notify "Game mode" "On: ${prev:+performance, }compositor off, no idle lock, focus mode"
    if game_tool dunstctl; then
        paused="$(dunstctl is-paused 2>/dev/null || echo false)"
        dunstctl set-paused true >/dev/null 2>&1 || true
    fi
    mkdir -p "$GAME_DIR"
    printf 'profile=%s\npicom=%s\npaused=%s\nnightlight=%s\nby=%s\nsince=%s\nsession=%s\n' \
        "$prev" "$picom" "$paused" "$night" "$by" "$(date '+%H:%M')" "$(session_key)" \
        >"$GAME_STATE.tmp"
    mv -f "$GAME_STATE.tmp" "$GAME_STATE"
    game_bar
}

# game_off [auto] — leave game mode, restoring what game_on recorded. An
# --auto off (GameMode's end hook) leaves a manually entered mode alone.
game_off() {
    local by="${1:-manual}" prev
    if ! game_is_on; then
        [[ "$by" == auto ]] || notify "Game mode" "Not on"
        return 0
    fi
    if [[ "$by" == auto && "$(game_state by)" != auto ]]; then
        return 0
    fi
    "$GAME_BIN/dwm-lock" arm >/dev/null 2>&1 || true
    if [[ "$(game_state nightlight)" == on ]]; then
        "$GAME_BIN/dwm-nightlight" on >/dev/null 2>&1 || true
    fi
    if [[ "$(game_state picom)" == 1 ]]; then
        # Its own session: dwm-power exits, picom stays.
        setsid -f "$GAME_BIN/dwm-picom" start >/dev/null 2>&1 </dev/null || true
    fi
    if game_tool dunstctl; then
        dunstctl set-paused "$(game_state paused)" >/dev/null 2>&1 || true
    fi
    prev="$(game_state profile)"
    if [[ -n "$prev" ]]; then
        set_profile "$prev" quiet || true
    fi
    rm -f "$GAME_STATE"
    game_bar
    notify "Game mode" "Off${prev:+: back to $prev}"
}

# game_status — "on since HH:MM" or "off"; exit 1 when off, for scripts.
game_status() {
    if game_is_on; then
        echo "on since $(game_state since)"
    else
        echo off
        return 1
    fi
}

# game <on|off|toggle|status> [--auto]
game() {
    local cmd="${1:-toggle}" by=manual
    [[ "${2:-}" == --auto ]] && by=auto
    case "$cmd" in
        on) game_on "$by" ;;
        off) game_off "$by" ;;
        toggle) if game_is_on; then game_off "$by"; else game_on "$by"; fi ;;
        status) game_status ;;
        *)
            red "dwm-power: game takes on, off, toggle or status, not '$cmd'"
            return 1
            ;;
    esac
}
