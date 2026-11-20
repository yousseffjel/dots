#!/usr/bin/env bash
# Exercises the multilib half of the repos step (scripts/install-pkg-multilib.sh,
# through repos_install in scripts/install-pkg-repos.sh) and its revert
# (scripts/uninstall-repos.sh) against fake xbps-query, xbps-install,
# xbps-remove and xbps-uhelper on a sealed PATH. The nonfree half is
# tests/pkg-repos.sh, whose fakes reproduce xbps-static 0.60.7 the same way:
# void-repo-multilib only adds a repo config, and its index resolves after the
# NEXT `xbps-install -S`.
#
# What is asserted:
#   * a fresh run on AMD enables multilib, re-syncs, installs
#     packages/multilib/gaming.lst in one transaction (read from the shipped
#     list, never restated here), then mesa-vulkan-radeon-32bit; one REPO row
#     and a PACKAGE row each;
#   * a re-run changes nothing;
#   * the 32-bit Vulkan driver follows the GPU: Intel Broadwell+ gets
#     mesa-vulkan-intel-32bit, pre-Broadwell Intel and NVIDIA get none;
#   * enabling fails: nothing from multilib is attempted, the failure is
#     summarised; not x86_64: skipped; --dry-run: no xbps-install at all;
#   * uninstall keeps multilib while a multilib package is installed and
#     removes it once none is;
#   * multilib's own nonfree repo (current/multilib/nonfree, which also ends
#     in /nonfree) never makes the NONFREE row read as in use.

# The predicates are only called through check's "$@". Both codes: SC2317
# for older shellcheck, SC2329 since 0.10.0 renamed it (tests/linter-pins.sh).
# shellcheck disable=SC2317,SC2329

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# shellcheck source=lib/sealed-path.sh
source "$SCRIPT_DIR/lib/sealed-path.sh"

SB="$(mktemp -d)"
trap 'rm -rf "$SB"' EXIT
# All four XDG variables: HOME alone leaks into the real install manifest.
export HOME="$SB/home" XDG_STATE_HOME="$SB/state" XDG_CONFIG_HOME="$SB/config" \
    XDG_DATA_HOME="$SB/data" XDG_CACHE_HOME="$SB/cache" \
    DB="$SB/pkgdb" LOG="$SB/calls.log" CONF="$SB/multilib.conf" SYNCED="$SB/multilib.synced"
# The 32-bit names a synced multilib index offers: the shipped list plus the
# two per-GPU Vulkan drivers.
MLIB="$(sed 's/#.*//' "$DOTS_DIR/packages/multilib/gaming.lst" | tr -s '[:space:]' ' ') mesa-vulkan-radeon-32bit mesa-vulkan-intel-32bit"
BASE=https://repo-default.voidlinux.org/current
export MLIB BASE

seal_path "$SB/bin" bash grep sed tr mkdir touch cut sort cat mv rm tail wc awk tee mktemp readlink dirname
# shellcheck disable=SC2016 # the bodies expand when the fakes run
{
    fake "$SB/bin" xbps-uhelper '[[ "$1" == arch ]] && echo "${FAKE_ARCH:-x86_64}"'
    # -L: main, multilib once synced, and multilib/nonfree always, holding an
    # installed package (FAKE_MLNF) — the URL that must not pass for nonfree.
    fake "$SB/bin" xbps-query 'case "$1" in
-L) echo "14823 $BASE (RSA signed)"
    [[ -e "$SYNCED" ]] && echo "  210 $BASE/multilib (RSA signed)"
    echo "    9 $BASE/multilib/nonfree (RSA signed)"; exit 0 ;;
-i) case "$2" in
    "--repository=$BASE/multilib") [[ -e "$SYNCED" ]] || exit 2
        for p in $MLIB; do grep -qx "$p" "$DB" && echo "[*] $p-1_1" || echo "[-] $p-1_1"; done; exit 0 ;;
    "--repository=$BASE/multilib/nonfree") echo "[*] steam-libs-1_1"; exit 0 ;;
    esac; exit 2 ;;
