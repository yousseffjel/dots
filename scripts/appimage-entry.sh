#!/usr/bin/env bash
# The .desktop side of scripts/appimage.sh — SOURCED by it, never run alone.
#
# Reads the entry an AppImage carries, derives the menu name, places the icon
# under our own name and renders the entry dwm-apps will list. Split from
# appimage.sh at the 250-line cap; the colour helpers, $TMP, $PREFIX,
# $ICON_DIR and $DRY_RUN are the caller's.

# field <desktop-file> <key> — the key's value in the [Desktop Entry] group.
# [Desktop Action ...] groups carry their own Name/Exec and must not win.
field() {
    [[ -n "$1" && -f "$1" ]] || return 0
    awk -v key="$2" '
        /^[ \t]*\[/ { group = $0; sub(/[ \t]+$/, "", group); next }
        group == "[Desktop Entry]" && index($0, "=") {
            k = substr($0, 1, index($0, "=") - 1); gsub(/[ \t]+/, "", k)
            if (k == key) { v = substr($0, index($0, "=") + 1); sub(/^[ \t]+/, "", v); print v; exit }
        }' "$1"
}

# slug <text> — lowercase, dashes, nothing a file name or desktop id minds.
slug() {
    printf '%s' "${1,,}" | tr -c 'a-z0-9.+' '-' | sed 's/-\{2,\}/-/g; s/^-//; s/-$//'
    echo
}

# name_from_file <file> — the stem with ".AppImage", the architecture and a
# trailing version ("-1.2.3", "-v4.4.26") removed:
# ProtonUp-Qt-2.16.0-x86_64.AppImage -> ProtonUp-Qt.
name_from_file() {
    local stem="${1##*/}"
    stem="${stem%.[aA]pp[iI]mage}"
    sed -E 's/[-_.](x86_64|amd64|i386|aarch64)$//; s/[-_.]v?[0-9][^-_]*([-_].*)?$//' <<<"$stem"
}

# exec_quote <path> — the path as a double-quoted Exec= argument. The spec
# unescapes the value once as a string and once inside the quotes, hence four
# backslashes for one.
exec_quote() {
    local p="$1"
    p="${p//\\/\\\\\\\\}"
    p="${p//\"/\\\"}"
    p="${p//\$/\\\$}"
    p="${p//\`/\\\`}"
    printf '"%s"' "$p"
}

# png_size <file> — "WxH" from the IHDR chunk, or nothing.
png_size() {
    local -a d=()
    read -r -a d < <(od -An -tu4 --endian=big -j16 -N8 -- "$1" 2>/dev/null) || true
    [[ ${#d[@]} -eq 2 && ${d[0]} -gt 0 && ${d[1]} -gt 0 ]] || return 0
    printf '%sx%s\n' "${d[0]}" "${d[1]}"
}

# place_icon <icon-name> <name> — the bundled icon (extracted to
# $TMP/squashfs-root) into the hicolor tree under our name, replacing any
# size an earlier install put there. Sets ICON to the Icon= value, or "".
# shellcheck disable=SC2034 # ICON is the result; appimage.sh reads it
place_icon() {
    local src dest size
    ICON=""
    [[ -n "$1" && -d "$TMP/squashfs-root" ]] || return 0
    src="$(find "$TMP/squashfs-root" -maxdepth 1 \( -name "$1.png" -o -name "$1.svg" \) \
        -type f -print -quit)"
    [[ -n "$src" ]] || return 0
    case "$src" in
        *.svg) dest="$ICON_DIR/scalable/apps/$PREFIX$2.svg" ;;
        *)
            size="$(png_size "$src")"
            [[ -n "$size" ]] || return 0
            dest="$ICON_DIR/$size/apps/$PREFIX$2.png"
            ;;
    esac
    if [[ $DRY_RUN -eq 0 ]]; then
        [[ -d "$ICON_DIR" ]] && find "$ICON_DIR" -path "*/apps/$PREFIX$2.*" -type f -delete
        mkdir -p "${dest%/*}"
        cp -- "$src" "$dest"
    fi
    blue "  icon: $dest"
    ICON="$PREFIX$2"
}

# render_entry <bundled-desktop> <appimage> <display-name> <icon> — the entry.
# Exec keeps only the bundled entry's file/URL code: the rest of its command
# (LD_LIBRARY_PATH=usr/lib enteauth, say) works inside the image alone.
render_entry() {
    local bundled="$1" code key val
    code="$(field "$bundled" Exec | grep -oE '%[fFuU]' | head -n1 || true)"
    printf '[Desktop Entry]\nType=Application\nName=%s\n' "$3"
    for key in GenericName Comment Categories MimeType Keywords StartupWMClass StartupNotify \
        Terminal X-AppImage-Version; do
        val="$(field "$bundled" "$key")"
        [[ -n "$val" ]] && printf '%s=%s\n' "$key" "$val"
    done
    printf 'Exec=%s%s\nTryExec=%s\n' "$(exec_quote "$2")" "${code:+ $code}" "$2"
    [[ -n "$4" ]] && printf 'Icon=%s\n' "$4"
    printf 'X-Dots-AppImage=true\n'
}
