#!/usr/bin/env bash
# dwm-lib-gamma.sh — the gamma path's state, SOURCED (mode 644, so dmenu never
# lists it) by dwm-brightness, which provides red. Never run on its own.
#
# What lives here: where the level is stored for `sync`, how dwm-nightlight's
# daemon takes over the gamma ramps while it runs, and which outputs are on.
# Split out of dwm-brightness on 2026-12-04, at the 250-line cap
# (tests/size-caps.sh); the backlight path and the commands stay there.

# While dwm-nightlight's daemon runs it owns the gamma ramps: the filter and
# dwm-brightness both write them, and a ramp it sets would be replaced on the
# daemon's next tick. So the level becomes a stored number that the daemon
# folds into every apply, and changing it asks for an apply right away.
# Without the daemon nothing here changes: xrandr --brightness, as before.
#
# The path is resolved only once the daemon is known to run: reading $HOME at
# the top would turn `set -u` into an abort for a caller without it, on the
# path that never needed it.
nightlight_file() {
    printf '%s\n' "${XDG_STATE_HOME:-$HOME/.local/state}/dots/nightlight/brightness"
}

nightlight_active() {
    command -v dwm-nightlight >/dev/null 2>&1 || return 1
    command -v pgrep >/dev/null 2>&1 || return 1
    pgrep -f '/dwm-nightlight daemon$' >/dev/null 2>&1
}

# Where `sync` finds the last gamma level. Resolved per call, and absent rather
# than an abort when neither variable is set (the reason nightlight_file is
# lazy too).
level_file() {
    if [[ -n "${XDG_STATE_HOME:-}" ]]; then
        printf '%s\n' "$XDG_STATE_HOME/dots/brightness"
    elif [[ -n "${HOME:-}" ]]; then
        printf '%s\n' "$HOME/.local/state/dots/brightness"
    else
        return 1
    fi
}

# Stored on both gamma paths, the nightlight one included: once the daemon
# stops, its last ramp is what the screens show, and a sync must not put back
# an older level. A failed write costs only the next sync, so it is said and
# the change itself still succeeds.
store_level() {
    local file
    file="$(level_file)" || return 0
    if ! { mkdir -p "${file%/*}" && printf '%d\n' "$1" >"$file"; } 2>/dev/null; then
        red "dwm-brightness: could not record the level in $file"
    fi
}

# Every connected output that is ON. Matching $2 exactly avoids the
# "disconnected" trap that a bare /connected/ pattern walks into; the
# WxH+X+Y geometry is what a switched-off screen lacks ("Virtual-2 connected
# (normal left ...)"), and xrandr refuses its --brightness, which made every
# change exit 1 while it was off. `sync` gives it the level once it is on.
outputs() {
    xrandr 2>/dev/null | awk '$2 == "connected" && / [0-9]+x[0-9]+\+[0-9]+\+[0-9]+( |$)/ { print $1 }'
}
