#!/usr/bin/env bash
# `dots doctor`: the scope K desktop-integration checks (docs/DESKTOP.md) that
# have no older file to live in. Sourced by doctor.sh; same report() contract.
# The keyring has its own file, doctor-keyring.sh.

SOUND_CMD="$DOTS_DIR/config/dwm/bin/dwm-sound"

# session_env_get <VAR> — VAR as the running dwm session has it, read from
# dwm's /proc/<pid>/environ (DOTS_PROC fakes /proc in tests). Not this
# process's environment: the doctor runs in a terminal whose zsh read
# .zshenv itself, so its own copy proves nothing about the session's. Exit 1
# when no dwm of ours is found.
session_env_get() {
    local want="$1" proc="${DOTS_PROC:-/proc}" dir comm entry
    for dir in "$proc"/[0-9]*; do
        [[ -O $dir ]] || continue
        { read -r comm <"$dir/comm"; } 2>/dev/null || continue
        [[ $comm == dwm && -r $dir/environ ]] || continue
        # read -d '', not tr | grep -m1: under pipefail the early grep exit
        # turns a match into a 141.
        while IFS= read -r -d '' entry; do
            [[ $entry == "$want="* ]] && printf '%s\n' "${entry#*=}" && return 0
        done <"$dir/environ"
        return 0
    done
    return 1
}

# Qt theming is a chain, and each link fails silently: the session must carry
# QT_QPA_PLATFORMTHEME (from config/zsh/.zshenv), qt5ct and qt6ct must be
# installed (the plugins it names), and each qt*ct.conf must name a colour
# scheme that the theme engine has rendered.
check_qt() {
    local s=theme value major conf csp
    [[ -n "${DISPLAY:-}" ]] && pgrep -x dwm >/dev/null 2>&1 || return 0
    if ! value="$(session_env_get QT_QPA_PLATFORMTHEME)"; then
        report skip "$s" qt "Qt theme: no dwm process of this user to read the session environment from"
        return 0
    fi
    case "$value" in
        "")
            report warn "$s" qt "the dwm session has no QT_QPA_PLATFORMTHEME, so Qt apps ignore qt5ct/qt6ct — config/zsh/.zshenv sets it: log out and back in"
            return 0
            ;;
        qt5ct | qt6ct) ;;
        *)
            report skip "$s" qt "QT_QPA_PLATFORMTHEME is $value, set outside dots — Qt apps are not themed from the wallpaper"
            return 0
            ;;
    esac
    for major in 5 6; do
        # The variable names a plugin the package ships: without it Qt falls
        # back to its own light style, however good the confs are. Found on
        # a laptop installed before qt5ct/qt6ct joined desktop.lst (2026-11-20).
        if ! xbps-query "qt${major}ct" >/dev/null 2>&1; then
            report warn "$s" qt "qt${major}ct is not installed, so Qt$major apps cannot load the qt${major}ct plugin and open light and unthemed — sudo xbps-install -S qt${major}ct"
            return 0
        fi
        conf="${XDG_CONFIG_HOME:-$HOME/.config}/qt${major}ct/qt${major}ct.conf"
        if [[ ! -f "$conf" ]]; then
            report warn "$s" qt "no $conf, so Qt$major apps get no colours — re-run the installer: scripts/install-void.sh --only-restore"
            return 0
        fi
        csp="$(sed -n 's/^color_scheme_path=//p' "$conf")"
        csp="${csp/#\~/$HOME}"
        if [[ -z "$csp" || ! -f "$csp" ]]; then
            report warn "$s" qt "$conf names no colour scheme that exists (${csp:-none}) — dots wallpaper --random, or dots theme dark, renders it"
            return 0
        fi
    done
    report ok "$s" qt "Qt apps are themed: QT_QPA_PLATFORMTHEME=$value, and qt5ct and qt6ct both name an existing colour scheme"
}

# Desktop sounds (dwm-sound): the switch, the player, the theme, and the dunst
# rule that plays the notification sound. That rule arrives with the
# generated dunstrc, which an existing install only gets at its next
# wallpaper or theme change.
check_sounds() {
    local s=session dunstrc="${XDG_CONFIG_HOME:-$HOME/.config}/dunst/dunstrc"
    # check_session reported the skip for this section.
    [[ -n "${DISPLAY:-}" ]] && pgrep -x dwm >/dev/null 2>&1 || return 0
    if [[ "$("$SOUND_CMD" status 2>/dev/null || true)" == off ]]; then
        report ok "$s" sounds "desktop sounds are off by choice — dwm-sound on turns them back on"
    elif ! command -v pw-play >/dev/null 2>&1; then
        report warn "$s" sounds "no pw-play (packages/desktop.lst: pipewire), so the desktop makes no sound"
    elif ! "$SOUND_CMD" --file service-login >/dev/null 2>&1; then
        report warn "$s" sounds "no freedesktop sound theme (packages/desktop.lst: sound-theme-freedesktop), so the desktop makes no sound"
    elif [[ -f "$dunstrc" ]] && ! grep -qx '    script = dwm-sound-notify' "$dunstrc"; then
        report warn "$s" sounds "$dunstrc predates notification sounds — dots wallpaper --random, or dots theme dark, regenerates it"
    else
        report ok "$s" sounds "desktop sounds are on: login, notifications, volume keys and screenshots"
    fi
}

# Game mode (dwm-power game, dwm-lib-game.sh) left on costs the compositor,
# the idle lock and every pop-up; its state file is the record. GameMode's
# own side: gamemoded installed (packages/extra.lst) and its config deployed,
# or Lutris cannot enter the mode by itself.
check_game_mode() {
    local s=session state ini since
    # Per session, like the rest of the section: nothing to say without X.
    [[ -n "${DISPLAY:-}" ]] || return 0
    state="${XDG_STATE_HOME:-$HOME/.local/state}/dots/game-mode/state"
    ini="${XDG_CONFIG_HOME:-$HOME/.config}/gamemode.ini"
    if [[ -f "$state" ]]; then
        since="$(sed -n 's/^since=//p' "$state" | head -n1)"
        report warn "$s" game-mode "game mode is on${since:+ since $since}: no compositor, no idle lock, pop-ups held — dwm-power game off"
    else
        report ok "$s" game-mode "game mode is off"
    fi
    if ! command -v gamemoded >/dev/null 2>&1; then
        report skip "$s" gamemode "gamemode is not installed: a game cannot enter game mode by itself, only Super+Shift+p does — sudo xbps-install gamemode"
    elif [[ ! -f "$ini" ]]; then
        report warn "$s" gamemode "no $ini: GameMode runs, but no game enters game mode — scripts/install-void.sh --only-restore"
    else
        report ok "$s" gamemode "gamemode is installed and $ini hooks it to game mode"
    fi
}
