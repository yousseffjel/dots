#!/usr/bin/env bash
# App-config deployment for the "restore" stage — Thunar, the Xfce helper
# defaults, the xdg mime defaults, and the dconf colour-scheme preference. Sourced by install-restore.sh only,
# never standalone: every function here assumes the caller has already
# `set -euo pipefail`, sourced global_fn.sh (for manifest_has_path() /
# manifest_append_row()), and set DOTS_DIR/DRY_RUN plus the red/green/
# yellow/blue helpers.
#
# usage: source "$SCRIPT_DIR/install-restore-apps.sh"; restore_apps
#
# Everything here is COPIED, never symlinked, for the same reason
# config/dunst and config/picom are (see install-restore-theme.sh): the
# programs rewrite these files in place. Thunar rewrites uca.xml when
# custom actions are edited in the GUI, xfce4-mime-settings rewrites
# helpers.rc, and GIO/`xdg-mime default`/Thunar's "Set Default" all rewrite
# mimeapps.list. A symlink would send every one of those writes into this
# git repo. config/thunar and config/xfce4 must therefore stay out of
# scripts/symlinks.sh.
#
# Note the capital T: Thunar reads $XDG_CONFIG_HOME/Thunar/, not thunar/.
# The repo directory is lowercase to match every other config/ entry.

# `manifest_has_path APP <path>` answers "did we create this file?" — only
# files this installer actually CREATES get a manifest row, so a pre-existing
# file we deliberately left alone is never registered and uninstall never
# deletes config we promised not to touch. See global_fn.sh for why the
# lookup is a read loop and not a `grep -q` pipeline.

# Unlike the theme files, nothing regenerates these later, so a
# pre-existing target that we skip stays the user's own indefinitely — no
# backup is needed here, where install-restore-theme.sh needs one.
#
# One exception, for a file whose shipped contents change: a copy we deployed
# (manifest-claimed) that is byte-identical to SOME committed version of its
# source was never edited, so it is replaced with the current one. That is
# how an existing install gets new defaults in mimeapps.list. Anything else,
# including a claimed copy you edited, is still left alone.
deploy_app_file() {
    local src="$1" dst="$2" rel="${1#"$DOTS_DIR"/}"
    if [[ $DRY_RUN -eq 1 ]]; then
        blue "  (dry-run) would deploy $dst"
        return 0
    fi
    if [[ -e "$dst" ]]; then
        if manifest_has_path APP "$dst" && [[ "$(<"$src")" != "$(<"$dst")" ]] \
            && file_matches_history "$dst" "$rel"; then
            cp "$src" "$dst"
            green "updated $dst (unedited copy of an older $rel)"
        elif manifest_has_path APP "$dst"; then
            green "ok      $dst already deployed by us"
        else
            green "ok      $dst exists (left untouched, not tracked for removal)"
        fi
        return 0
    fi
    mkdir -p "$(dirname "$dst")"
    cp "$src" "$dst"
    manifest_append_row APP app "$dst"
    green "wrote   $dst"
}

# Rebuilds the mimeinfo cache so Thunar's "Open With" list picks up
# dots-nvim.desktop. Defaults in mimeapps.list are read directly by GIO and
# work without this; only the menu listing needs the cache. Best-effort:
# desktop-file-utils arrives as a Thunar dependency, but this must not be
# the thing that fails an install if it ever stops being one.
#
# The cache it writes is claimed as an APP row only when THIS run created it.
# Unclaimed, it was the one file a restore -> uninstall round trip left
# behind (tests/install-uninstall-symmetry.sh); a cache that already existed
# belongs to whatever else lives in that directory and is never claimed.
apps_update_desktop_db() {
    local app_dir="$1"
    local cache="$app_dir/mimeinfo.cache" had_cache=0
    if [[ $DRY_RUN -eq 1 ]]; then
        blue "  (dry-run) would refresh the desktop database in $app_dir"
        return 0
    fi
    if ! command -v update-desktop-database >/dev/null 2>&1; then
        yellow "skip    update-desktop-database not found — Thunar's \"Open With\" list may not show Neovim until it is run"
        return 0
    fi
    [[ -e "$cache" ]] && had_cache=1
    if update-desktop-database "$app_dir" 2>/dev/null; then
        green "ok      refreshed desktop database"
        if [[ $had_cache -eq 0 && -e "$cache" ]]; then
            manifest_append_row APP app "$cache"
        fi
    else
        yellow "warn    update-desktop-database failed on $app_dir — non-fatal"
    fi
}

