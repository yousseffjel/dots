# review-sweep
Date: 2026-12-04

A whole-repo review ("what can we make better") found four things; the user
approved all four.

## What changed

### 1. dwm-exitnode (the previous commit, `858ec77`)
- `config/dwm/bin/dwm-exitnode`: with tailscaled unreachable, `cur="$(current)"`
  failed under `pipefail` and `set -e` ended the script silently: no menu,
  no notification, and `status` printed nothing. Now `status_json` is the
  single reader, `current` never fails, and `require_daemon` (menu, toggle,
  status) exits 1 with "tailscaled is not running" said and notified.
- Typed menu input lost its first letter (`${choice#?}` stripped the mark
  column unconditionally, so typed `auto` became `uto`); only a `*` mark is
  stripped now.
- `tests/dwm-exitnode.sh`: the only `config/dwm/bin` script without a test.
  Its `exit-node list` fixture is the real tailscale output layout (blank line,
  header, one-space-indented rows), captured on the dev host.

### 2. Size caps enforced
- `tests/size-caps.sh`: 250 lines per shell file, 60 per function, across
  `scripts/`, `config/`, `tests/` (shebang or `.sh`; `tests/fixtures/`
  skipped). CONTRIBUTING.md stated the rule; nothing checked it.
- The seven violations it found, split:
  - `dwm-brightness` 265 → 220: the gamma path's state (stored level,
    nightlight hand-off, outputs) → `dwm-lib-gamma.sh` (644, sourced via
    `BASH_SOURCE` like `dwm-lib-game.sh`). `tests/dwm-idle-dim.sh` copies it
    alongside its copy of dwm-brightness.
  - `dwm-screenshot` 252 → 192: delivery (to_clipboard, reserve, shutter,
    deliver) → `dwm-lib-screenshot.sh`, which already held capture.
  - `capture()` 67 → its region branch is `capture_region()`.
  - `tests/lib/doctor-sandbox.sh` `make_fakes()` 62: the gdbus fake →
    `make_fake_gdbus`. `tests/lib/install-symmetry.sh` `make_fakes()` 63: dconf
    + dbus-run-session → `make_fake_dconf`.
  - `tests/doctor.sh` 261: the drivers cases → `tests/lib/doctor-cases-drivers.sh`.
    `tests/dwm-screenshot.sh` 323: region / --delay / prompt cases →
    `tests/lib/dwm-screenshot-cases.sh`. Both moved verbatim.

### 3. Local linting
- `pre-commit` installed with pipx (Void's Python refuses `pip install`) and
  `pre-commit install` run; README and the config header say pipx now.
- **`.pre-commit-config.yaml` was scoped**: a first `pre-commit run
  --all-files` rewrote ~100 files: shfmt on the zsh config (the hook's
  `types: [shell]` matches zsh), trailing-whitespace on the suckless `.diff`
  records and `dwm.c`, end-of-file on fixtures and the font license. All of
  that was reverted. Now: a top-level `exclude` for suckless/, assets/,
  tests/fixtures/ and the reference clones, and `files: \.sh$` on shellcheck
  and shfmt, matching `tests/lint.sh` (what CI runs).
- With the pinned linters, two committed files failed: `scripts/appimage.sh`
  (shfmt; reformatted, no logic change) and `scripts/appimage-entry.sh`
  (SC2034 on `ICON`, a result variable `appimage.sh` reads; a scoped disable).
  Both have been on origin since `2b51dd2` (2026-11-11), so CI's lint job was
  probably red since; not checked, `gh` is not installed.
- `config/starship/starship.toml`: the whitespace hooks stripped a trailing
  space on a comment line and a doubled final newline.

### 4. Docs
- `CLAUDE.md` 66 KB → 26 KB: current state and the rules only. The inline
  history ("until 2026-10-15 this said…", Fedora-era reasons) is dropped; the
  previous text is `git show 858ec77:CLAUDE.md`. The project map lists
  scripts by family rather than file by file (it had already missed
  `install-suckless-headers.sh`). New there: lint scope, pre-commit via pipx,
  size caps, and a Landmines section.
- `HANDOFF.md` deleted: written 2026-08-08, last touched 2026-10-06, its
  "Resume here" and "unproven" sections described the Fedora tree and an
  Arch dev host. Its still-true landmines (stale `config.h`, `~/.config/zsh`
  pointing at the main worktree, tmux.conf quoting / TPM path) moved into
  CLAUDE.md § Landmines.
- `.claude/tasks/MASTER_PLAN.md` (714 lines, ~600 of them closed entries)
  moved verbatim to `.claude/tasks/archive/MASTER_PLAN-to-2026-12-04.md`; the
  new one holds open work only, plus two items this review found (CI never
  lints the extensionless scripts; confirm CI's state).
- CONTRIBUTING.md's size row names `tests/size-caps.sh`; CHANGELOG gains the
  exit-node entry the previous commit left out.

## Mistake made during the session, and how it was recovered
Reverting the hooks' rewrites with `git checkout` used an unquoted `$mine`
list in zsh, which does not word-split, so the exclusion matched nothing and
the nine tracked files edited for items 1–2 were reverted too. They were
recovered byte-for-byte from the dangling commit of an earlier `git stash` /
`stash pop` (found with `git fsck --unreachable`); the untracked new files
were never touched.

## How verified
- `tests/run-tests.sh`: full suite (results in the commit message of this
  change).
- `tests/dwm-exitnode.sh` run against the pre-fix script: 7 checks fail
  (silent exits, `uto`), all pass after.
- `tests/size-caps.sh` failed with the seven violations before the splits,
  and passes after.
- Pass counts unchanged by the test-file splits: dwm-screenshot 34 → 34,
  doctor 115 → 115.
- `pre-commit run --all-files` passes with the scoped config, touching
  nothing further.
- NOT verified: dwm-exitnode against a real stopped tailscaled; the
  dwm-brightness and dwm-screenshot splits in a live session (only under the
  fakes of their tests).
