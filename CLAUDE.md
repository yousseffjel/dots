# dots — Project Context

Personal dotfiles + desktop bootstrap repo: a suckless dwm/X11 desktop (dwm,
st, dmenu, dwmblocks, slock — vendored and patched from upstream source) plus
zsh/tmux shell config. **Void Linux only** (glibc, x86_64, runit). Two entry
points: `scripts/install-live.sh` installs Void itself from the live ISO and
then the desktop (`docs/LIVE-INSTALL.md`); `scripts/install-void.sh` installs
the full desktop, Xorg included, on a fresh Void base install. No framework
or build system beyond `make` for the C programs and plain bash for
orchestration.

This file describes the repo **as it is**. The dated history (the Fedora era
until the 2026-10-15 Void port, why each decision was made, what was verified
when) lives in `.claude/changes/` and `git log`; the pre-2026-12-04 version of
this file, which carried much of that history inline, is
`git show 858ec77:CLAUDE.md`. Where this file and the scripts disagree, the
scripts win. Fix this file when you notice.

**Source-of-truth lists are never restated here**, because every restated list
went stale (rule 6 and rule 10 record two of those): `ls tests/*.sh` is the
suite, `ls docs/` the user docs, `ls suckless/*/patches/*.diff` the patch
roster, `scripts/dots`' SUBCOMMANDS table the `dots` subcommands, and
`dots --help` its rendering.

---

## Tech stack

- **Shell**: bash for everything in `scripts/` and `config/dwm/bin/`
  (`set -euo pipefail`, idempotent); zsh for the user shell config.
- **C**: the vendored suckless sources, built with `make`. Everything else is
  a Void package or a vendored asset.
- **Config**: tmux, zsh and the dwm runtime scripts are deployed as symlinks;
  configs the apps or the theming engine rewrite are copied (rule 7).
- **Package declarations**: `packages/*.lst`, one name per line, `#` comments,
  parsed with `sed`/`tr`/`grep` (rule 10).

### CI and linting

- `.github/workflows/ci.yml` runs four jobs: `lint` (`tests/lint.sh --strict`),
  `tests` (everything needing only bash + coreutils), `build-suckless`
  (`tests/build.sh` in a Void container) and `package-names` (every list name
  against the live repo index). `install-container.yml` is the one job that
  **runs** `install-void.sh` end-to-end, in a Void container, and is
  `paths:`-filtered so a docs-only push skips it.
- Container jobs use `ghcr.io/void-linux/void-glibc-full:latest`. The image is
  bare (no bash, no git), so each job starts with an `sh` step that syncs,
  updates xbps, upgrades and adds both.
- **Every test script is executed by CI**: the `tests` job runs all but two,
  and those two are invoked by the job that has their environment (`lint` runs
  `tests/lint.sh --strict`, `build-suckless` runs `tests/build.sh`). Never
  restate their checks inline in a workflow. `--strict` turns a missing linter
  into a failure, so a CI job can never pass having checked nothing.
- **All three linters are version-pinned**, twice: in `.pre-commit-config.yaml`
  (bumped by Dependabot) and as checksum-verified downloads in `ci.yml`.
  `tests/linter-pins.sh` fails when the two drift, so a Dependabot PR for a
  linter stays red until its `ci.yml` twin moves in the same branch.
- **Lint scope is `*.sh` files only** (`tests/lint.sh`). The extensionless
  scripts (`config/dwm/bin/dwm-*`, `config/tmux/bin/*`, `scripts/dots`) are
  NOT linted by CI. `.pre-commit-config.yaml` is held to the same scope and
  excludes `suckless/`, `assets/` and `tests/fixtures/`: an unscoped
  `pre-commit run --all-files` once rewrote ~100 vendored files, `.diff`
  records and fixtures included (2026-12-04).
- **Locally**: `pipx install pre-commit && pre-commit install` (Void's Python
  refuses a plain `pip install`). The hooks carry their own pinned
  shellcheck/shfmt; `tests/lint.sh` only finds linters on `PATH`, so without a
  system shellcheck/shfmt it skips them and CI is the gate.
- **Size caps**: 250 lines per shell file, 60 per function, enforced by
  `tests/size-caps.sh` across `scripts/`, `config/` and `tests/`. Split into a
  sourced `*-<part>.sh` sibling, never seek an exception. A sourced sibling is
  found via `BASH_SOURCE`, not the caller's `$SCRIPT_DIR` (tests source some
  of these with no `SCRIPT_DIR` set).

