# Contributing

dots is a personal dotfiles repo, but it is built to be changed safely. The
installer runs on someone's real machine and the uninstaller deletes files, so
most of what follows is about not breaking either.

This file is deliberately short and points at where each rule lives, rather
than restating them. Every hand-copied list in this repo has eventually gone
stale, so each fact is kept in one place and linked from the others.

## Before you change anything

- **Void Linux only** (glibc, x86_64). `scripts/install-void.sh` is the one
  supported installer, and package names are Void/xbps names. The port from
  Fedora merged on 2026-10-15 (`.claude/tasks/scope-i-void-port.md`); where
  a doc still names dnf or Fedora, it is history or a stale line to fix.
- **Read `CLAUDE.md`'s "Project-specific rules".** It is written for an AI
  assistant, but those ten rules are the repo's conventions, and the numbers
  below refer to them.
- **Check `.claude/tasks/MASTER_PLAN.md`** for what is queued or deferred. Some
  things are absent on purpose (a static `.Xresources`, a `config/fastfetch/`
  directory), and `CLAUDE.md` explains why.

## Set up

```sh
pip install pre-commit      # or: pipx install pre-commit
pre-commit install          # shellcheck, shfmt, markdownlint + whitespace/shebang checks, per commit
```

## Test

`TESTING.md` is the full guide. The short version:

```sh
tests/run-tests.sh          # the suite CI runs (bash + coreutils only)
tests/lint.sh               # shellcheck + shfmt + markdownlint
tests/build.sh              # builds the suckless programs (needs build.lst's packages)
```

When you write a test:

- It goes in `tests/<name>.sh`, and CI picks it up automatically. Sourced
  helpers go in `tests/lib/`, which is never run as a test.
- **Sandbox every path it writes.** Set `HOME` **and** all four `XDG_*_HOME`
  variables. `HOME` alone lets the installer write into your real
  `~/.local/state/dots/manifest`, and `uninstall.sh` acts on that manifest.
- **Fake the desktop, not the thing under test.** Put fake `xrandr`, `pkill`
  or `feh` scripts first on `PATH`, rather than running scripts against your
  live session. Never run the theming engine's `always/` templates outside a
  sandbox: their post-commands `pkill` dunst and dwmblocks system-wide.
- **Prove the test can fail.** Break the code under test on a *copy* and
  confirm the test goes red. A test that has never failed has not been shown
  to check anything.

## Conventions

| Area | Rule | Where it is enforced or explained |
| ---- | ---- | --------------------------------- |
| Every script | idempotent, `set -euo pipefail`, own colour helpers, `SCRIPT_DIR`/`DOTS_DIR` | `CLAUDE.md` rules 1–3 |
| Size | 250 lines per file, 60 per function; split, don't grow | `tests/size-caps.sh`; split into a sourced `*-<part>.sh` sibling, as in `scripts/install-session-*.sh` |
| Packages | names only in `packages/*.lst`; pick the tier by what breaks | `CLAUDE.md` rule 10, `tests/pkglist.sh` |
| Package names | checked against a snapshot of Void's repo index, never guessed | `CLAUDE.md` rule 8, `tests/void-pkgnames.sh` |
| Third-party repos | never enabled by default | `CLAUDE.md` rule 4 |
| suckless | change the sources **and** the `.diff` + `PATCHES.md` record together | `CLAUDE.md` rule 5 |
| Autostart | a new daemon is a three-place change | `CLAUDE.md` rule 6, `tests/autostart-daemons.sh` |
| Configs | directories are symlinked; files the apps rewrite (dunst, picom, Thunar, mime) are copied | `CLAUDE.md` rule 7, `docs/THEMING.md` |
| Installer output | anything created must get a manifest row, or uninstall cannot remove it | `scripts/global_fn.sh` (`manifest_*`) |

## Record the change

- Add a line under `## [Unreleased]` in `CHANGELOG.md` for anything a user
  would notice.
- The reasoning belongs in a dated log under `.claude/changes/`, not in the
  changelog.

## Keeping pins current

`.github/dependabot.yml` opens monthly PRs for GitHub Actions `uses:` versions
and `.pre-commit-config.yaml` hook revs. Its header explains the lockstep: a PR
that bumps shellcheck, shfmt or markdownlint stays red on
`tests/linter-pins.sh` until you bump the same version in `ci.yml`'s env block
on that branch. For shellcheck, also recompute `SHELLCHECK_SHA256`.

Two pins have no bot and are swept by hand:

- **The Void package-index snapshot**
  (`tests/fixtures/void-x86_64-pkgs.tsv`). Void is rolling, so CI's container
  jobs simply use the latest image and there is no release to bump; but the
  snapshot the offline name check reads ages. `tests/void-pkgnames.sh` warns
  after 90 days, and CI's `package-names` job fails when a listed name has
  left the live index. Refresh with `tests/void-pkgnames.sh --refresh`.
- **The vendored suckless sources.** Upstream releases are rare. Re-vendoring
  means re-merging every recorded `.diff` (see `CLAUDE.md` rule 5 and each
  `PATCHES.md`), so it is a deliberate task, never a bump.

## Cut a release

1. Decide the bump using `README.md` under **Versioning**.
2. Add `scripts/migrations/<old>-to-<new>.sh` for **every** release, even
   one with nothing to migrate. `scripts/migrate.sh` stops when there is no
   script for the step, so the manifest stays at the old version and
   `dots doctor` warns on every upgraded install. When nothing needs doing,
   ship a no-op that says why: `0.2.0-to-0.3.0.sh` is the example, and
   `0.1.0-to-0.2.0.sh` shows a real one. `tests/migration-current.sh` fails
   until the script for the new `VERSION` exists.
3. Rename `## [Unreleased]` to `## [<new>] - <YYYY-MM-DD>`, then add a fresh
   empty `## [Unreleased]` above it.
4. Bump `VERSION` to `<new>`. `tests/changelog-version.sh` fails until steps 3
   and 4 agree.
5. Tag it with `git tag v<new>`.