-R) [[ " $MLIB " == *" $2 "* ]] && { [[ -e "$SYNCED" ]]; exit $?; }; exit 0 ;;
esac
grep -qx "$1" "$DB" || exit 2; echo "$1-1_1"'
    fake "$SB/bin" xbps-install 'echo "xbps-install $*" >>"$LOG"
case "$1" in
-S) [[ -e "$CONF" ]] && touch "$SYNCED"; exit 0 ;;
-y) shift
    for p in "$@"; do
        [[ "$p" == void-repo-multilib && -n "${FAKE_ENABLE_FAIL:-}" ]] && { echo "ERROR: [trans] failed to download" >&2; exit 1; }
        [[ " $MLIB " == *" $p "* && ! -e "$SYNCED" ]] && { echo "ERROR: Package '"'"'$p'"'"' not found in repository pool." >&2; exit 2; }
    done
    for p in "$@"; do echo "$p" >>"$DB"; [[ "$p" == void-repo-multilib ]] && touch "$CONF"; done; exit 0 ;;
esac; exit 1'
    fake "$SB/bin" xbps-remove 'echo "xbps-remove $*" >>"$LOG"; shift
for p in "$@"; do grep -qx "$p" "$DB" || exit 2; sed -i "/^$p\$/d" "$DB"
    [[ "$p" == void-repo-multilib ]] && rm -f "$CONF" "$SYNCED"; done'
}
PATH="$SB/bin"

# No red/green/blue of its own (CLAUDE.md rule 2): it sources global_fn.sh,
# then replaces them with plain ones so output is greppable.
# shellcheck source=../scripts/global_fn.sh
source "$DOTS_DIR/scripts/global_fn.sh"
red() { printf 'RED %s\n' "$*"; }
green() { printf '%s\n' "$*"; }
yellow() { green "$@"; }
blue() { green "$@"; }
PACKAGES_DIR="$DOTS_DIR/packages"
# shellcheck source=../scripts/install-pkg-tiers.sh
source "$DOTS_DIR/scripts/install-pkg-tiers.sh"
# shellcheck source=../scripts/install-pkg-repos.sh
source "$DOTS_DIR/scripts/install-pkg-repos.sh"
# shellcheck source=../scripts/uninstall-repos.sh
source "$DOTS_DIR/scripts/uninstall-repos.sh"
# Only multilib runs here: nonfree is tests/pkg-repos.sh, drivers tests/drivers.sh.
repos_add_sublime() { :; }
drivers_install() { :; }
# The GPUs, as drivers_gpus prints them (slot, vendor, device, driver).
drivers_gpus() { printf '%s\n' "${GPUS[@]}"; }
SUDO=() DRY_RUN=0 ASSUME_YES=1

FAILS=0
check() {
    local what="$1"
    shift
    if "$@"; then printf '\033[32m  ok    %s\033[0m\n' "$what"; else
        printf '\033[31m  FAIL  %s\033[0m\n' "$what"
        FAILS=$((FAILS + 1))
    fi
}
said() { grep -qF -- "$1" "$SB/out"; }
logged() { grep -qxF -- "$1" "$LOG"; }
not_logged() { ! grep -qF -- "$1" "$LOG"; }
has() { grep -qx "$1" "$DB"; }
lacks() { ! has "$1"; }
all_listed() {
    local p
    for p in "${LISTED[@]}"; do has "$p" && manifest_rows PACKAGE | grep -qx "PACKAGE	$p" || return 1; done
}
fresh() {
    rm -rf "$SB/state" "$CONF" "$SYNCED"
    printf '%s\n' "$@" >"$DB"
    : >"$LOG"
    FAILED_EXTRA=()
}
: >"$SB/stdin"
install_run() { repos_install >"$SB/out" 2>&1 <"$SB/stdin"; }
uninstall_run() { uninstall_repos >"$SB/out" 2>&1 <"$SB/stdin"; }
mapfile -t LISTED < <(read_pkg_list "$PACKAGES_DIR/multilib/gaming.lst")
AMD=$'0000:c4:00.0\t1002\t1901\tamdgpu'