### What is and is not verified

- Beyond CI, verification is hands-on: `bash -n`/shellcheck, package names
  against Void's index (rule 8), sandboxed `$HOME` runs with fakes on a sealed
  `PATH` (`tests/lib/sealed-path.sh`), and proving a new test can fail by
  breaking a copy of the code under test.
- A container is not a machine: a runit service link is not a running
  service, and no graphical path can be proven there. `TESTING.md` says
  exactly what each job proves.
- **VM runs**: a Void glibc VM (QXL, login via ly) since 2026-10-15, and the
  live-ISO matrix {UEFI, BIOS} × {plain, LUKS} since 2026-10-19.
- **Bare metal**: proven read-only on the user's laptop on 2026-11-20 (AMD
  Radeon 740M, eDP + two DP; ly, picom glx, chassis `laptop`, backlight,
  battery, touchpad, power profiles, via `dots doctor` and direct probes).
  **Still unproven**: a *fresh* `install-void.sh` run on bare metal, changing
  brightness or profiles (the checks were read-only), and any NVIDIA machine
  (report-only by design). `MASTER_PLAN.md` tracks it.

---

## Project map

Scripts are named by family; `ls` the directory for the members.

```text
dots/
├── scripts/
│   ├── dots                 # THE user-facing command (~/.local/bin/dots). Thin dispatcher; its
│   │                        #  SUBCOMMANDS table is the ONLY declaration of the subcommands.
│   │                        #  Reached via a symlink, so it uses `readlink -f`, not rule 3.
│   ├── install-void.sh      # the desktop installer: orchestrates the 4 stages below
│   │                        #  (+ --skip-suckless, --dry-run, --only-<stage>)
│   ├── install-pre.sh       # stage 1: sanity (xbps, sudo, wheel; musl noted)
│   ├── install-pkg*.sh      # stage 2: full upgrade (every run; Void has no partial upgrades),
│   │                        #  tiers (one xbps transaction per tier, unknown names failed first),
│   │                        #  repos (nonfree, multilib) + drivers
│   ├── install-restore*.sh  # stage 3: ZDOTDIR, symlinks.sh, the dots link, theme deploy + identity,
│   │                        #  vendored font/cursor/GTK3 shim, apps, flatpak, pipewire links,
│   │                        #  wallpaper collection clone, zinit/TPM clones
│   ├── install-services*.sh # stage 4: login shell, runit services, groups, ly (built from source)
│   ├── install-suckless*.sh # (re)builds dwm/st/dmenu/dwmblocks/slock; called by stage 2 unless
│   │                        #  --skip-suckless; standalone-runnable
│   ├── install-session*.sh  # autostart.sh + ~/.xinitrc templates, and the paste-line reports
│   │                        #  for existing (user-owned) copies — rule 6
│   ├── install-live*.sh     # live-ISO installer: picks and ERASES a disk (typed name, or DISK=
│   │                        #  + WIPE=), GPT, optional LUKS2, base system, GRUB, user, then
│   │                        #  install-void.sh as that user. --target, --answers, --dry-run
│   ├── doctor*.sh           # `dots doctor`: read-only health report, human or --tsv from one report()
│   ├── drivers*.sh          # `dots drivers`: GPU VA-API, firmware, microcode, fwupd, chassis
│   │                        #  (laptop / vm / unknown); NVIDIA report-only
│   ├── uninstall*.sh        # manifest-driven removal
│   ├── symlinks.sh          # links config/ dirs into ~/.config; backup + --restore (rule 7)
│   ├── sysfile-lib.sh       # SYSFILE rows: root-owned copies, replaced/removed only while unedited
│   ├── running-build.sh     # a running dwm/dwmblocks still on a binary an install replaced
│   ├── appimage*.sh         # `dots appimage`; not in the manifest (the user's apps)
│   ├── update.sh, version.sh, migrate.sh, migrations/, global_fn.sh (manifest_*, stop_on_interrupt)
│   └── theme/               # the theming engine (below) + ly-theme.sh (`dots login-theme`)
├── config/
│   ├── dwm/bin/             # dmenu-driven desktop scripts, on PATH via config/zsh/.zshenv (NOT
│   │                        #  conf.d, which is interactive-only; dwm's autostart needs it).
│   │                        #  Each has --help (tests/dwm-help.sh) and a test.
│   │                        #  dwm-lib-*.sh are SOURCED (mode 644, so dmenu never lists them),
│   │                        #  found as siblings via BASH_SOURCE
│   ├── zsh/                 # .zshrc, .zshenv, conf.d/, completions/ (_dots); local.zsh is
│   │                        #  gitignored and sourced last. fpath is extended in
│   │                        #  conf.d/30-zinit.zsh BEFORE compinit; after it is a no-op
│   ├── tmux/                # tmux.conf, conf.d/, bin/, workflows/
│   ├── sxhkd/sxhkdrc        # every non-window-management key (media, screenshot, lock, theme)
│   ├── alacritty/, starship/, mpv/, fontconfig/, wireplumber/, xdg-desktop-portal/  # symlinked
│   ├── dunst/, picom/, thunar/, xfce4/, mimeapps.list, autorandr/, gamemode/        # COPIED
│   ├── applications/        # dots-nvim.desktop, dots-st.desktop (dwm-apps lists .desktop entries)
│   ├── xorg/, system/       # COPIED to /etc with sudo as SYSFILE rows (laptop touchpad; fstrim
│   │                        #  cron + zram sysctl); never linked
│   └── theme/templates/     # .dcol templates: always/ (every wallpaper change), theme/ (switch only)
├── packages/                # the tiers (rule 10); multilib/ and live/ are subdirs ON PURPOSE,
│                            #  outside the depth-1 globs that tiers and `dots doctor` use
├── suckless/<prog>/         # pre-patched sources; patches/*.diff + PATCHES.md are a RECORD (rule 5)
├── themes/                  # dark (Catppuccin Mocha), gruvbox, nord, tokyo-night + CREDITS.md
├── assets/                  # vendored artifacts with checksum + license: cursors/ (Bibata),
│                            #  fonts/ (Cascadia Code NF), themes/ (the Adwaita-dark GTK3 shim)
├── tests/                   # depth-1 *.sh are the suite (CI globs them). tests/lib/ holds
│                            #  SOURCED helpers and case files; tests/fixtures/ captured real-tool
│                            #  output. Neither is in the glob
├── wiki/                    # GitHub wiki SOURCE. Pages link as (Page-Name); repo files as absolute
│                            #  github.com/.../blob/main/ URLs. tests/wiki-links.sh checks them;
│                            #  scripts/wiki-publish.sh mirrors it (dev tool only)
├── docs/, KEYBINDINGS.md, TESTING.md, CONTRIBUTING.md, CHANGELOG.md, ROADMAP.md
├── HyDE/, dwm-titus/        # untracked reference clones (rule 9)
└── .claude/                 # changes/ (dated logs), tasks/ (MASTER_PLAN.md + scope files), state/
```