# Thunar 4.20 keeps preferences in the xfconf "thunar" channel, NOT in
# thunarrc — that file is only read once, when xfconf has no /last-view,
# and is skipped entirely thereafter (upstream thunar-preferences.c). So
# the shipped config/thunar/thunarrc alone would be inert on any machine
# where Thunar has already run. This pass is what actually applies them.
#
# Format: property|type|value. Enum values are the C identifier, which is
# what xfconf stores — confirmed against a live thunar.xml, which holds
# e.g. THUNAR_ZOOM_LEVEL_100_PERCENT rather than the "100%" nick.
# Keep in sync with config/thunar/thunarrc, whose keys are the CamelCase
# GParamSpec nick of these same properties.
THUNAR_PREFS=(
    "/last-view|string|ThunarDetailsView"
    "/last-side-pane|string|THUNAR_SIDEPANE_TYPE_SHORTCUTS"
    "/misc-single-click|bool|false"
    "/misc-folders-first|bool|true"
    "/misc-date-style|string|THUNAR_DATE_STYLE_YYYYMMDD"
    "/misc-thumbnail-mode|string|THUNAR_THUMBNAIL_MODE_ONLY_LOCAL"
    "/misc-volume-management|bool|true"
    "/misc-exec-shell-scripts-by-default|string|THUNAR_EXECUTE_SHELL_SCRIPT_NEVER"
    "/misc-file-size-binary|bool|true"
    "/misc-confirm-move-to-trash|bool|true"
    "/misc-confirm-close-multiple-tabs|bool|true"
)

# Only sets a property that is not already present. A value the user chose
# in Thunar's own preferences dialog is theirs, and an installer re-run
# must not silently revert it — the same no-clobber rule deploy_app_file
# applies to whole files, applied here per property. The practical effect
# on a machine where Thunar has run before is that /last-view (which
# Thunar writes on its own, recording the view you left it in) is kept,
# while the preferences nothing has ever set are applied.
apps_xfconf_prefs() {
    if [[ $DRY_RUN -eq 1 ]]; then
        blue "  (dry-run) would apply ${#THUNAR_PREFS[@]} Thunar preferences via xfconf-query"
        return 0
    fi
    if ! command -v xfconf-query >/dev/null 2>&1; then
        yellow "skip    xfconf-query not found — Thunar preferences left to thunarrc's one-time migration"
        return 0
    fi
    # xfconf-query needs a session bus to reach xfconfd. On a headless
    # server install there is none, and every call below would fail one at
    # a time with the same error; check once instead.
    if ! xfconf-query -c thunar -l >/dev/null 2>&1; then
        yellow "skip    no session D-Bus (headless install?) — Thunar preferences not applied."
        yellow "        They will apply from thunarrc the first time Thunar runs, or re-run"
        yellow "        scripts/install-void.sh --only-restore from inside an X session."
        return 0
    fi

    local entry prop ptype value set_count=0 kept_count=0
    for entry in "${THUNAR_PREFS[@]}"; do
        IFS='|' read -r prop ptype value <<<"$entry"
        if xfconf-query -c thunar -p "$prop" >/dev/null 2>&1; then
            kept_count=$((kept_count + 1))
            continue
        fi
        if xfconf-query -c thunar -p "$prop" -n -t "$ptype" -s "$value" 2>/dev/null; then
            set_count=$((set_count + 1))
        else
            yellow "warn    could not set $prop"
        fi
    done
    green "ok      Thunar preferences: $set_count set, $kept_count already had a value (left alone)"
}

# dconf keys this installer sets, as key|GVariant value. color-scheme is what
# xdg-desktop-portal-gtk's Settings portal serves as org.freedesktop.appearance
# color-scheme — it reads GSettings and nothing else — and what libadwaita
# apps, Firefox, Chromium and Electron consult for dark mode. The theming
# engine is dark-only, so the value is fixed.
DCONF_PREFS=(
    "/org/gnome/desktop/interface/color-scheme|'prefer-dark'"
)

