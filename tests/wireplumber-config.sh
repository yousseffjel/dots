#!/usr/bin/env bash
# config/wireplumber/: the WirePlumber fragments symlinks.sh links into
# ~/.config/wireplumber. What is asserted:
#   * symlinks.sh links config/wireplumber;
#   * every fragment parses as SPA JSON (spa-json-dump, from pipewire; the
#     check is skipped where the host has no PipeWire), because WirePlumber
#     logs a parse error and carries on with defaults — nothing else notices;
#   * every fragment's keys are settings WirePlumber 0.5 declares in its
#     wireplumber.settings.schema, read from the installed wireplumber.conf
#     when there is one (an unknown key is silently ignored at runtime).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

red() { printf '\033[31m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
yellow() { printf '\033[33m%s\033[0m\n' "$*"; }
blue() { printf '\033[34m%s\033[0m\n' "$*"; }

PASS=0
FAIL=0
ok() {
    green "  ok: $*"
    PASS=$((PASS + 1))
}
bad() {
    red "  FAIL: $*"
    FAIL=$((FAIL + 1))
}

FRAG_DIR="$DOTS_DIR/config/wireplumber/wireplumber.conf.d"
WP_CONF="${DOTS_WIREPLUMBER_CONF:-/usr/share/wireplumber/wireplumber.conf}"

blue "==> symlinks.sh links config/wireplumber"
# shellcheck disable=SC2016 # the literal source line, not an expansion
if grep -qF '"$CONFIG_DIR/wireplumber:$HOME/.config/wireplumber"' "$DOTS_DIR/scripts/symlinks.sh"; then
    ok "config/wireplumber is in LINKS"
else
    bad "config/wireplumber is missing from symlinks.sh's LINKS"
fi

shopt -s nullglob
frags=("$FRAG_DIR"/*.conf)
shopt -u nullglob
if [[ ${#frags[@]} -eq 0 ]]; then
    bad "no *.conf under config/wireplumber/wireplumber.conf.d/"
fi

blue "==> every fragment parses"
for f in "${frags[@]}"; do
    if ! command -v spa-json-dump >/dev/null 2>&1; then
        yellow "  skip: no spa-json-dump on this host (pipewire)"
        break
    fi
    if spa-json-dump "$f" >/dev/null 2>&1; then
        ok "${f##*/} is valid SPA JSON"
    else
        bad "${f##*/} does not parse: $(spa-json-dump "$f" 2>&1 | head -1)"
    fi
done

blue "==> every setting is one WirePlumber declares"
if [[ ! -r "$WP_CONF" ]]; then
    yellow "  skip: no $WP_CONF on this host (wireplumber)"
else
    for f in "${frags[@]}"; do
        # keys of the wireplumber.settings block: `  name.of.setting = value`
        while IFS= read -r key; do
            if grep -qE "^[[:space:]]+${key//./\\.}[[:space:]]*=[[:space:]]*\\{" "$WP_CONF"; then
                ok "${f##*/}: $key is in wireplumber.settings.schema"
            else
                bad "${f##*/}: $key is not a setting $WP_CONF declares"
            fi
        done < <(awk '/^wireplumber\.settings[[:space:]]*=/{inblk=1; next} inblk && /^}/{inblk=0} inblk && /^[[:space:]]+[a-z][a-z0-9.-]+[[:space:]]*=/{sub(/^[[:space:]]+/,""); sub(/[[:space:]]*=.*/,""); print}' "$f")
    done
fi

echo
if [[ $FAIL -eq 0 ]]; then
    green "wireplumber-config.sh: $PASS checks passed"
else
    red "wireplumber-config.sh: $FAIL of $((PASS + FAIL)) checks failed"
    exit 1
fi
