#!/usr/bin/env bash
# Exercises config/dwm/bin/dwm-power (scope-h slot 5) against a fake gdbus on
# a sealed PATH — never the real system bus, where a Set would change this
# machine's power profile.
#
# What is asserted:
#   * get/available read ActiveProfile from the power-profiles API;
#   * with no service (a desktop) the menu is game mode alone;
#   * the menu marks the current profile, sets the chosen one with the right
#     GVariant, and leaves an unchanged choice or Escape alone;
#   * an unknown profile is rejected with no Set, and a refused Set (polkit,
#     no seat) is an error and a critical notification;
#   * game mode (dwm-lib-game.sh): on records and changes the profile, picom,
#     the night light, the idle timers and dunst, in that order with the
#     notification before the pause; off puts each back and only what was
#     changed; --auto never undoes a manual mode; a state from another
#     session is stale; the real dwm-lock and dwm-nightlight siblings run.
#
# The fake's output copies real gdbus: a property Get prints `(<'value'>,)`
# (captured from org.freedesktop.hostname1's Chassis on the dev host), and a
# missing service prints `Error: GDBus.Error:...ServiceUnknown` and fails.

# logged/not_logged are only called through check's "$@", which shellcheck
# cannot follow. Both codes, as in tests/pkg-repos.sh.
# shellcheck disable=SC2317,SC2329

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SUT="$DOTS_DIR/config/dwm/bin/dwm-power"

red() { printf '\033[31m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
blue() { printf '\033[34m%s\033[0m\n' "$*"; }

# shellcheck source=lib/sealed-path.sh
source "$SCRIPT_DIR/lib/sealed-path.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
BIN="$TMP/bin"
LOG="$TMP/calls.log"
seal_path "$BIN" bash cat
# shellcheck disable=SC2016 # the bodies expand when the fakes run
{
    fake "$BIN" gdbus '
[[ -n "${FAKE_NO_PPD:-}" ]] && { echo "Error: GDBus.Error:org.freedesktop.DBus.Error.ServiceUnknown: The name is not activatable" >&2; exit 1; }
case "$*" in
*Properties.Get*) echo "(<'"'"'${FAKE_PROFILE:-balanced}'"'"'>,)" ;;
*Properties.Set*) echo "gdbus-set ${*: -1}" >>"$LOG"; [[ -n "${FAKE_REFUSE:-}" ]] && exit 1; echo "()" ;;
esac'
    fake "$BIN" dmenu 'echo "dmenu <$(tr "\n" "," 2>/dev/null </dev/stdin || cat)>" >>"$LOG"; [[ "${FAKE_PICK:-}" == ESC ]] && exit 1; echo "$FAKE_PICK"'
    fake "$BIN" notify-send 'echo "notify-send $*" >>"$LOG"'
    # Game mode's tools. pgrep: is picom running (FAKE_PICOM); dunstctl:
    # paused? (FAKE_PAUSED). xset and gammastep are what the real dwm-lock
    # and dwm-nightlight siblings call.
    fake "$BIN" pgrep 'case "$*" in "-x picom") [[ -n "${FAKE_PICOM:-}" ]] ;; *) exit 1 ;; esac'
    fake "$BIN" pkill 'echo "pkill $*" >>"$LOG"'
    fake "$BIN" dunstctl 'echo "dunstctl $*" >>"$LOG"; [[ "$1" == is-paused ]] && echo "${FAKE_PAUSED:-false}"; exit 0'
    fake "$BIN" setsid 'echo "setsid $*" >>"$LOG"'
    fake "$BIN" xset 'echo "xset $*" >>"$LOG"'
    fake "$BIN" gammastep 'echo "gammastep $*" >>"$LOG"'
}
seal_path "$BIN" tr sed head awk cut date mkdir mv rm grep
STATE="$TMP/state/dots/game-mode/state"

