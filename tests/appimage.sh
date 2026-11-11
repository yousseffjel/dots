#!/usr/bin/env bash
# Exercises scripts/appimage.sh (`dots appimage`) against a FAKE AppImage: a
# bash script that answers `--appimage-extract <pattern>` the way the real
# runtime does (matching top-level files into ./squashfs-root) and records
# its arguments when launched. No real AppImage runs in CI.
#
# Checked, in a sandboxed HOME on a sealed PATH:
#   * install moves the file to ~/Applications/<name>.AppImage, makes it
#     executable, places the icon by its PNG size under our own name and
#     writes an entry whose Exec is the quoted real path plus the bundled
#     file code only (no LD_LIBRARY_PATH=..., which works inside the image);
#   * dwm-apps lists the entry by its Name and launching it runs the file;
#   * a re-run on the installed file changes no byte; a newer file replaces
#     the old one under the same name; --name overrides the derived one;
#   * the name falls back to the file stem minus version and architecture;
#   * list, remove (file + entry + icon), remove of an unknown name, a
#     non-AppImage, a missing file and --dry-run.
set -euo pipefail

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTS_DIR="$(cd "$TEST_DIR/.." && pwd)"
SUT="$DOTS_DIR/scripts/appimage.sh"
APPS_SUT="$DOTS_DIR/config/dwm/bin/dwm-apps"
# shellcheck source=lib/sealed-path.sh
source "$TEST_DIR/lib/sealed-path.sh"

