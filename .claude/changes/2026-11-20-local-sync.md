# local-sync
Date: 2026-11-20

## What changed
- **multilib** (user decision 2026-11-20, rule 4 item 3): `scripts/install-pkg-multilib.sh`
  (new, sourced by `install-pkg-repos.sh`), `packages/multilib/gaming.lst` (new).
  `repos_enable_nonfree` became `repos_enable <repo>`; `uninstall-repos.sh`'s
  `nonfree_in_use` became `repo_in_use <repo>`, matching the URL's path after
  `current/` exactly, since `current/multilib/nonfree` also ends in `/nonfree`.
  The REPO row's name field (nonfree/multilib) is now passed through.
- `packages/extra.lst`: lutris, wine, wine-mono, wine-gecko, winetricks,
  cabextract, gamescope; freerdp, qbittorrent; btop, lm_sensors, rsync,
  yt-dlp, python3-pipx. The libgamemode-32bit note now points at multilib.
- `config/autorandr/settings.ini` (new) + its `deploy_app_file` line in
  `install-restore-apps.sh`.
- `scripts/doctor-desktop.sh` `check_qt`: warns when qt5ct/qt6ct is not installed.
- Tests: `tests/pkg-multilib.sh` (new); `pkg-repos.sh` stubs multilib;
  `void-pkgnames.sh` refreshes and checks multilib (snapshot refreshed:
  14784 main, 67 nonfree, 5734 multilib; first repo wins on duplicates) and
  the two per-GPU 32-bit Vulkan names read from the script; `pkglist.sh`
  globs `packages/multilib/`; `doctor-qt.sh` gains the not-installed case.
- `ci.yml` package-names: a second step enables multilib and queries the list.
- Docs: CLAUDE.md (rule 4, project map), docs/DESKTOP.md § Games,
  docs/THEMING.md (autorandr settings), CHANGELOG.

## Why
"i did some changes on my local i need to add those changes to dots and fix
all the issues". A read-only sweep of the user's laptop found:
- packages installed by hand that no list declared; the user chose which
  groups to adopt (gaming, freerdp, CLI tools, qBittorrent). Remmina: "just
  delete it", so it is NOT added and is removed from the laptop by hand.
  p7zip was not added: `7zip` (already listed) ships the same `7z`.
- `~/.config/autorandr/settings.ini`, present only locally.
- `dots doctor` reporting Qt as themed with qt5ct/qt6ct not installed.
Nothing else local differed from the repo in substance: autostart.sh is an
OLDER render (missing repo lines, no local additions), .xinitrc renders
identically, Thunar/helpers.rc/gamemode.ini/touchpad are byte-equal, picom
matches its template, mimeapps.list differs only by app-registered entries
(Zed, Stremio, claude-cli). local.zsh is machine-local by design; the user
chose to leave it.

## How verified
- Package names: `xbps-query -R --property=repository` on the dev host, then
  `tests/void-pkgnames.sh --refresh` + the test. WoW64: `xbps-query -f wine`
  lists i386-windows PE DLLs and only x86_64-unix.
- autorandr 1.15's `read_config` (autorandr.py:1380) reads the `[config]`
  section of settings.ini; the shipped keys equal the user's file.
- `tests/pkg-multilib.sh`, `pkg-repos.sh`, `void-pkgnames.sh`, `pkglist.sh`,
  `doctor-qt.sh`, `doctor.sh`, `install-uninstall-symmetry.sh`, `lint.sh`,
  then the full suite.
- NOT verified: a real install run enabling multilib (needs sudo; the user
  runs the commands), and CI's new step (runs on push).