# Unlike the xfconf pass above, these ARE undone by uninstall, which is why a
# key is written only when it is unset: then there was no earlier value to
# lose. The DCONF manifest row records what was written, and uninstall resets
# the key only while it still holds that value. A key with any value at all —
# even 'default', which someone may have chosen — is the user's and is never
# touched.
apps_dconf_prefs() {
    if [[ $DRY_RUN -eq 1 ]]; then
        blue "  (dry-run) would set ${#DCONF_PREFS[@]} dconf key(s) that are still unset"
        return 0
    fi
    if ! command -v dconf >/dev/null 2>&1; then
        yellow "skip    dconf not found — portal apps keep their own light/dark choice"
        return 0
    fi
    local entry key value current
    for entry in "${DCONF_PREFS[@]}"; do
        IFS='|' read -r key value <<<"$entry"
        # Also what makes a re-run a no-op: after our own write the key is
        # no longer unset.
        current="$(dconf read "$key" 2>/dev/null || true)"
        if [[ -n "$current" ]]; then
            green "ok      $key is $current (left alone)"
        elif dconf_cmd write "$key" "$value"; then
            manifest_append_row DCONF dconf "$key" "$value"
            green "set     $key = $value"
        else
            yellow "skip    $key — no session bus and no dbus-run-session (dbus-daemon)."
            yellow "        Re-run scripts/install-void.sh --only-restore from inside X."
        fi
    done
}

restore_apps() {
    blue "==> deploying app configs"
    local conf_home data_home
    conf_home="${XDG_CONFIG_HOME:-$HOME/.config}"
    data_home="${XDG_DATA_HOME:-$HOME/.local/share}"

    deploy_app_file "$DOTS_DIR/config/thunar/thunarrc" "$conf_home/Thunar/thunarrc"
    deploy_app_file "$DOTS_DIR/config/thunar/uca.xml" "$conf_home/Thunar/uca.xml"
    deploy_app_file "$DOTS_DIR/config/xfce4/helpers.rc" "$conf_home/xfce4/helpers.rc"
    deploy_app_file "$DOTS_DIR/config/mimeapps.list" "$conf_home/mimeapps.list"
    deploy_app_file "$DOTS_DIR/config/applications/dots-nvim.desktop" \
        "$data_home/applications/dots-nvim.desktop"
    deploy_app_file "$DOTS_DIR/config/applications/dots-st.desktop" \
        "$data_home/applications/dots-st.desktop"
    # gamemoded reads $XDG_CONFIG_HOME/gamemode.ini — a file, not a directory,
    # so symlinks.sh (directories only) cannot link it. Its hooks enter and
    # leave game mode around a game (config/gamemode/gamemode.ini).
    deploy_app_file "$DOTS_DIR/config/gamemode/gamemode.ini" "$conf_home/gamemode.ini"

    # Re-paint the wallpaper and put the brightness back after every
    # autorandr switch. Copied like the rest, for a different reason:
    # `autorandr --save` writes profiles into this directory, so
    # config/autorandr must never be linked. autorandr skips a hook that is
    # not executable; cp keeps the repo file's mode, and the chmod makes that
    # explicit — on our own copy only, never the user's.
    # Globbed, not named: a third hook is deployed with no edit here.
    local src hook
    for src in "$DOTS_DIR"/config/autorandr/postswitch.d/*; do
        hook="$conf_home/autorandr/postswitch.d/${src##*/}"
        deploy_app_file "$src" "$hook"
        if [[ $DRY_RUN -eq 0 ]] && manifest_has_path APP "$hook"; then
            chmod 755 "$hook"
        fi
    done

    # autorandr's own defaults: match by EDID, and never touch the gamma the
    # night light owns (comments in the file).
    deploy_app_file "$DOTS_DIR/config/autorandr/settings.ini" "$conf_home/autorandr/settings.ini"

    apps_update_desktop_db "$data_home/applications"
    apps_xfconf_prefs
    apps_dconf_prefs
}
