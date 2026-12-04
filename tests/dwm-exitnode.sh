#!/usr/bin/env bash
# Exercises config/dwm/bin/dwm-exitnode against fake tailscale, dmenu and
# notify-send on a sealed PATH.
#
# What is asserted:
#   * tailscaled unreachable: the menu, toggle and status each exit 1 with a
#     notification — they used to end silently under pipefail (2026-12-04);
#   * status prints the node in use, or "off";
#   * the menu marks the node in use, drops the "Any" rows, offers `off` only
#     while a node is in use, and a picked row sets that host with LAN access;
#   * `auto` typed (not picked) is still `auto`: only a `*` mark is stripped;
#   * `off` clears the node; toggle flips; an access-denied `set` names the
#     operator command;
#   * tailscale not installed: exit 1 with a notification.
#
# SAFETY: every tool it calls is a fake. A real `tailscale set` would change
# the tester's exit node.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

red() { printf '\033[31m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
blue() { printf '\033[34m%s\033[0m\n' "$*"; }

if ! command -v jq >/dev/null 2>&1; then
    green "  skip  jq not installed (dwm-exitnode reads the status JSON with it)"
    exit 0
fi

# shellcheck source=lib/sealed-path.sh
source "$SCRIPT_DIR/lib/sealed-path.sh"

SUT="$DOTS_DIR/config/dwm/bin/dwm-exitnode"
SB="$(mktemp -d)"
trap 'rm -rf "$SB"' EXIT
LOG="$SB/calls.log"
export LOG

seal_path "$SB/real" jq awk cat
mkdir -p "$SB/fake"
# The layout of `tailscale exit-node list` as tailscale 1.9x prints it: a
# blank line, the header, then one indented row per node.
cat >"$SB/list" <<'EOF'

 IP                  HOSTNAME                         COUNTRY            CITY                   STATUS
 100.77.189.15       al-tia-wg-001.mullvad.ts.net     Albania            Tirana                 -
 100.90.114.81       ar-bue-wg-001.mullvad.ts.net     Argentina          Buenos Aires           -
 100.90.114.82       ar-bue-wg-002.mullvad.ts.net     Argentina          Any                    -
EOF
# shellcheck disable=SC2016
fake "$SB/fake" tailscale '
case "$1" in
status) [ -e "'"$SB"'/down" ] && exit 1; cat "'"$SB"'/status.json" ;;
exit-node) cat "'"$SB"'/list" ;;
set)
    shift; printf "set %s\n" "$*" >>"$LOG"
    if [ -e "'"$SB"'/denied" ]; then echo "Access denied: prefs write access denied" >&2; exit 1; fi ;;
esac'
# shellcheck disable=SC2016
fake "$SB/fake" dmenu 'cat >"'"$SB"'/menu.in"; cat "'"$SB"'/pick"'
# shellcheck disable=SC2016
fake "$SB/fake" notify-send 'printf "notify %s\n" "$*" >>"$LOG"'

FAILS=0
check() {
    local what="$1"
    shift
    if "$@"; then green "  ok    $what"; else
        red "  FAIL  $what"
        FAILS=$((FAILS + 1))
    fi
}

# en [args] — runs the SUT, stdout in $OUT, exit code in $RC.
en() {
    : >"$LOG"
    RC=0
    OUT="$(PATH="$SB/fake:$SB/real" "$(type -P bash)" "$SUT" "$@" 2>/dev/null)" || RC=$?
}
using() { printf '{"Peer":{"a":{"DNSName":"%s.","ExitNode":true}}}\n' "$1" >"$SB/status.json"; }
none() { echo '{"Peer":{"a":{"DNSName":"x.ts.net.","ExitNode":false}}}' >"$SB/status.json"; }
logged() { grep -qF -- "$1" "$LOG"; }
not_logged() { ! grep -qF -- "$1" "$LOG"; }
in_menu() { grep -qF -- "$1" "$SB/menu.in"; }
not_in_menu() { ! grep -qF -- "$1" "$SB/menu.in"; }

blue "tailscaled unreachable"
touch "$SB/down"
for arg in "" toggle status; do
    en $arg
    check "${arg:-menu}: exit 1" test "$RC" -eq 1
    check "${arg:-menu}: a notification says so" logged "tailscaled is not running"
    check "${arg:-menu}: nothing set" not_logged "set "
done
rm "$SB/down"

blue "status"
none
en status
check "no node: off" test "$OUT" = off
using ar-bue-wg-001.mullvad.ts.net
en status
check "the node in use, no trailing dot" test "$OUT" = ar-bue-wg-001.mullvad.ts.net

blue "menu"
using ar-bue-wg-001.mullvad.ts.net
echo "  off" >"$SB/pick"
en
check "the node in use is marked" grep -q '^\* Argentina .*ar-bue-wg-001' "$SB/menu.in"
check "the Any row is dropped" not_in_menu ar-bue-wg-002
check "off offered while one is in use" in_menu "  off"
check "picking off clears the node" logged "set --exit-node="
check "...with no LAN flag" not_logged "allow-lan"
none
echo "  Albania                Tirana               al-tia-wg-001.mullvad.ts.net" >"$SB/pick"
en
check "no off row when none is in use" not_in_menu "  off"
check "a picked row sets its host with LAN access" \
    logged "set --exit-node=al-tia-wg-001.mullvad.ts.net --exit-node-allow-lan-access=true"
echo "auto" >"$SB/pick"
en
check "typed auto is auto:any (not 'uto')" logged "set --exit-node=auto:any"
: >"$SB/pick"
en
check "an empty pick: exit 0" test "$RC" -eq 0
check "...and nothing set" not_logged "set "

blue "toggle and errors"
none
en toggle
check "toggle from off: auto:any" logged "set --exit-node=auto:any"
using ar-bue-wg-001.mullvad.ts.net
en toggle
check "toggle from on: off" grep -qx "set --exit-node=" "$LOG"
touch "$SB/denied"
en on
check "access denied: exit 1" test "$RC" -eq 1
check "...names the operator command" logged "sudo tailscale set --operator="
rm "$SB/denied"
en louder
check "unknown command: exit 2" test "$RC" -eq 2
mv "$SB/fake/tailscale" "$SB/tailscale.off"
en status
check "no tailscale: exit 1" test "$RC" -eq 1
check "...with a notification" logged "tailscale is not installed"

if [[ $FAILS -gt 0 ]]; then
    red "$FAILS check(s) failed"
    exit 1
fi
green "✓ dwm-exitnode"