FAILS=0
check() {
    local what="$1"
    shift
    if "$@"; then green "  ok    $what"; else
        red "  FAIL  $what"
        FAILS=$((FAILS + 1))
    fi
}
# run [VAR=val...] -- <args> — sets OUT, ERR, RC; fresh log.
run() {
    local envs=()
    while [[ $# -gt 0 && "$1" != -- ]]; do
        envs+=("$1")
        shift
    done
    shift
    : >"$LOG"
    RC=0
    # The bus address is the session key (dwm-lib-session.sh); the clock is
    # pinned at night so the night light is on unless switched off.
    env -i PATH="$BIN" LOG="$LOG" XDG_STATE_HOME="$TMP/state" DBUS_SESSION_BUS_ADDRESS=unix:test \
        DWM_NIGHTLIGHT_NOW=23:00 "${envs[@]}" bash "$SUT" "$@" >"$TMP/out" 2>"$TMP/err" || RC=$?
    OUT="$(cat "$TMP/out")"
    ERR="$(cat "$TMP/err")"
}
logged() { grep -qF -- "$1" "$LOG"; }
not_logged() { ! logged "$1"; }

blue "==> reading"
run -- get
check "get: the active profile" test "$RC:$OUT" = "0:balanced"
run FAKE_PROFILE=power-saver -- available
check "available: exit 0 with a service" test "$RC" -eq 0
run FAKE_NO_PPD=1 -- available
check "available: exit 1 without one" test "$RC" -eq 1
run 'FAKE_PROFILE=x>,) junk (<' -- get
check "an unexpected gdbus shape is not passed off as a profile" test "$RC" -eq 1

blue "==> a desktop (no service)"
run FAKE_NO_PPD=1 'FAKE_PICK=  game mode: off' -- menu
check "the menu is game mode alone" logged "dmenu <  game mode: off,>"
check "...which enters it with no profile to set" not_logged "gdbus-set"
check "...the rest applied" logged "xset s off"
check "...and said so, without a profile" logged "Game mode On: compositor off, no idle lock, focus mode"
run FAKE_NO_PPD=1 -- game off
check "off: no profile to put back" not_logged "gdbus-set"
check "...says so" logged "Game mode Off"

blue "==> the menu"
run 'FAKE_PICK=  power-saver' --
check "no argument means the menu: the profiles, then game mode" logged "dmenu <  power-saver,* balanced,  performance,  game mode: off,>"
check "the chosen profile is set as a GVariant string" logged "gdbus-set <'power-saver'>"
check "...and announced" logged "notify-send -a dots -h string:x-dunst-stack-tag:power Power profile power-saver"
run 'FAKE_PICK=* balanced' -- menu
check "picking the current profile sets nothing" not_logged "gdbus-set"
run FAKE_PICK=ESC -- menu
check "Escape: exit 0, nothing set" test "$RC:$(grep -c gdbus-set "$LOG" || true)" = "0:0"

blue "==> set"
run -- set performance
check "set performance" logged "gdbus-set <'performance'>"
run -- set turbo
check "an unknown profile is rejected" test "$RC" -eq 1
check "...with no Set" not_logged "gdbus-set"
run FAKE_REFUSE=1 -- set power-saver
check "a refused Set (no seat) fails" test "$RC" -eq 1
check "...says why" grep -q "needs your session at the seat" <<<"$ERR"
check "...and notifies at critical urgency" logged "notify-send -a dots -h string:x-dunst-stack-tag:power -u critical"
run -- bogus
check "an unknown command is rejected" test "$RC" -eq 1

blue "==> game mode: on"
rm -rf "$TMP/state"
run FAKE_PICOM=1 -- game on
check "exit 0" test "$RC" -eq 0
check "profile -> performance, quietly" logged "gdbus-set <'performance'>"
check "...no 'Power profile' notification of its own" not_logged "Power profile"
check "picom stopped" logged "pkill -x picom"
check "night light off (day temperature at night)" logged "gammastep -m randr -P -O 6500 "
check "idle lock and DPMS off (the real dwm-lock)" logged "xset -dpms"
check "focus mode on" logged "dunstctl set-paused true"
check "announced, naming every change" logged "Game mode On: performance, compositor off, no idle lock, focus mode"
check "...BEFORE dunst is paused, or it would be held back" \
    test "$(grep -n 'notify-send' "$LOG" | head -1 | cut -d: -f1)" -lt "$(grep -n 'set-paused true' "$LOG" | cut -d: -f1)"
check "the bar's bell block is told" logged "pkill -RTMIN+12 -x dwmblocks"
check "the state records what to put back" \
    grep -qE '^(profile=balanced|picom=1|paused=false|nightlight=on|by=manual|session=bus unix:test)$' "$STATE"
check "...all six of them" test "$(grep -cE '^(profile=balanced|picom=1|paused=false|nightlight=on|by=manual|session=bus unix:test)$' "$STATE")" -eq 6
run -- game status
check "status: on since a time, exit 0" grep -qE '^on since [0-9]{2}:[0-9]{2}$' <<<"$OUT"
run FAKE_PICOM=1 -- game on
check "on again: a word, nothing re-applied" logged "Game mode Already on"
check "...no second Set" not_logged "gdbus-set"
run 'FAKE_PICK=  game mode: on' -- menu
check "the menu shows it on" logged "dmenu <  power-saver,* balanced,  performance,  game mode: on,>"

blue "==> game mode: off"
check "picking it in the menu turned it off" test ! -e "$STATE"
check "timers re-armed as --daemon sets them" logged "xset s 585 15"
check "night light back on (night temperature)" logged "gammastep -m randr -P -O 4000 "
check "picom restarted in its own session, through dwm-picom" logged "setsid -f $DOTS_DIR/config/dwm/bin/dwm-picom start"
check "focus mode back to what it was" logged "dunstctl set-paused false"
check "profile back to balanced" logged "gdbus-set <'balanced'>"
check "announced with the profile" logged "Game mode Off: back to balanced"
run -- game status
check "status: off, exit 1" test "$RC:$OUT" = "1:off"
run -- game off
check "off when off: a word" logged "Game mode Not on"

blue "==> only what was changed is put back"
"$BIN/mkdir" -p "$TMP/state/dots/nightlight" && : >"$TMP/state/dots/nightlight/off"
run FAKE_PROFILE=performance FAKE_PAUSED=true -- game on
check "already performance: no Set" not_logged "gdbus-set"
check "picom not running: not stopped" not_logged "pkill -x picom"
check "night light already off: untouched" not_logged "gammastep"
check "...and the notification says so" logged "Game mode On: compositor off"
run FAKE_PROFILE=performance -- game off
check "no Set on the way out either" not_logged "gdbus-set"
check "picom was not running: not started" not_logged "setsid"
check "dunst was paused before: stays paused" logged "dunstctl set-paused true"
check "night light was off before: left off" not_logged "gammastep"
rm -f "$TMP/state/dots/nightlight/off"

blue "==> --auto (GameMode's hooks)"
run -- game on --auto
check "on --auto: records who" grep -qx 'by=auto' "$STATE"
run -- game off --auto
check "off --auto after on --auto: leaves" test ! -e "$STATE"
run -- game on
run -- game off --auto
check "off --auto after a manual on: nothing (the mode you set up stays)" test -e "$STATE"
check "...not even a notification" not_logged "notify-send"
run -- game off
check "a manual off ends it" test ! -e "$STATE"
run -- game off --auto
check "off --auto when off: silent" test "$RC" -eq 0
check "...with no notification" not_logged "notify-send"

blue "==> a stale state"
run -- game on
"$BIN/sed" -i 's/^session=.*/session=bus unix:older-login/' "$STATE"
run -- game status
check "another login's state reads as off" test "$RC:$OUT" = "1:off"
check "...and is dropped" test ! -e "$STATE"
run -- game bogus
check "an unknown game command is rejected" test "$RC" -eq 1

if [[ $FAILS -eq 0 ]]; then
    green "✓ dwm-power: reads, switches, refuses, and game mode goes on and off cleanly"
else
    red "✗ $FAILS check(s) failed"
fi
exit "$FAILS"