### The desktop session

- `~/.xinitrc` (generated by `install-session.sh`, user-owned once it exists)
  starts the session D-Bus bus (re-running itself under `dbus-run-session`),
  restores the theme, starts `pipewire` (which starts WirePlumber and
  pipewire-pulse through the links `install-restore-pipewire.sh` makes), runs
  dwm, and on every exit path runs `dots_session_end`. Void has no systemd
  user manager: without that bus no portal, PipeWire or notifications start.
- `autostart.sh` (dwm's autostart patch, also user-owned) starts the daemons.
  picom's backend is chosen by `dwm-picom`: `xrender` in any VM, `glx` only on
  bare-metal hardware 3D.
- Login is **ly**, built from source (pinned commit, vendored deps, zig by
  sha256; `tests/ly-pins.sh`) on tty2. elogind provides the seat.
- Status bar: dwmblocks blocks in `suckless/dwmblocks/scripts/` plus the
  systray. `dwm-audiowatch` redraws VOL/MIC on PipeWire events.
- Laptop behaviour activates only where `drivers_chassis`
  (`scripts/drivers-detect.sh`) says `laptop`. A VM reads as `vm` (kernel
  `hypervisor` flag + DMI vendor) and gets desktop behaviour; `dwm-picom`
  sources the same `drivers_virt`. There is no laptop in CI, so laptop paths
  are fixture-tested.

### The theming engine (`docs/THEMING.md`)

- Dark-only, wallbash-style: wallpaper → ImageMagick extraction
  (`colorgen.sh`) → `.dcol` palette → templates (`apply-templates.sh`) → live
  targets → ordered reload (`reload.sh`). dwm, st, dmenu and slock read colours
  from the X resource database (xresources patches); nsxiv reads its resources
  natively.
- `wallpaper.sh` and `theme-apply.sh` are the user commands, bound in
  sxhkdrc. `theme-lock.sh` serialises changes (`flock -o`).
- **Four static themes.** Every `colors.dcol` is **generated** by `colorgen.sh`
  from a four-block seed image recorded in its header, never hand-written: a
  hand-written one is how a palette ends up missing a key some template uses.
  A static theme apply also renders a default wallpaper from its palette and
  never replaces a `~/.fehbg` the user set.
- **A theme switch applies the theme's identity** (GTK theme, icons, cursor,
  font) via `install-restore-theme-identity.sh`, shared by the installer and
  `theme-apply.sh`. Neither ever touches a `settings.ini`/`xsettingsd.conf` the
  manifest does not claim; only a *switch* replaces one it does.
