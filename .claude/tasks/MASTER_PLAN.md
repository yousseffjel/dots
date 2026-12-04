# MASTER_PLAN — dots

Last Updated: 2026-12-04

The queue: open work only. One task per slot; several `## Active` entries
are allowed when slots run concurrently. When an item closes, write its log
under `.claude/changes/`, delete the item here, and add a single line under
Recently Closed (keep the last ten; older ones need no record here, since the
logs and `git log` have them).

Everything closed up to 2026-12-04, with its full reasoning (scopes A–K, the
HyDE parity queue, every "Recently Closed" entry since 2026-08-05), is in
`.claude/tasks/archive/MASTER_PLAN-to-2026-12-04.md`.

---

## Active

_None._

---

## Queue

- **Run `install-void.sh` fresh on bare metal.** Proven read-only on the
  user's laptop on 2026-11-20 (archive entry "Run `install-void.sh`
  end-to-end on real hardware" has the full list of what was and was not
  checked). Still open: a *fresh* install on bare metal; changing brightness
  and power profiles there (the checks only read them); an NVIDIA machine
  (report-only by design). That laptop's install predates scope K: `dots
  doctor` reported 5 packages and 2 autostart lines missing.

- **CI never lints the extensionless scripts.** `tests/lint.sh` (and so the
  `lint` job and, since 2026-12-04, the pre-commit hooks) takes `*.sh` only,
  so `config/dwm/bin/dwm-*`, `config/tmux/bin/*`, `scripts/dots` and the
  dwmblocks block scripts have never been shellchecked or shfmt-checked by
  CI. Measured 2026-12-04 with the pinned versions: shellcheck is clean on
  `config/dwm/bin`; shfmt would reformat 11 files (dwm-apps, dwm-calendar,
  dwm-osd, dwm-powermenu, dwm-shotselect, six tmux scripts); the dwmblocks
  scripts are tab-indented `sh` with SC1090 warnings on their dynamic
  `. "$colors"`. To close it: select files by shebang in `lint.sh` (as
  `tests/size-caps.sh` does), decide whether the dwmblocks scripts follow the
  repo's shfmt style or get an exclusion, check that shfmt leaves the
  sh-around-a-Python-heredoc scripts (dwm-shotselect, dwm-calendar) intact,
  and drop the `files: \.sh$` lines from `.pre-commit-config.yaml` in the
  same change.

- **Confirm CI's state on GitHub.** `scripts/appimage.sh` (shfmt) and
  `scripts/appimage-entry.sh` (shellcheck SC2034) failed the pinned linters
  locally on 2026-12-04, and both have been on `origin/main` since `2b51dd2`
  (2026-11-11), so the `lint` job has probably been red since then. Fixed
  locally in the 2026-12-04 `review-sweep` change; `gh` is not installed on the
  dev host, so the run history was not checked.

---

## Recently Closed

- 2026-12-04 — **review-sweep** (log `2026-12-04-review-sweep.md`):
  dwm-exitnode no longer exits silently when tailscaled is down (+ its first
  test); size caps enforced by `tests/size-caps.sh` and the seven violations
  split; pre-commit scoped to CI's lint set and installed locally; CLAUDE.md
  cut from 66 KB to 26 KB; this file archived; HANDOFF.md retired.
- 2026-12-04 — **exitnode** (`858ec77`): a dmenu menu for the Tailscale exit
  node, Super+Shift+e.
- 2026-11-20 — **local-sync** (`889abaa`): games via multilib, the laptop's
  apps, autorandr defaults.
- 2026-11-20 — **pip-float** (`6496c5b`) and **zed-scale** (`ec52672`).
- 2026-11-20 — first bare-metal proof, on the user's laptop (`5c4e19a`).

---

## Deferred

_None._
