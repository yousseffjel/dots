#!/usr/bin/env bash
# Holds every shell script in the repo to CONTRIBUTING.md's size rule:
# 250 lines per file, 60 per function ("split, don't grow").
#
# The rule was a convention with nothing behind it until 2026-12-04, and by
# then three places had already outgrown it (dwm-brightness, dwm-screenshot,
# and capture() in dwm-lib-screenshot.sh). The fix for a file over the cap is
# a sourced `*-<part>.sh` sibling, as scripts/install-session-*.sh do.
#
# What counts as a shell script: any file under scripts/, config/ or tests/
# whose name ends in .sh or whose first line is a sh/bash shebang. tests/fixtures/
# is skipped: it holds captured real-tool output, not code.
#
# What counts as a function: a line `name() {` (or `function name() {`) that
# ends with the brace, closed by a `}` alone on a line at the same indent. A
# one-line `name() { ...; }` is under any cap and is not matched. A function
# whose closing brace is not at its opening indent is not measured; the check
# below fails if one is found, so the matcher cannot quietly miss a function.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

red() { printf '\033[31m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
blue() { printf '\033[34m%s\033[0m\n' "$*"; }

FILE_CAP=250
FUNC_CAP=60

is_shell() {
    [[ "$1" == *.sh ]] && return 0
    head -n1 "$1" 2>/dev/null | grep -qE '^#!.*[/ ](ba)?sh([[:space:]]|$)'
}

# Prints "<lines> <name>" for each function over the cap, and
# "UNCLOSED <name>" for one whose closing brace was never found.
long_functions() {
    awk -v cap="$FUNC_CAP" '
        function indent(s) { match(s, /^[[:space:]]*/); return RLENGTH }
        name == "" && /^[[:space:]]*(function[[:space:]]+)?[A-Za-z_][A-Za-z0-9_:.-]*[[:space:]]*\(\)[[:space:]]*\{[[:space:]]*$/ {
            name = $0; sub(/^[[:space:]]*(function[[:space:]]+)?/, "", name); sub(/[[:space:]]*\(.*/, "", name)
            start = NR; ind = indent($0); next
        }
        name != "" && /^[[:space:]]*\}[[:space:]]*$/ && indent($0) == ind {
            len = NR - start + 1
            if (len > cap) print len, name
            name = ""
        }
        END { if (name != "") print "UNCLOSED", name }
    ' "$1"
}

FAILS=0
COUNT=0
blue "==> shell scripts: $FILE_CAP lines per file, $FUNC_CAP per function"
while IFS= read -r -d '' f; do
    is_shell "$f" || continue
    COUNT=$((COUNT + 1))
    rel="${f#"$DOTS_DIR"/}"
    lines="$(wc -l <"$f")"
    if ((lines > FILE_CAP)); then
        red "  FAIL  $rel: $lines lines (cap $FILE_CAP) — split into a sourced *-<part>.sh"
        FAILS=$((FAILS + 1))
    fi
    while read -r len fn; do
        [[ -z "$len" ]] && continue
        if [[ "$len" == UNCLOSED ]]; then
            red "  FAIL  $rel: $fn() — no closing brace at its own indent, so it was not measured"
        else
            red "  FAIL  $rel: $fn() is $len lines (cap $FUNC_CAP)"
        fi
        FAILS=$((FAILS + 1))
    done < <(long_functions "$f")
done < <(find "$DOTS_DIR/scripts" "$DOTS_DIR/config" "$DOTS_DIR/tests" \
    -path "$DOTS_DIR/tests/fixtures" -prune -o -type f -print0)

# A scan that found nothing would pass for the wrong reason.
if ((COUNT < 100)); then
    red "  FAIL  only $COUNT shell scripts found — the scan is broken"
    FAILS=$((FAILS + 1))
fi

if [[ $FAILS -gt 0 ]]; then
    red "$FAILS size violation(s)"
    exit 1
fi
green "✓ size caps: $COUNT shell scripts within $FILE_CAP lines, functions within $FUNC_CAP"