- **`Adwaita-dark` is not a GTK3 built-in** (only GTK4 aliases it): the GTK3
  shim in `assets/themes/` is what keeps GTK3 apps dark. Void's
  `gnome-themes-extra` ships an identical file and is deliberately not
  installed. Do not "fix" this by renaming to `Adwaita`: GTK4 apps would go
  light. `tests/gtk3-adwaita-dark-shim.sh` guards it.
- **`cursor_theme`** must match the vendored Bibata archive's top-level
  directory; GTK silently falls back otherwise. `tests/cursor-theme.sh`.
- **`xsettingsd.conf` is written by the installer, not a template**: GTK
  identity plus the Xft rendering keys. `Xft/DPI` is deliberately omitted
  (hardcoding it breaks HiDPI). xsettingsd has no CSS channel.
- **starship is themed by splicing**: `starship.dcol` renders only the
  `[palettes.dots]` table, cut in at the load-bearing marker
  `# ### dots-theme palette ###` in `config/starship/starship.toml`.
- The `.Xresources` is generated into `~/.cache/dots/theme/xresources` and
  merged; there is deliberately no checked-in one.
- Adding a template: read `config/theme/templates/always/README.md` first. It
  says which target style is safe for a config that `symlinks.sh` links.

### `dots` and the manifest

`dots` only forwards; every target script stays independently runnable.
Anything the installer creates gets a manifest row (`~/.local/state/dots/manifest`,
`manifest_*` in `global_fn.sh`) or uninstall cannot remove it.
`tests/install-uninstall-symmetry.sh` proves restore → uninstall leaves the
sandbox HOME byte-identical apart from the documented leftovers.

---

## Landmines

Things that look safe and are not.

- **`config/dunst/` and `config/picom/` must never go in `symlinks.sh`**: the
  engine rewrites them on every wallpaper change and would write into the
  repo. Same for every other COPIED config in the map.
- **`config/picom/picom.conf` and `picom.dcol` are edited together**, or the
  next wallpaper change reverts the tuning (`tests/picom-lockstep.sh`).
- **Do not create `config/fastfetch/` or `config/gtk-3.0/`.** Those configs
  are written only by their `.dcol` templates; a static copy brings back the
  picom lockstep hazard. The installer must create their parent directories
  and claim the paths in the manifest instead.
- **dwm and sxhkd both `XGrabKey`**: a key bound in both silently dies. Theme
  and launcher keys live in sxhkdrc and must not be re-added to
  `config.def.h`. `tests/key-collisions.sh` guards the split.
- **Never set `GTK_THEME`** (for Flatpak or anything else): it is a GTK
  debugging variable and breaks GTK4/libadwaita layouts. Flatpak gets
  read-only `flatpak override --user` grants instead.
- **A green `make` can compile the old config**: `config.h` is generated once
  and gitignored. `rm -f config.h` before rebuilding after a `config.def.h`
  change, then check the binary.
- **`~/.config/zsh` points at the main worktree**, not a slot's; shell-config
  edits made in a worktree are not what your shell reads.
- **`tmux.conf` is not a shell**: it expands `$VAR` but has no
  `${VAR:-default}`. Paths in `config/tmux/conf.d/30-plugins.conf` live in
  **single-quoted** `run-shell` bodies so `/bin/sh` expands them; the TPM path
  there and `TPM_DIR` in `install-restore.sh` must agree
  (`tests/tmux-tpm-lockstep.sh`; XDG paths: `tests/tmux-xdg-paths.sh`).
- **The theme is restored in `~/.xinitrc`, never in `autostart.sh`**: a
  re-theme is dwm's SIGHUP re-exec, which re-runs `autostart.sh`; a theme
  step there loops the session.