red() { printf '\033[31m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
blue() { printf '\033[34m%s\033[0m\n' "$*"; }

SB="$(mktemp -d)"
trap 'rm -rf -- "$SB"' EXIT
export HOME="$SB/home" XDG_DATA_HOME="$SB/home/.local/share" XDG_CONFIG_HOME="$SB/home/.config"
export XDG_STATE_HOME="$SB/home/.local/state" XDG_CACHE_HOME="$SB/home/.cache"
mkdir -p "$HOME/Downloads"
APPS="$XDG_DATA_HOME/applications"
ICONS="$XDG_DATA_HOME/icons/hicolor"
LOG="$SB/log.txt"

seal_path "$SB/real" bash awk sed grep tr head tail od find sort cut paste mktemp \
    mkdir mv cp rm chmod cat dirname sh md5sum wc
# shellcheck disable=SC2016
fake "$SB/real" update-desktop-database 'printf "udd %s\n" "$@" >>"$LOG"'
# shellcheck disable=SC2016
fake "$SB/real" dmenu 'cat >"$SB/menu.txt"; [ -n "$PICK" ] || exit 1; grep -m1 -xF -- "$PICK" "$SB/menu.txt"'
fake "$SB/real" ldconfig 'echo "	libfuse.so.2 (libc6,x86-64) => /usr/lib/libfuse.so.2"'
# The validator is optional (desktop-file-utils); linked in when the host has it.
dfv="$(type -P desktop-file-validate || true)"
[[ -n "$dfv" ]] && ln -sf "$dfv" "$SB/real/desktop-file-validate"
export PATH="$SB/real" SB LOG

# mk_appimage <path> <version> [nodesktop] — the fake runtime. The icon is a
# PNG header alone: its IHDR says 64x64, which is all place_icon reads.
mk_appimage() {
    local path="$1" ver="$2" nodesk="${3:-}"
    cat >"$path" <<FAKE
#!$(type -P bash)
# fake AppImage v$ver
if [[ "\${1:-}" == --appimage-extract ]]; then
    pat="\${2:-*}"; mkdir -p squashfs-root
    [[ -z "$nodesk" && foo.desktop == \$pat ]] && printf '%s\n' '[Desktop Entry]' 'Type=Application' \\
        'Name=Foo App' 'Exec=LD_LIBRARY_PATH=usr/lib foo %U' 'Icon=foo' 'Categories=Utility;' \\
        'MimeType=x-scheme-handler/foo;' 'StartupWMClass=foo' 'X-AppImage-Version=$ver' \\
        '[Desktop Action new]' 'Name=New Window' 'Exec=foo --new' >squashfs-root/foo.desktop
    [[ -z "$nodesk" && foo.png == \$pat ]] && printf '\\x89PNG\\r\\n\\x1a\\n\\x00\\x00\\x00\\x0dIHDR\\x00\\x00\\x00\\x40\\x00\\x00\\x00\\x40\\x08\\x06' >squashfs-root/foo.png
    exit 0
fi
printf 'ran v$ver %s\n' "\$*" >>"$LOG"
FAKE
}

FAILS=0
check() {
    local what="$1"
    shift
    if "$@"; then green "  ok    $what"; else
        red "  FAIL  $what"
        FAILS=$((FAILS + 1))
    fi
}
run() {
    RC=0
    OUT="$(DOTS_CMD="dots appimage" bash "$SUT" "$@" 2>&1)" || RC=$?
}
tree_sum() { (cd "$HOME" && find . -type f -printf '%p %m\n' -exec cat {} + | sort | md5sum); }
has() { grep -qF -- "$1" "$2"; }

blue "install"
mk_appimage "$HOME/Downloads/Foo-App-1.2.3-x86_64.AppImage" 1.2.3
run install "$HOME/Downloads/Foo-App-1.2.3-x86_64.AppImage"
check "exits 0" test "$RC" -eq 0
DEST="$HOME/Applications/foo-app.AppImage"
ENTRY="$APPS/appimage-foo-app.desktop"
check "moved to ~/Applications/<name>.AppImage, executable" test -x "$DEST"
check "the download is gone" test ! -e "$HOME/Downloads/Foo-App-1.2.3-x86_64.AppImage"
check "entry written" test -f "$ENTRY"
check "Name from the bundled entry" has "Name=Foo App" "$ENTRY"
check "Exec is the quoted real path plus the file code" has "Exec=\"$DEST\" %U" "$ENTRY"
check "the bundled command is not kept" bash -c "! grep -q LD_LIBRARY_PATH '$ENTRY'"
check "TryExec is the real path" has "TryExec=$DEST" "$ENTRY"
check "Categories, MimeType, WMClass and version kept" bash -c \
    "grep -q '^Categories=Utility;' '$ENTRY' && grep -q '^MimeType=x-scheme-handler/foo;' '$ENTRY' \
    && grep -q '^StartupWMClass=foo' '$ENTRY' && grep -q '^X-AppImage-Version=1.2.3' '$ENTRY'"
check "the action group's Name did not win" bash -c "! grep -q 'New Window' '$ENTRY'"
check "icon placed by its size, under our name" test -f "$ICONS/64x64/apps/appimage-foo-app.png"
check "Icon= names it" has "Icon=appimage-foo-app" "$ENTRY"
check "update-desktop-database ran on the dir" has "udd $APPS" "$LOG"
if command -v desktop-file-validate >/dev/null 2>&1; then
    check "desktop-file-validate accepts the entry" desktop-file-validate "$ENTRY"
fi

blue "dwm-apps lists and launches it"
: >"$LOG"
PICK="Foo App" XDG_DATA_DIRS="$SB/none" XDG_CURRENT_DESKTOP=dots DWM_APPS_EXTRA_DIRS="" \
    bash "$APPS_SUT" >/dev/null 2>&1 || true
check "listed by Name" grep -qxF "Foo App" "$SB/menu.txt"
check "launching ran the AppImage with no field codes" grep -qx "ran v1.2.3 " "$LOG"

blue "re-run and update"
before="$(tree_sum)"
run install "$DEST"
check "re-run on the installed file exits 0" test "$RC" -eq 0
check "re-run says the entry is unchanged" grep -q "unchanged" <<<"$OUT"
check "re-run changes no byte" test "$(tree_sum)" == "$before"
mk_appimage "$HOME/Downloads/Foo-App-2.0.0-x86_64.AppImage" 2.0.0
run install "$HOME/Downloads/Foo-App-2.0.0-x86_64.AppImage"
check "a newer file replaces the old under the same name" grep -q "fake AppImage v2.0.0" "$DEST"
check "it said so" grep -q "replacing" <<<"$OUT"
check "the entry carries the new version" has "X-AppImage-Version=2.0.0" "$ENTRY"
check "still one entry and one icon" test "$(find "$APPS" "$ICONS" -name 'appimage-*' -type f | wc -l)" -eq 2

blue "names"
mk_appimage "$HOME/Downloads/Bar-Baz-v2.0-x86_64.AppImage" 2.0 nodesktop
run install "$HOME/Downloads/Bar-Baz-v2.0-x86_64.AppImage"
check "no bundled entry: name from the stem minus version and arch" test -x "$HOME/Applications/bar-baz.AppImage"
check "display name is the stem" has "Name=Bar-Baz" "$APPS/appimage-bar-baz.desktop"
check "no Icon= without an icon" bash -c "! grep -q '^Icon=' '$APPS/appimage-bar-baz.desktop'"
mk_appimage "$HOME/Downloads/Foo-App-3.0.0.AppImage" 3.0.0
run install "$HOME/Downloads/Foo-App-3.0.0.AppImage" --name foo3
check "--name sets the file and entry name" bash -c "test -x '$HOME/Applications/foo3.AppImage' && test -f '$APPS/appimage-foo3.desktop'"
check "while the display name stays the app's" has "Name=Foo App" "$APPS/appimage-foo3.desktop"

blue "list"
run list
check "lists every installed name with its version and path" bash -c \
    "grep -q '^foo-app  *2.0.0  *ok  *$DEST' <<<'$OUT' && grep -q '^bar-baz  *-  *ok ' <<<'$OUT' && grep -q '^foo3 ' <<<'$OUT'"
rm -f "$HOME/Applications/foo3.AppImage"
run list
check "a deleted file shows as MISSING" grep -q '^foo3  *3.0.0  *MISSING' <<<"$OUT"

blue "remove"
run remove foo-app
check "exits 0" test "$RC" -eq 0
check "file, entry and icon gone" bash -c "! test -e '$DEST' && ! test -e '$ENTRY' && ! test -e '$ICONS/64x64/apps/appimage-foo-app.png'"
check "the others are untouched" test -x "$HOME/Applications/bar-baz.AppImage"
run remove foo-app
check "an unknown name exits 1 and names what is installed" bash -c "test $RC -eq 1 && grep -q 'bar-baz' <<<'$OUT'"

blue "refusals and dry-run"
printf 'hello\n' >"$HOME/Downloads/notes.txt"
run install "$HOME/Downloads/notes.txt"
check "a non-AppImage exits 1" test "$RC" -eq 1
run install "$HOME/Downloads/nope.AppImage"
check "a missing file exits 1" test "$RC" -eq 1
mk_appimage "$HOME/Downloads/Foo-App-4.0.0-x86_64.AppImage" 4.0.0
before="$(tree_sum)"
run install "$HOME/Downloads/Foo-App-4.0.0-x86_64.AppImage" --dry-run
check "--dry-run exits 0 and names the move" bash -c "test $RC -eq 0 && grep -q 'move:' <<<'$OUT'"
check "--dry-run changes no byte" test "$(tree_sum)" == "$before"
run remove bar-baz --dry-run
check "remove --dry-run leaves the app" test -x "$HOME/Applications/bar-baz.AppImage"
run frobnicate
check "an unknown action exits 1" test "$RC" -eq 1
run --help
check "--help names the dispatcher" grep -q '^usage: dots appimage install' <<<"$OUT"

blue "libfuse"
fake "$SB/real" ldconfig ':'
run install "$HOME/Downloads/Foo-App-4.0.0-x86_64.AppImage"
check "no libfuse.so.2: install warns and names the package" grep -q 'libfuse.so.2.*xbps-install -S fuse' <<<"$OUT"

if [[ $FAILS -eq 0 ]]; then green "appimage: PASS"; else
    red "appimage: $FAILS FAIL(s)"
    exit 1
fi