printf '\033[34m%s\033[0m\n' "==> a fresh install, AMD GPU"
fresh xbps
GPUS=("$AMD")
install_run
check "the list is not empty" test "${#LISTED[@]}" -gt 0
check "enable, sync, the list in one transaction, then the Vulkan driver" \
    test "$(grep -n . "$LOG" | tr '\n' ' ')" = "1:xbps-install -y void-repo-multilib 2:xbps-install -S 3:xbps-install -y ${LISTED[*]} 4:xbps-install -y mesa-vulkan-radeon-32bit "
check "one REPO row, naming multilib" test "$(manifest_rows REPO)" = $'REPO\tpackage\tmultilib\tvoid-repo-multilib'
check "every listed package installed, each a PACKAGE row" all_listed
check "mesa-vulkan-radeon-32bit installed" has mesa-vulkan-radeon-32bit
check "no Intel driver on AMD" lacks mesa-vulkan-intel-32bit
check "nothing failed" test "${#FAILED_EXTRA[@]}" -eq 0

printf '\033[34m%s\033[0m\n' "==> a re-run"
: >"$LOG"
install_run
check "no xbps call at all" test ! -s "$LOG"
check "still one REPO row" test "$(manifest_rows REPO | wc -l)" -eq 1

printf '\033[34m%s\033[0m\n' "==> the Vulkan driver follows the GPU"
fresh xbps
GPUS=($'0000:00:02.0\t8086\t9a49\ti915' $'0000:01:00.0\t10de\t2520\tnouveau')
install_run
check "Intel Broadwell+: mesa-vulkan-intel-32bit" has mesa-vulkan-intel-32bit
check "...and nothing for NVIDIA (report-only)" lacks mesa-vulkan-radeon-32bit
fresh xbps
GPUS=($'0000:00:02.0\t8086\t0166\ti915')
install_run
check "pre-Broadwell Intel: no 32-bit Vulkan driver" not_logged "vulkan-intel"
check "...but the list still installs" all_listed

printf '\033[34m%s\033[0m\n' "==> enabling multilib fails"
fresh xbps
GPUS=("$AMD")
FAKE_ENABLE_FAIL=1 install_run
check "nothing from multilib attempted" not_logged "32bit"
check "the failure is summarised" test "${FAILED_EXTRA[*]}" = void-repo-multilib
check "...and says what it costs" said "32-bit games will not start"

printf '\033[34m%s\033[0m\n' "==> not x86_64"
fresh xbps
FAKE_ARCH=x86_64-musl install_run
check "skipped, saying why" said "multilib exists only for glibc x86_64, not x86_64-musl"
check "no xbps call" test ! -s "$LOG"

printf '\033[34m%s\033[0m\n' "==> --dry-run"
fresh xbps
DRY_RUN=1 install_run
check "no xbps-install at all" test ! -s "$LOG"
check "names the repo" said "(dry-run) would install void-repo-multilib"
check "...the list" said "(dry-run) would install: ${LISTED[0]}"
check "...and the Vulkan driver" said "(dry-run) would install: mesa-vulkan-radeon-32bit"

printf '\033[34m%s\033[0m\n' "==> uninstall: kept while a multilib package is installed"
fresh xbps
install_run
uninstall_run
check "kept, with the reason" said "kept void-repo-multilib — installed packages still come from multilib"
check "...still installed" has void-repo-multilib

printf '\033[34m%s\033[0m\n' "==> uninstall: removed once nothing comes from it"
for p in "${LISTED[@]}" mesa-vulkan-radeon-32bit; do sed -i "/^$p\$/d" "$DB"; done
uninstall_run
check "xbps-remove void-repo-multilib" logged "xbps-remove -y void-repo-multilib"
check "...gone" lacks void-repo-multilib

printf '\033[34m%s\033[0m\n' "==> a nonfree row is not fooled by multilib/nonfree"
fresh xbps void-repo-nonfree
manifest_append_row REPO package nonfree void-repo-nonfree
uninstall_run
check "nonfree never synced, so unused: removed" logged "xbps-remove -y void-repo-nonfree"

echo
if [[ $FAILS -eq 0 ]]; then
    printf '\033[32m%s\033[0m\n' "✓ multilib: added once, 32-bit Vulkan per GPU, reverted only when unused"
else
    printf '\033[31m%s\033[0m\n' "✗ multilib: $FAILS check(s) failed"
    exit 1
fi