- **"Packaged but never launched"** has happened four times (picom, sxhkd,
  the polkit agent, the tray applets). When adding a tool, check what starts
  it, and check where its binary actually is from the package's file list.

---

## Reference clones

Two untracked clones sit in the repo root as comparison sources. Rule 9
governs both.

- **`HyDE/`**: HyDE-Project/HyDE (Arch + Hyprland + Wayland), the source
  `ROADMAP.md` was diffed against. Borrow structure, not implementation.
- **`dwm-titus/`**: ChrisTitusTech/dwm-titus (cloned 2026-08-24 at
  `e1f884e`), the closest external project: Fedora, X11, dwm, a bash
  installer, docs at <https://dwm.christitus.com>. It is a hard fork carrying
  patches directly in `dwm.c` (the inverse of rule 5), has runtime TOML config
  with hot reload, and a Quickshell (QML/Qt6) shell layer. Harvested from it
  so far: `tests/dwm-runtime.sh` (dwm live under Xvfb),
  `tests/install-uninstall-symmetry.sh`, `tests/ci-build-deps.sh`, the
  hardened `tests/run-tests.sh`, and `dots doctor`'s one-code-path human/TSV
  output. **Not harvested, by decision**: TOML hot-reload config (not asked
  for) and the Qt6 shell layer (rejected). Its suite and gates: `ls
  dwm-titus/tests/*.sh`, `grep -n '^check-' dwm-titus/Makefile`.

`ROADMAP.md` is partly stale: treat it as a backlog of ideas, re-check any
item against the repo before acting on it, and use `MASTER_PLAN.md` as the
queue.

---

## Project-specific rules

These are the conventions across `scripts/*.sh`. Follow them for any new or
edited installer or build script rather than inventing a new pattern.

1. **Every script is idempotent and re-runnable.** `set -euo pipefail` at the
   top; re-running after a partial or full success is a safe no-op or
   converges to the same state, never errors or duplicates work.

2. **Colored logging helpers, not raw `echo`.** Each script defines its own
   `red()`/`green()`/`yellow()`/`blue()` (`printf '\033[3xm%s\033[0m\n'`): red
   for hard errors, green for success/already-ok, yellow for warnings and
   manual follow-up, blue for information. Reuse the pattern verbatim; no
   shared sourced file, no other colour scheme.

3. **`SCRIPT_DIR`/`DOTS_DIR` resolution.**
   `SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"`, then
   `DOTS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"`. Never hardcode paths.
   (`scripts/dots` is the one exception; see the map.)

4. **Nothing outside Void's main repo is silently attempted.** A package only
   in a repo the installer does not enable stays out of `packages/*.lst`
   (`tests/void-pkgnames.sh` fails on a nonfree-only name), gets a header
   comment with the exact command, and a closing yellow reminder. Enabling any
   repo beyond main is a trust decision for the user, never a default.
   **The authorised ones**, each with a REPO/FLATPAK row only when this run
   added it, and removed by uninstall only while nothing installed comes from
   it:
   - **Flathub** (`install-restore-flatpak.sh`, `--user`).
   - **Void nonfree** (`install-pkg-repos.sh`) for **sublime-text4**, the
     default editor. RAR stays on `unar` (main).
   - **Void multilib** (`install-pkg-multilib.sh`) for the 32-bit graphics
     stack Wine/Lutris games need: `packages/multilib/gaming.lst` plus the
     GPU's 32-bit Vulkan driver, chosen in code. `uninstall-repos.sh` matches a
     repo by its whole path after `current/`, because multilib's nonfree repo
     also ends in `/nonfree`. `void-repo-multilib-nonfree` is NOT enabled.

   **Vendoring is the other option**, for a self-contained artifact only
   (never anything that needs building or linking): it lives in
   `assets/<kind>/` with its checksum and license, and the restore stage
   unpacks it via `install-restore-vendored.sh`. Done for the Bibata cursors
   and Cascadia Code NF.

5. **Suckless patches are vendored as `.diff` files, as a record — nothing
   applies them.** `suckless/<program>/patches/<patch>-<version-or-date>-<hash>.diff`;
   the `.c`/`.h` sources are already patched and the build is plain `make`.
   No `patch(1)` or `git apply` exists in `scripts/`, `tests/`, `.github/` or
   any Makefile. `patches/PATCHES.md` is the authority on each patch and how
   it was merged. A change to patched behaviour goes into the sources **and**
   its `.diff` + `PATCHES.md` entry in the same commit. `*-local.diff` files
   were captured against this tree because they could not apply on top of the
   others, which is exactly why a build-time apply step cannot work. Never
   run a whitespace fixer over these files.

