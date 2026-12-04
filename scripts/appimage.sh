#!/usr/bin/env bash
# Install, list and remove AppImages so they show in the Super+space menu.
#
# usage: appimage.sh install <file> [--name <name>] [--dry-run]
#        appimage.sh list
#        appimage.sh remove <name> [--dry-run]
#
# dwm-apps (Super+space) lists the .desktop entries under
# ~/.local/share/applications, so an AppImage is "installed" once it has one.
# `install` MOVES the file to ~/Applications/<name>.AppImage (no version in
# the name, so a newer file installed later replaces it and the entry stays),
# makes it executable, reads the app's own .desktop entry and icon out of it
# (`--appimage-extract`, no FUSE needed), and writes:
#   ~/.local/share/applications/appimage-<name>.desktop   the menu entry
#   ~/.local/share/icons/hicolor/<size>/apps/appimage-<name>.<ext>   the icon
# The bundled Exec= only works inside the image, so Exec is rewritten to the
# real path and keeps the entry's file/URL code (%U). Name, categories, MIME
# types and the window class are kept, so Thunar's "Open with" and link
# handlers work as the app intended. <name> comes from the bundled Name
# (lowercase, dashes), or from the file name with its version stripped;
# --name overrides it. A re-run with the same file changes nothing.
#
# `remove <name>` deletes those three paths. `list` shows what is installed.
# Nothing here goes in the install manifest: these are the user's apps, and
# `dots uninstall` leaves them alone.
#
# Trust: `--appimage-extract` runs the AppImage's own runtime, and the app
# runs unsandboxed afterwards, so install only files you would run anyway.
# Running one needs libfuse.so.2 (the `fuse` package, extra.lst); without it
# the newer runtimes extract themselves on every start and the older ones
# fail, so a missing library is reported, once, on install.
#
# DOTS_APPIMAGE_DIR overrides ~/Applications (tests).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# Colour helpers.
# shellcheck source=global_fn.sh
source "$DOTS_DIR/scripts/global_fn.sh"
# field, slug, name_from_file, exec_quote, place_icon, render_entry.
# shellcheck source=appimage-entry.sh
source "$SCRIPT_DIR/appimage-entry.sh"

APP_DIR="${DOTS_APPIMAGE_DIR:-$HOME/Applications}"
APPS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
ICON_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor"
PREFIX="appimage-"
DRY_RUN=0
NAME=""
ACTION=""
TARGET=""

usage() {
    sed -n '4,6p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' \
        | sed "s|appimage\.sh|${DOTS_CMD:-appimage.sh}|g"
}

while (($#)); do
    case "$1" in
        -h | --help)
            usage
            exit 0
            ;;
        --dry-run) DRY_RUN=1 ;;
        --name)
            [[ -n "${2:-}" ]] || {
                red "--name needs a value"
                exit 1
            }
            NAME="$2"
            shift
            ;;
        -*)
            red "unknown argument: $1"
            exit 1
            ;;
        *)
            if [[ -z "$ACTION" ]]; then ACTION="$1"; elif [[ -z "$TARGET" ]]; then TARGET="$1"; else
                red "unexpected argument: $1"
                exit 1
            fi
            ;;
    esac
    shift
done

TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT

# A regular file whose name says AppImage, or whose bytes do (offset 8: "AI").
is_appimage() {
    [[ -f "$1" ]] || return 1
    [[ "${1,,}" == *.appimage ]] && return 0
    [[ "$(head -c 10 -- "$1" 2>/dev/null | tail -c 2)" == "AI" ]]
}

# extract <file> <pattern> — the matching top-level files, into $TMP/squashfs-root.
extract() {
    (cd "$TMP" && "$1" --appimage-extract "$2" >/dev/null 2>&1) || true
}

# write_if_changed <path> <content> — a byte-identical file is left alone.
write_if_changed() {
    if [[ -f "$1" ]] && [[ "$(cat "$1")" == "$2" ]]; then
        green "  entry: $1 (unchanged)"
        return 0
    fi
    [[ $DRY_RUN -eq 0 ]] && {
        mkdir -p "${1%/*}"
        printf '%s\n' "$2" >"$1"
    }
    blue "  entry: $1"
}

refresh_database() {
    [[ $DRY_RUN -eq 0 ]] || return 0
    command -v update-desktop-database >/dev/null 2>&1 || return 0
    update-desktop-database "$APPS_DIR" 2>/dev/null || true
}