6. **`autostart.sh` and `~/.xinitrc` are user-owned once they exist**; the
   installer never rewrites them and prints paste lines instead.
   - **Adding an autostart entry is a three-place change**, all enforced: the
     launch line in a `session_autostart_*` part
     (`install-session-template*.sh`), a matching `session_report_daemon`
     call (`install-session-report*.sh`) so existing installs are told what
     to paste, and the name in `DAEMONS` in `tests/autostart-daemons.sh`. That
     test RUNS both sides, so splitting the template again costs it nothing.
     Never add an enumerated daemon list anywhere else.
   - **A daemon that holds no X connection outlives the session.**
     `dots_session_end` in the `.xinitrc` template stops them on every exit
     path (which is why the template never `exec`s dwm): clipmenud, PipeWire,
     dwmblocks and `dwm-nightlight daemon` (they only notice X is gone on
     their next write). A new non-X daemon belongs there too, and in
     `session_xinitrc_report_session` and `docs/THEMING.md` § Desktop portal,
     which carry the same block (`tests/xinitrc-report.sh`). A daemon that
     blocks on its X connection (sxhkd, picom, xsettingsd, GTK applets) dies
     with the server and needs nothing. `dwm-audiowatch` is deliberately not
     there: it exits 10 s after PipeWire goes.
   - The generated `.xinitrc` restores the theme (merge the cache, or on the
     first login after a headless install run `dots theme dark`;
     `tests/xinitrc-theme.sh`).

7. **`symlinks.sh` links directories, not files**, backing up conflicts to
   `~/.dotfiles-backup/<timestamp>/` first. `--restore [timestamp]` lists or
   reverses a backup and never touches a target that is not one of its own
   symlinks. Keep new config categories on this backup-then-link path.

8. **Package names are checked against Void's repo index, by a test.**
   `tests/void-pkgnames.sh` holds every list name against
   `tests/fixtures/void-x86_64-pkgs.tsv` (main + nonfree + multilib) and fails
   on a non-package or a nonfree-only name. Refresh with
   `tests/void-pkgnames.sh --refresh` (never in CI); it warns past 90 days.
   **Existence is not meaning**: when a name maps to a differently named Void
   package, download the `.xbps` from `repo-default.voidlinux.org/current/`
   and `tar -t` it for the binary or path actually used, and record the method
   in the change log.

9. **`HyDE/` and `dwm-titus/` are local, untracked reference clones**: never
   edit them, symlink into them, reference them from a script, or assume they
   exist. Both are `.gitignore`d.

10. **Package names live in `packages/*.lst`, never as inline arrays.** Pick
    the tier by asking *what breaks, and does it announce itself?*

    | List | Consumer | On failure |
    | ---- | -------- | ---------- |
    | `core.lst` | `install-pkg.sh` | **Aborts the run.** Only what the installer's own next step needs (`git`, `zsh`). Keep it tiny: a rename here turns a degraded install into no install. |
    | `build.lst` | `install-suckless.sh` **only** | **Aborts the build stage.** Toolchain and headers. `install-pkg.sh` deliberately does not read it. |
    | `desktop.lst` | `install-pkg.sh` | **Never aborts**, but each failure is repeated in a red closing summary. For packages whose absence is otherwise silent: a dead key, a daemon that never starts, a theming engine that cannot run. |
    | `extra.lst` | `install-pkg.sh` | **Never aborts.** Applications and conveniences; one yellow summary line. |
    | `laptop.lst` | `drivers-lib.sh` **only**, on a laptop | **Never aborts.** Its `# chassis: laptop` header is load-bearing: `pkg_list_chassis` reads it, so `dots doctor` checks it only on a laptop. |

    **The trailing `#` comment on a `desktop.lst` line is that package's
    consequence text**, read back by `load_consequences()` in
    `install-pkg-tiers.sh`; `tests/desktop-consequences.sh` fails an entry
    without one. **Never name the lists in a consumer**: tests and `ci.yml`
    glob `packages/*.lst`, so a new tier is covered for free.
    **One exception**: `install_deps()` in `install-suckless.sh` keeps inline
    `pacman`/`apt-get` arrays as vestigial fallbacks for its standalone use;
    only the `xbps` branch reads `build.lst`. Don't add a third distro that
    way.