install_cmd() {
    local file="$1" bundled display name dest
    is_appimage "$file" || {
        red "not an AppImage: $file"
        exit 1
    }
    file="$(cd "$(dirname "$file")" && pwd)/${file##*/}"
    if [[ ! -x "$file" ]]; then
        if [[ $DRY_RUN -eq 0 ]]; then chmod u+x -- "$file"; else
            yellow "  $file is not executable: dry-run cannot read its name and icon"
        fi
    fi
    # Both extractions before the move: afterwards the file is elsewhere.
    [[ -x "$file" ]] && extract "$file" '*.desktop'
    bundled="$(find "$TMP" -mindepth 2 -maxdepth 2 -name '*.desktop' -type f | sort | head -n1)"
    [[ -n "$bundled" ]] && extract "$file" "$(field "$bundled" Icon).*"
    display="$(field "$bundled" Name)"
    [[ -n "$display" ]] || display="$(name_from_file "$file")"
    name="${NAME:-$(slug "$display")}"
    [[ -n "$name" ]] || {
        red "cannot derive a name from $file — pass --name"
        exit 1
    }
    dest="$APP_DIR/$name.AppImage"
    if [[ "$file" != "$dest" ]]; then
        [[ -e "$dest" ]] && yellow "  replacing $dest"
        blue "  move: $file -> $dest"
        [[ $DRY_RUN -eq 0 ]] && {
            mkdir -p "$APP_DIR"
            mv -f -- "$file" "$dest"
        }
    else
        green "  already in place: $dest"
    fi
    place_icon "$(field "$bundled" Icon)" "$name"
    write_if_changed "$APPS_DIR/$PREFIX$name.desktop" "$(render_entry "$bundled" "$dest" "$display" "$ICON")"
    refresh_database
    if command -v ldconfig >/dev/null 2>&1 && ! ldconfig -p 2>/dev/null | grep -q 'libfuse\.so\.2'; then
        yellow "  libfuse.so.2 is not installed; AppImages need it to run: sudo xbps-install -S fuse"
    fi
    green "installed $display as '$name' — it is in the Super+space menu now"
}

# entries — "<name>\t<entry path>" for every entry this script wrote.
entries() {
    local f
    for f in "$APPS_DIR/$PREFIX"*.desktop; do
        [[ -f "$f" ]] || continue
        [[ "$(field "$f" X-Dots-AppImage)" == "true" ]] || continue
        f="${f##*/}"
        f="${f#"$PREFIX"}"
        printf '%s\t%s\n' "${f%.desktop}" "$APPS_DIR/$PREFIX$f"
    done
}

list_cmd() {
    local name entry file ver state
    while IFS=$'\t' read -r name entry; do
        file="$(field "$entry" TryExec)"
        ver="$(field "$entry" X-AppImage-Version)"
        state="ok"
        [[ -x "$file" ]] || state="MISSING"
        printf '%-20s %-10s %-8s %s\n' "$name" "${ver:--}" "$state" "$file"
    done < <(entries)
}

remove_cmd() {
    local name="$1" entry file
    entry="$(entries | awk -F'\t' -v n="$name" '$1 == n { print $2 }')"
    if [[ -z "$entry" ]]; then
        red "no AppImage named '$name' is installed"
        yellow "  installed: $(entries | cut -f1 | paste -sd' ' | grep . || echo '(none)')"
        exit 1
    fi
    file="$(field "$entry" TryExec)"
    blue "  remove: $file"
    blue "  remove: $entry"
    [[ -d "$ICON_DIR" ]] && find "$ICON_DIR" -path "*/apps/$PREFIX$name.*" -type f \
        -printf '  remove: %p\n'
    [[ $DRY_RUN -eq 0 ]] || return 0
    rm -f -- "$file" "$entry"
    [[ -d "$ICON_DIR" ]] && find "$ICON_DIR" -path "*/apps/$PREFIX$name.*" -type f -delete
    refresh_database
    green "removed '$name'"
}

case "$ACTION" in
    install)
        [[ -n "$TARGET" ]] || {
            red "install needs a file"
            usage
            exit 1
        }
        install_cmd "$TARGET"
        ;;
    list) list_cmd ;;
    remove)
        [[ -n "$TARGET" ]] || {
            red "remove needs a name"
            usage
            exit 1
        }
        remove_cmd "$TARGET"
        ;;
    "")
        usage
        exit 1
        ;;
    *)
        red "unknown action: $ACTION"
        usage
        exit 1
        ;;
esac
