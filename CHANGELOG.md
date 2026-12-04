# Changelog

All notable changes to dots are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

What each kind of version bump means for an existing install is defined in
`README.md` under **Versioning**. `VERSION` is the source of truth: it is
what the install manifest records and what `scripts/migrate.sh` compares.
`tests/changelog-version.sh` fails the build when the newest released
heading below and `VERSION` disagree. How to cut a release is in
`CONTRIBUTING.md`.

The day-to-day record is `.claude/changes/`: one dated log per task, with the
reasoning. This file is the user-facing summary of those logs, not a copy.

## [Unreleased]

### Added

- **A menu for the Tailscale exit node** (`Super+Shift+e`, `dwm-exitnode`):
  the tailnet's exit nodes with the one in use marked, `auto` and `off`; a
  picked node keeps LAN access. Also `dwm-exitnode on|off|toggle|status`.
  `tailscale` itself is not installed by dots, and `tailscale set` needs you
  as tailscaled's operator once (`sudo tailscale set --operator=$USER`); until
  then, and while tailscaled is not running, a notification says so.
- **Games: Lutris, Wine and the 32-bit stack.** `extra.lst` gains Lutris,
  Wine with its Mono and Gecko runtimes, winetricks, cabextract and
  gamescope. The repos step now enables Void's **multilib** repository
  (`void-repo-multilib`, an official Void repo, authorised like nonfree) and
  installs `packages/multilib/gaming.lst`: 32-bit Mesa, GLVND, the Vulkan
  loader, GnuTLS and `libgamemode-32bit`, plus the GPU's own 32-bit Vulkan
  driver (RADV or ANV; nothing on NVIDIA). Void's wine is WoW64, so no
  `wine-32bit`. `dots uninstall` disables multilib only while nothing
  installed comes from it. `tests/pkg-multilib.sh` covers it; the package
  snapshot now carries multilib, and CI checks the list against it.
- **More applications in `extra.lst`:** `freerdp` (xfreerdp3), `qbittorrent`,
  `btop`, `lm_sensors`, `rsync`, `yt-dlp` and `python3-pipx`.
- **autorandr defaults** (`config/autorandr/settings.ini`, copied like the
  hooks): profiles match monitors by EDID, and `skip-options=gamma` keeps a
  profile from restoring a gamma the night light set. A `settings.ini` you
  already have is left alone.
- **Bluetooth headsets keep stereo quality while something records.**
  `config/wireplumber/wireplumber.conf.d/50-dots-bluetooth.conf`, linked to
  `~/.config/wireplumber` by `symlinks.sh`, turns WirePlumber's
  auto-switch to the mono HSP/HFP profile off, so a game with voice chat or
  a call no longer drops the headset to phone quality. `easyeffects`, a
  per-app equaliser on PipeWire, is now in `extra.lst`, with the
  `lsp-plugins-lv2` and `calf` plugin packs its effects are made of, and
  `autostart.sh` starts it in service mode at login, so its presets apply
  with no window open. See `docs/DESKTOP.md` § Bluetooth audio.
- **Game mode.** The last row of `Super` + `Shift` + `p`, the key
  `Super` + `Shift` + `g` on its own, and `dwm-power game on|off|toggle|status`: the performance profile, picom
  stopped, the idle lock and DPMS off, notifications paused (the bell reads
  `GAME`) and the night light off, all put back as they were on the way out.
  GameMode (`gamemode`, now in `extra.lst`, with a deployed
  `~/.config/gamemode.ini` and the `gamemode` group) enters and leaves it
  around a Lutris or Steam game. `dwm-lock inhibit|arm` and
  `dwm-nightlight on|off` are the pieces it is built from. The power menu's
  `profile` entry now appears on a desktop too. `dots doctor` warns while
  the mode is on. See `docs/DESKTOP.md` § Game mode.
- **`dots appimage install|list|remove`.** An AppImage goes to
  `~/Applications/<name>.AppImage` with a menu entry and icon read out of
  the file itself, so it is in `Super` + `space` at once, with its MIME
  types and link handlers kept for Thunar; a newer file installed later
  replaces it under the same name. `install` warns when `libfuse.so.2` is
  missing. Nothing is written to the manifest: `dots uninstall` leaves
  them. See `docs/DESKTOP.md` § AppImages.
- **`dots drivers` installs the GPU's Vulkan driver.** `mesa-vulkan-radeon`
  on AMD, `mesa-vulkan-intel` on Intel from Broadwell on, next to the video
  decoding driver. Without it mpv rendered through OpenGL instead of Vulkan.
- **Weekly SSD TRIM and zram swap tuning.** The services stage installs
  `/etc/cron.weekly/fstrim`, run by `snooze`'s `snooze-weekly` service (Void
  ran no TRIM at all), and, where swap is on zram, a sysctl file with
  `vm.swappiness = 180`. See `docs/HARDWARE.md`.
- **A project wiki.** Install and usage guides plus contributor pages, kept
  in `wiki/` and published to the GitHub wiki with
  `scripts/wiki-publish.sh`.
- **The clock opens a calendar.** A left-click on the clock shows this
  month's calendar under it, in the wallpaper's colours; click again or press
  Escape to close it. It used to be the month as a notification, which is
  still what you get without python3-gobject. See `docs/DESKTOP.md`.
- **The mouse pointer hides while you are not using it.** After 5 seconds
  without moving it disappears, and comes back on the next move
  (unclutter-xfixes). An existing `autostart.sh` gets the line to paste on
  the next installer run.
- **The screen fades before it locks.** 15 seconds before the idle lock it
  dims to 40%, and any key or mouse movement brings it back, with the night
  light tint and the brightness you had. The monitor now stays on behind the
  lock screen for the minute before it powers down, instead of turning off at
  the lock. See `KEYBINDINGS.md` § Lock and idle.
- **The desktop makes sounds.** A chime at login, a sound for each
  notification (a different one when it is critical), a tick on the volume
  keys and a shutter for a screenshot, from the freedesktop sound theme
  through PipeWire. Focus mode keeps notifications silent, and a burst plays
  one sound, not one each. `dwm-sound off` silences all of them. See
  `docs/DESKTOP.md`.
- **Apps set to start at login now start.** Turning on an app's own "start
  at login" switch (Syncthing, Discord, Nextcloud, KeePassXC) writes an entry
  to `~/.config/autostart`, and a dwm session used to ignore it.
  `dwm-xdg-autostart` now starts those entries once per login, not again on
  each dwm restart. An app that turned itself off with
  `X-GNOME-Autostart-enabled=false` stays off, and one broken entry no longer
  stops the others. `dwm-xdg-autostart --list` shows what would start. An
  existing `autostart.sh` gets the line to paste on the next installer run.
- **Qt apps follow the wallpaper.** qt5ct and qt6ct are installed and
  `QT_QPA_PLATFORMTHEME` is set for the session, so Qt5 and Qt6 apps (VLC,
  qBittorrent, KeePassXC, OBS) stop opening light and unstyled. Their colours
  come from the same palette as GTK and change with every wallpaper, even in
  apps that are already open. The theme's icons and font apply too. A
  `qt5ct.conf` or `qt6ct.conf` you already have is left alone. `dots doctor`
  checks the whole chain. See `docs/DESKTOP.md`.
- **A keyring that unlocks with your login.** gnome-keyring is installed
  and provides the Secret Service, so browsers, VS Code and git credential
  helpers stop storing passwords and tokens in plain text. ly's login unlocks
  it with your password, and the session bus starts it the first time an app
  asks, so nothing has to be added to `autostart.sh` or `~/.xinitrc`. Flatpak
  apps reach it through the Secret portal. `dots doctor` reports whether it
  is unlocked. See `docs/DESKTOP.md`.
- **The status bar shows icons instead of words.** `VOL 42%` is now
  `󰖀 42%`, `BT off` is `󰂲`, and so on, drawn from the Nerd Font glyphs in
  Cascadia Code NF. The icons follow the state: the speaker's waves follow the
  volume, the Wi-Fi bars the signal, the battery its charge, and a muted mic,
  muted speaker or powered-off Bluetooth shows only its crossed icon. The
  values are shorter too: disk space without "free", memory in use without
  the total, the temperature without "C", and the network without its
  name (nmtui, on a left-click, still shows it). The clock is unchanged.
  Rebuilding dwmblocks is not needed: `make install-scripts` (or any
  installer run) copies the new scripts in.

- **`Super` + `s` shows all your scratchpads at once.** It used to bring
  back one stashed window at a time, at whatever size it was stashed at,
  cycling on each press. Now one press brings every stashed window to the
  monitor you are on, filling the space under the bar: one fills it, two
  sit side by side, more stack on the right of the first. The next press
  hides them all; pressed on another monitor or tag, it brings them there
  instead. The drop-down terminal stays on its own key. Rebuild dwm.

- **Windows move and resize with the mouse the way Hyprland does.**
  `Super` + left-drag on a tiled window drops it into another window's
  slot and keeps it tiled (across monitors too); a floating one moves
  freely. `Super` + right-drag resizes a floating window from the corner
  you grabbed, without the pointer jumping to the bottom-right, and on a
  tiled window moves the master split and the window's own edge. Floating
  windows snap to each other's edges. `Super` + `Shift` + `k`/`j`/`o` make
  a tiled window taller, shorter, or even again; its height survives a
  dwm restart. Rebuild dwm.

- **Windows go back to a monitor you plug in again.** Unplugging a screen
  still brings its windows to the one left; plugging it back now returns
  them, on the tag they were showing (floating ones to their spot), even
  if dwm restarted in between, as it does on every wallpaper change. A
  window you moved by hand stays where you put it. Rebuild dwm.

- **The status bar text is on every monitor.** The clock, volume, battery
  and the rest used to sit only on the monitor holding the pointer and
  jump with it; now every monitor's bar shows them, and clicking a block
  works on any of them. The tray still follows the focused monitor.
  Rebuild dwm (`dots update`, or `scripts/install-suckless.sh`).

- **Capture just the monitor you are on.** The screenshot menu (`Print`)
  and the recording menu (`Super+r`) offer `monitor`: the screen under the
  pointer, at its exact edges. On two screens `full` takes both at once.

- **Save a monitor layout from `Super+Shift+d`.** Its new last entry, "save
  this layout as a profile", names and saves the current arrangement with
  autorandr; plugging the same screens in again restores it.
- **A place for this machine's own aliases.** `.zshrc` sources
  `~/.config/zsh/local.zsh` last, when it exists. The file is gitignored,
  so a host-only alias or export never ends up in a commit; `syl` opens it.

### Changed

- **The status bar polls less.** Temperature every 15 s (was 5), Bluetooth
  every 60 s, and the notification button every 30 s (it still updates at
  once when you click it or press a notification key); CPU and memory keep
  their 2 s and 10 s. Each poll starts a shell and its tools, so this is a
  CPU saving, and the temperature block no longer starts `cat` at all. The
  network block shows the Wi-Fi bars without the percent next to them.
  Rebuild dwmblocks (`dots update`, or `scripts/install-suckless.sh`).

### Removed

- **The pending-updates block.** It is gone from the bar; `dots update` or
  `xbps-install -Su` tells you what is pending.
- **The network and Bluetooth tray applets** (nm-applet, blueman-applet) no
  longer start at login. The bar's network and Bluetooth blocks do the same
  job (left-click them for nmtui and blueman-manager) without ~30 MB of
  GTK/Python resident. An existing `autostart.sh` is yours: delete their two
  blocks from it yourself, or keep them to keep the icons.
- **udiskie, the removable-drive automounter.** A USB stick or SD card now
  mounts with a click in Thunar's side pane (gvfs, already running for
  Thunar), and thunar-volman still auto-mounts while Thunar is open. Delete
  udiskie's block from an existing `autostart.sh` yourself;
  `sudo xbps-remove udiskie` removes the package.
- **picom's dimming of unfocused windows.** The 15 percent darkening added
  in 0.2.0 read as a blur over a remote-desktop session, and the session was
  smoother with the compositor stopped. Both `config/picom/picom.conf` and
  its template drop `inactive-dim` and the three focus keys that served it;
  picom now draws no per-window effect at all. An existing install picks it
  up on the next wallpaper change, or `pkill -USR1 -x picom` after copying
  the new file.

### Fixed

- **`dots doctor` no longer calls Qt themed when qt5ct or qt6ct is missing.**
  It checked the session variable and the confs, but not the packages that
  ship the plugins the variable names, so an install from before they joined
  `desktop.lst` read ok while Qt apps opened light. It now warns with the
  install command.
- **Zed draws at the same size as alacritty on every monitor.** With no
  `Xft.dpi` set, gpui took one scale factor from RandR (a laptop panel's 1.67)
  and used it for every window, external monitors included. `.zshenv` now
  exports `GPUI_X11_SCALE_FACTOR=1.3`, the factor alacritty already uses; a
  value already in the environment wins. Takes effect at the next login.
- **Firefox's Picture-in-Picture player floats.** It is a
  `_NET_WM_WINDOW_TYPE_NORMAL` window, so dwm tiled it across the whole tag
  like any other. A `rules[]` entry (instance `Toolkit`, title
  `Picture-in-Picture`, no class because that differs per packaging) floats
  it at the size Firefox asks for. `tests/dwm-runtime.sh` now probes
  instance/title rules, not only class ones. **Needs a dwm rebuild on an
  existing install** (`scripts/install-suckless.sh --skip-deps`).
- **Bluetooth headphones connect.** `libspa-bluetooth`, PipeWire's bluez5
  plugin, is now in `extra.lst`. Without it WirePlumber registered no A2DP
  or Handsfree profile with bluetoothd, so a headset paired but every
  connect failed with "Unknown error". Found on the dev host 2026-11-10.
- **`Super` + `a`'s listener no longer burns CPU on mouse movement.** It
  read every input event, every pointer move included, through a shell
  loop: about a tenth of a CPU core over a session. Now only key events
  reach it.
- **`Super` + `a` no longer stops working for the rest of the session.** Its
  listener quit, silently, whenever another program briefly held the
  keyboard events it reads; now it waits and starts listening again, and
  writes why to `~/.local/state/dots/shotkey.log`.
- **`Super` + `a` is ready in about a second, and the dropdown stays in the
  shot.** Before, a 4K screen waited about 4 seconds for the frozen frame to
  be encoded before the selector appeared, and with a dropdown open the
  selector could not start at all: the dropdown holds the mouse, so your
  click closed it instead. The new `dwm-shotselect` freezes the screen in
  memory, shows the frozen picture, and you drag on that; only the selected
  part is encoded. All region shots use it (`Shift` + `Print` and
  `Super` + `Shift` + `a` too); without python3-gobject they fall back to
  slop.

- **Typing in tmux no longer leaves junk on screen.** tmux names its
  terminal `tmux-256color`, and Void ships that terminfo entry in
  `ncurses-term`, which was never installed. Without it the shell inside
  tmux could not clear a line. `ncurses-term` is installed now, tmux falls
  back to `screen-256color` until it is, and alacritty gets true colour
  inside tmux.
- **A region screenshot now catches open dropdowns and menus.** The region
  key moved from `Super` + `p` to `Super` + `a`, for one hand, and it no
  longer closes an open browser dropdown. Any grabbed hotkey took focus
  from the window and the browser closed the dropdown on that, so this key is
  read without a grab by a new listener, `dwm-shotkey`, and the selector runs
  without its keyboard grab. Escape still cancels. An existing install must
  add the listener to its `autostart.sh`; the installer prints the line.
  `xinput` moved to `desktop.lst`, and st and alacritty ignore `Super` + `a`
  instead of typing an "a". `Super` + `Shift` + `a` is the same shot after 3
  seconds (`dwm-screenshot --delay N`).

- **Sending a scratchpad to a tag takes it out of the scratchpad set.**
  `Super` + `Shift` + `<N>` on a shown scratchpad moved it to tag N, but it
  stayed in the set, so the next `Super` + `s` pulled it back and hid it
  again; you had to press `Super` + `=` first, while it was still focused.
  Now giving it a tag (`Super` + `Shift` + `<N>`, `Super` + `Ctrl` +
  `Shift` + `<N>`, or `Super`-clicking the tag bar) also takes it out of
  the set and tiles it like any other window. Rebuild dwm.

- **`Super` + `s` shows your scratchpads on a tag that already has
  windows.** They opened behind that tag's tiled windows: focused, but out
  of sight, so it looked as if nothing happened. On an empty tag nothing
  covered them. Now they are raised above everything on the tag. Rebuild
  dwm.

- **The dwm tests no longer run a stale build.** `tests/dwm-runtime.sh`
  and `tests/dwm-multimon.sh` fail, with the rebuild command, when the
  built dwm is older than its sources, instead of testing old code.

- **A screen turned back on keeps your brightness.** On a desktop the
  brightness keys dim through xrandr gamma, and a screen that came back
  from a hotplug, a `Super+Shift+d` layout or an autorandr profile started
  at full brightness beside a dimmed one. The last level is now put back
  on every screen after each switch (`dwm-brightness sync`, run by
  `dwm-display` and a new autorandr hook, `20-dots-brightness`). The
  brightness keys also stopped reporting an error while a connected
  screen is switched off: that screen is skipped until it is on again.

- **The dwm runtime test no longer starts your session's autostart.**
  `tests/dwm-runtime.sh` ran dwm with your HOME, so on a dots desktop the
  autostart patch launched your real `autostart.sh` against the test's
  display (daemons included; `dwm-audiowatch` talks to your real
  PipeWire). It now runs dwm in a sandbox HOME and checks that the
  sandbox's stand-in is the one that ran.
- **Two screenshots in the same second no longer overwrite each other.**
  File names have seconds resolution, so the second one replaced the
  first; it is now saved as `…-2.png`. Recordings get the same treatment
  (a restart within a second made ffmpeg refuse the existing file).
- **`Super+Shift+d` no longer resets the screen you are using.** Its
  presets ran `--auto` on screens that were already on, which put them back
  on their preferred mode (any mode or refresh rate chosen by hand was
  lost), and they made the first connected output primary instead of the
  one that was. A screen that is on now keeps its mode.
- **clipmenud is stopped at logout again.** Void's `clipmenud` is an
  `env bash` script, so its process is named `bash` and the `.xinitrc`'s
  `pkill -x clipmenud` matched nothing: it outlived the session, writing to
  ly's TTY. It is matched by `-f '/clipmenud$'` now, in the logout step and
  in autostart's already-running guard. An existing `~/.xinitrc` with the
  old line is told the one line to replace on the next install or update.
- **A theme missing a colour no longer logs you out.** A `colors.dcol`
  lacking a key some template uses (a hand-made or third-party theme) was
  rendered anyway; dwm exited on the unallocatable colour and the session
  ended, and the next login hit the same cache. `dots theme` and the
  template engine now refuse such a palette before anything is written,
  naming the missing keys.
- **`dots update` refuses a mistyped flag before it pulls.** A flag
  `install-void.sh` does not take (`--skip-sucless`) used to be passed on
  after the fetch and fast-forward, so the checkout was updated and nothing
  was installed. It is now refused first, with nothing fetched.
- **Help and messages speak Void.** `install-void.sh --help` no longer says
  the port is in progress and the script works on neither distro, or that
  `--only-install` installs dnf packages; `dwm-record`'s missing-ffmpeg error
  names `ffmpeg6`. `tests/runtime-text-void.sh` holds every `--help` and
  printed message to that.
- **The theme menu no longer waits behind a wallpaper change.** `dots theme
  --list` (which builds the Super+Shift+t menu), `--help` and
  `dots wallpaper --login-random` no longer wait for a change in progress,
  and the wallpaper picker no longer blocks every other change while it is
  open. Only the change itself takes the lock.

- **`dots uninstall --dry-run` previews every category.** It asked each
  category's y/N question first, so without a terminal (or answered N) it
  printed "skipped" for all of them and showed nothing. A dry run now asks
  nothing.
- **An uninstall that keeps no copy of its log exits 0.** Answering yes to
  removing the install state and no to keeping the log stopped the script
  with an error just before "uninstall complete".

- **`install-void.sh --dry-run` runs to the end on an up-to-date install.**
  It stopped silently at the migrations step whenever there was nothing to
  migrate, which is the usual case.

- **`dots theme --help` lines up.** Its `--wallbash` line wrapped, and the
  wrapped half sat four columns off once the name read `dots theme`. It and
  `dots wallpaper --help` also no longer start with a blank line.

- **A newer ly reaches existing installs.** When dots pins a newer ly, the
  next install run rebuilds it instead of keeping the old build forever.
  Your `/etc/ly/config.ini` is kept as it is, files the new version no
  longer ships are removed, and the login screen you are using is not
  restarted: the new ly starts at the next boot.
- **`--help` shows the whole header.** `symlinks.sh --help` stopped
  mid-sentence and `install-void.sh --help` left out its later paragraphs;
  both now print their full header comment. `install-void.sh --help` no
  longer adds a run to `install.log`.
- **The test suite passes on a desktop that has autorandr or a system
  `Adwaita-dark` theme.** Two tests reached the real tools and themes
  instead of their fakes; CI never has those installed, so only a local
  run failed.
- **`dots update` no longer reports "nothing to pull" for a branch deleted
  on GitHub.** An install that followed the `void` branch, deleted once the
  Void port merged, stayed on 0.4.0 without a word. The update now stops,
  names the deleted branch and tells you to `git switch main`.
- **After an update, you are told when dwm or the bar still runs the old
  build.** Rebuilding under a running session replaced the programs on disk,
  but the running dwm and dwmblocks kept the old code until the next theme
  change or login. The installer now ends with the command that restarts
  each one in place (windows and tags are kept), and `dots doctor` warns
  until it is done. A rebuild that changed nothing stays quiet.
- **An install you stopped with Ctrl-C is finished by the next
  `dots update`.** When the same version had installed fully before, the
  interrupted run still counted as finished, and `dots update` said "already
  up to date". A full run now counts as finished only once it reaches its end.
- **Two wallpaper or theme changes at once no longer mix.** Pressing the
  random-wallpaper key twice could leave the second wallpaper on screen with
  the first one's colours. Changes now run one after another, and the last
  one you started is the one you see.
- **No more `missing terminating ' character` warning on every theme or
  wallpaper change.** A comment in the X resources template had an
  apostrophe, which the preprocessor `xrdb` runs reads as the start of a
  character literal. Harmless, but it was printed every time.
- **Choosing wallpaper colours with `dots theme --wallbash` sticks.** If a
  static theme had been applied before, the next `dots update` from your
  session put that theme back. The wallpaper colours are now remembered as
  your latest choice.

## [0.5.0] - 2026-10-19

### Added

- **Install Void itself from the live ISO** (first part of scope J).
  `scripts/install-live.sh`, run as root on the Void live ISO against a root
  you have partitioned and mounted at `/mnt`, installs base-system with the
  `linux` kernel and `linux-lts` as a backup. It sets the hostname,
  timezone, keymap and locale, creates your user in wheel with sudo, and
  installs GRUB for UEFI or BIOS. It asks with `dialog` menus, or reads
  `--answers FILE` for an unattended run; `--dry-run` writes nothing.
  Partitioning and encryption come in later parts.
- **The live-ISO install now ends in the finished desktop** (scope J, J-2).
  After the base system, `install-live.sh` copies the repo into your
  `~/dots` and runs `install-void.sh` as you inside the new system, using a
  temporary password-free sudo rule that is removed on every exit path. It
  then unmounts the target and offers the reboot (`--reboot` reboots
  without asking). The first boot opens the ly login screen. `--skip-dots`
  stops at the bare tty system as before.
- **The live-ISO install now partitions the disk too** (scope J, J-3).
  `install-live.sh` lists the disks it may erase, never the live medium,
  one in use elsewhere, or one under 12 GiB. You pick one and type its name
  to confirm. An answers file names it twice instead: `DISK=` and `WIPE=`.
  The disk gets GPT: on UEFI a 1 GiB EFI partition, on BIOS a 1 MiB
  bios_grub partition, then a 1 GiB `/boot` and ext4 root on the rest. It
  is mounted at `/mnt`. Swap is zram first (half of RAM, zstd) and a
  swapfile behind it: the size of RAM, at most 8 GiB and at most a tenth of
  the root partition. Re-running after a crash picks up the already
  formatted disk. `--target DIR` still installs onto a root you mounted
  yourself, with zram but no swapfile.
- **The live-ISO install can encrypt the disk** (scope J, J-4). After you
  pick the disk, `install-live.sh` asks whether to encrypt it (No unless
  you choose it). Yes puts the root partition in LUKS2 (argon2id) and asks
  for the passphrase twice. `/boot` stays unencrypted, and you type the
  passphrase once at boot, in the keymap you chose, for both kernels. An
  unattended run names a file holding only the passphrase:
  `LUKS_PASSFILE=/root/pass`, owned by root and mode 600. The answers file
  itself never holds it. A re-run after a crash picks up the encrypted disk
  when the passphrase opens it.
- **A guide to the live-ISO install** (scope J, J-5). `docs/LIVE-INSTALL.md`
  walks through it from booting the ISO to the first login: what it needs,
  every flag and answers-file key, the disk layout, encryption, re-runs and
  known caveats. `docs/live-answers.example` is a commented answers file to
  copy. It is refused until you paste in your own password hash, so a copy
  can never install a password somebody else knows. `install-live.sh
  --help` now prints the full flag descriptions, not just the one usage
  line.
- **Notification centre.** `Super` + `Ctrl` + `n`, or a left-click on the
  bell in the bar, opens dunst's history as a list under the right end of the
  bar. Open a notification (shows it again and opens its link) or delete it,
  clear them all, or switch focus mode. dmenu gained `-x`, `-y` and `-z` to
  place it there.
- **Focus mode button.** The bar always shows a bell with the number of past
  notifications, or `FOCUS` while notifications are held back. Right-click
  switches focus mode. It replaces the `DND` block, which appeared only while
  paused.

### Fixed

- **Ctrl-C stops an install.** A Ctrl-C that landed while xbps-install
  verified signatures was swallowed: xbps exited 0, so the package stage,
  the suckless build and the rest of `install-void.sh` ran on to the end.
  Every script `install-void.sh` runs now stops on an interrupt (exit 130).
  From the live ISO, the interrupt never reached the install running inside
  the target at all, and the half of it that kept going lost its temporary
  sudo rule. `install-live.sh` now stops everything still running in the
  target first, then removes the rule.
- **The first login after a fresh install no longer fails.** ly put the
  cursor on the user line until someone had logged in once, so a typed
  password went nowhere and Enter sent an empty one ("authentication
  error"). The login screen now starts on the password field
  (`default_input = password`, written with ly's colours and put back by
  `dots uninstall`). An existing install picks it up on the next
  `dots update` or switch to a static theme (`dots theme <name>`).
- **No DNS on the first boot after a live-ISO install.** `xchroot` leaves an
  empty `/etc/resolv.conf` in the new system, and openresolv never replaced
  it, so nothing resolved until `resolvconf -u` was run by hand. The
  installer now removes that file while it is still empty.
- **A wallpaper or theme change no longer ends focus mode or empties the
  notification centre.** The theming engine used to restart dunst; it now
  reloads dunst's settings in place and keeps focus mode on.
- **Volume, microphone and brightness pop-ups no longer fill the
  notification centre.** They still show; they just do not go into history.
- **The volume block shows the real level after login.** On Void, PipeWire
  starts next to dwm, so the block was drawn before WirePlumber restored the
  saved volume and kept the old figure until the first volume key. A small
  watcher (`dwm-audiowatch`, started from `autostart.sh`) now follows
  PipeWire's events and redraws the volume and mic blocks. An existing
  `autostart.sh` is yours and is not rewritten: the installer prints the
  line to add.

### Changed

- **nsxiv, the image viewer, is Void's package now** instead of a copy
  built from `suckless/nsxiv`. It is the same upstream version with the
  same default config, so images open exactly as before. Two build-only
  dependencies, `imlib2-devel` and `libexif-devel`, are no longer
  installed. Upgrading runs a migration that removes the old build from
  `/usr/local`, where it would shadow the package, and the build leftovers
  in `suckless/nsxiv/`. A `config.h` you edited there is kept, and named.
- **The target is now Void Linux (glibc), not Fedora Server.** The installer
  is renamed `scripts/install-void.sh`.
- **Package lists use Void names**, checked against a snapshot of Void's repo
  index by a new test (`tests/void-pkgnames.sh`). clipmenu and starship now
  come from the distro's own repo, and the full ffmpeg build replaces
  ffmpeg-free plus the RPM Fusion swap.
- **Cascadia Code NF ships with dots.** Void does not package it, so the two
  variable Nerd Font faces are vendored in `assets/fonts/` and installed to
  `~/.local/share/fonts/`. `dots uninstall` removes them again.
- **Packages install with xbps.** Every run first syncs, updates xbps, and
  upgrades the whole system (`xbps-install -Su`), because Void does not
  support partial upgrades. Then each tier installs in one transaction.
  `dots uninstall` removes recorded packages with `xbps-remove -R`, skipping
  any you already removed. `dots version` reports `os_version` instead of
  `fedora_version`.
- **The editor comes from Void's nonfree repository.** The installer enables
  it (`void-repo-nonfree`) and installs `sublime-text4`. `dots uninstall`
  disables nonfree again only if the installer enabled it and nothing
  installed still comes from it.
- **Services run under runit.** The installer enables `dbus`, `elogind`,
  `NetworkManager` and `bluetoothd` (turning off `dhcpcd`/`wpa_supplicant`
  once NetworkManager is on), and adds you to `network`, `bluetooth` and
  `kvm`. It stops early, saying how to fix it, if you are not in `wheel`.
- **ly is built from source**, pinned to v1.4.1 and built with zig 0.16.0
  (an official tarball checked by sha256, used for the build only). It takes
  over tty2 from its getty; tty1 stays a rescue login. `dots uninstall`
  removes the files it built and gives tty2's getty and `dhcpcd` back.
- **The session starts its own D-Bus bus and PipeWire.** `~/.xinitrc`
  re-runs itself under `dbus-run-session`, hands the display to D-Bus
  activation (the desktop portal starts on demand), and starts `pipewire`,
  which brings up WirePlumber and the PulseAudio server through two links in
  `~/.config/pipewire`. All of it stops when you log out. An existing
  `~/.xinitrc` is told which lines to add (`docs/THEMING.md`, Desktop
  portal).
- **`dots drivers` uses Void's packages.** Video decoding comes from
  `intel-media-driver`, `libva-intel-driver` or `mesa-vaapi` in the main
  repo, with no third-party repo. Missing firmware is looked up in the
  `linux-firmware*` packages' file lists. Microcode is `intel-ucode` (nonfree)
  or `linux-firmware-amd`, with the initramfs rebuilt. NVIDIA is still only
  reported, now with Void's `nvidia*` packages. Laptops get
  `power-profiles-daemon` and its runit service instead of tuned. Virtual
  machines are recognised from the CPU's `hypervisor` flag, and get the SPICE
  agent's `spice-vdagentd` service enabled.
- **The power menu and status bar speak Void.** Suspend, reboot and shut
  down go through elogind's `loginctl`. The `UPD` block counts pending
  updates with a local `xbps-install -nu` (no network), and right-click runs
  `sudo xbps-install -Su`. fastfetch shows the Void logo. `dots doctor`
  says when you are missing one of the `network`, `bluetooth` or `kvm`
  groups, or were added to it but have not logged in again.
- **Tested end to end on a Void Linux virtual machine**: install, login
  through ly, the session, audio, the portal, power actions and `dots
  doctor`. `docs/HARDWARE.md` now covers a VM's screen and login-screen
  size.
- **CI runs in Void's own image** (`ghcr.io/void-linux/void-glibc-full`):
  the suckless builds, dwm under Xvfb, the ASan check, a live check of every
  package name, and the full installer. Runit services are linked into the
  default runsvdir when `/var/service` is not live (a container or chroot),
  and microcode rebuilds the initramfs of the installed kernels.
- `Super` + `Ctrl` + `n` opens the notification centre. It used to re-show
  the last closed notification; **open** in the centre does that for any of
  them.
- `jq` and `xdg-utils` are in the desktop package tier: the notification
  centre needs `jq` to list notifications and `xdg-open` to open their links.
  A failed install of either is now reported in red.

- **Faster installs.** Each package tier now installs in one dnf transaction
  instead of one per package (about 130 dnf runs on a fresh install), with
  dnf's progress shown as it downloads. If the transaction fails, packages are
  retried one at a time, so the failure is still named.
- **dnf drops slow mirrors.** The installer writes
  `/etc/dnf/libdnf5.conf.d/30-dots-speed.conf`: fastest mirror, 10 parallel
  downloads, and a 20 KiB/s floor. Before, a mirror sending 3 KiB/s held a
  fresh install for an hour. `dots uninstall` removes the file while it is
  unedited. Repository metadata is refreshed once, up front.
- **CI install job times out at 20 minutes** instead of 90. With batched
  installs a leg takes about 3 minutes, so a hung run now fails in 20 minutes
  rather than holding a runner for an hour and a half.

### Removed

- `dots-session.target`, the systemd user unit that started
  `graphical-session.target` for the portal. Void has no systemd user
  manager; the session bus does that job.
- The clipmenu COPR, Sublime HQ's rpm repo and RPM Fusion (with its ffmpeg
  swap). Void's main repo has clipmenu and a full ffmpeg.
- The dnf speed settings file (`/etc/dnf/libdnf5.conf.d/30-dots-speed.conf`),
  the starship download script and the `fd` shim. Void packages starship and
  fd under their real names, and xbps has no speed setting to tune.

- The `C Development Tools and Libraries` group install. It failed on every
  Fedora 44 run without saying why; `packages/build.lst` already declares the
  toolchain.

## [0.4.0] - 2026-10-14

### Added

- **Virtual machines are recognised.** `dots drivers` and `dots doctor` now
  report a VM as `vm (kvm)` rather than an unknown chassis. A VM always gets
  desktop behaviour, even if the hypervisor exposes a laptop chassis or a
  battery.

### Changed

- **Fedora Server is the supported target.** The docs promised Fedora
  Workstation too, but it was never run, and nothing reconciles its GNOME
  login screen (GDM) with dots' ly. The installer now prints a note when it
  finds GDM enabled, then carries on.
- **picom's backend is chosen by `dwm-picom`, and a VM always gets
  `xrender`.** The choice used to be a probe pasted into your `autostart.sh`,
  so later fixes could never reach an existing install, and a VM with 3D
  passed through still got `glx`, the backend that froze the screen on the
  first VM install. `dwm-picom` now decides: xrender in any VM, glx only on
  bare-metal hardware 3D. It is updated with dots. `dots doctor` warns when
  picom runs a backend this machine should not use. An existing
  `autostart.sh` is told to replace its picom lines with `dwm-picom &`.

### Fixed

- **Every `dwm-*` command answers `--help`.** Eight of them (`dwm-apps`,
  `dwm-clipmenu`, `dwm-display`, `dwm-emoji`, `dwm-keys`, `dwm-powermenu`,
  `dwm-theme`, `dwm-wallpaper`) opened their menu instead, and
  `dwm-colorpicker --help` failed without ImageMagick. Each now prints what
  it does and its key.
- **The last false "installed:" lines are gone from re-runs.** The clipmenu
  and Sublime Text steps still reinstalled and announced `clipmenu`,
  `clipnotify` and `sublime-text` every time, and re-enabled the clipmenu
  COPR, printing Fedora's "Enabling a Copr repository" notice. Each is now
  skipped when it is already there.

## [0.3.0] - 2026-10-14

### Added

- **Power profiles on laptops.** `Super+Shift+p`, or `profile` in the power
  menu, switches between power-saver, balanced and performance through
  `tuned-ppd`. It is installed, with `tuned` enabled so the choice survives
  a reboot, on laptops only. On a desktop the key explains why nothing
  happens.
- **Laptop touchpads tap to click.** On a laptop, `dots drivers` installs
  touchpad settings for Xorg: tap-to-click, natural scrolling, palm
  rejection while typing, and a two-finger click as a right-click. They
  apply to touchpads only, from the next login. An edited copy is never
  overwritten or uninstalled. `dots doctor` checks it.
- **A battery block for laptops.** The bar shows `BAT 84%`, with `+` while
  charging, and warns once at 15 % and once (critical) at 5 % on battery.
  Left-click shows the time left. It is invisible on a desktop. No new
  daemon: the block's own 60-second refresh does the checking.
- **Laptops are supported, and dots tells them apart from desktops.**
  `dots drivers` and `dots doctor` now say whether this machine is a laptop
  or a desktop, from the firmware's chassis type or a system battery. On a
  laptop, the brightness keys dim the real backlight (`brightnessctl`, which
  is installed on laptops only) and the bar shows `BL`. A desktop keeps
  xrandr gamma and the `GAMMA` label, exactly as before. Battery, touchpad
  and power-profile support follow. See `docs/HARDWARE.md`.
- **`dots drivers` installs what your hardware needs.** It reads the GPUs,
  the CPU and this boot's kernel log, and installs the matching video
  decoding driver (Intel old or new, AMD's freeworld mesa), any firmware a
  driver failed to load, CPU microcode and fwupd. The installer runs it too,
  so `intel-media-driver` is no longer installed on machines without an
  Intel GPU. An NVIDIA card is identified and the exact commands for its
  driver branch are printed, Secure Boot steps included, but the driver is
  never installed for you. `dots doctor` reports the same things, including
  pending firmware updates. See `docs/HARDWARE.md`.
- **Arabic renders properly next to English.** Noto Sans Arabic and Noto
  Naskh Arabic are installed, and a new `~/.config/fontconfig` (linked from
  `config/fontconfig/`) puts them directly behind the Latin faces, so Arabic
  in GTK apps, the browser and Flatpak apps uses them instead of whatever the
  system ranks next. dwm's window title and every dmenu menu now join Arabic
  letters and lay them out right to left (new `bidi` patches, built against
  FriBiDi). Terminals still show Arabic unjoined; `docs/FONTS.md` explains
  why, and covers the whole font stack.
- **Default apps for images, video and text.** Images open in **nsxiv**,
  built from source with the other suckless programs (Fedora does not package
  it) and themed from the wallpaper. Video and audio open in **mpv**, with a
  config for HDR tone-mapping and hardware decoding. Text and code open in
  **Sublime Text**, installed from Sublime HQ's signed repo, with nvim kept
  as the fallback. Firefox still opens web pages and PDFs, and file-roller
  still opens archives.
- **HEVC and HDR video play.** Fedora's own ffmpeg cannot decode HEVC, so the
  installer enables RPM Fusion free and nonfree, swaps in RPM Fusion's
  ffmpeg, and installs `intel-media-driver` for Intel hardware decoding.
  `dots uninstall` swaps ffmpeg back and removes each repository it added
  once nothing installed still comes from it.
- **An existing install picks up new default apps** on its next re-run or
  `dots update`, as long as you never edited `~/.config/mimeapps.list`.

- **A wallpaper collection, and a new install opens on one of them.** The
  installer shallow-clones the 189-image wallpaper repo (about 400 MB to
  download, 780 MB on disk) into
  `wallpapers/dots/` in your pictures folder, and `dots update` pulls new
  images. A new install starts on a random one instead of the generated
  gradient. Uninstall removes the clone only while it is unchanged: an image
  you added keeps the folder. Run the installer with `DOTS_WALLPAPER_REPO=`
  to skip the download.

- **`dots wallpaper --login-random on` picks a new wallpaper at every login.**
  Off by default; `off` and `status` do what they say. An `~/.xinitrc` from an
  earlier install needs three lines, which the command prints.

- **`Super` + `space` opens a launcher that lists applications, not commands.**
  `dwm-apps` shows the installed `.desktop` entries by name, like rofi's drun,
  instead of `dmenu_run`'s every binary on `PATH`. It hides entries marked
  `NoDisplay` or `Hidden` and opens `Terminal=true` apps in alacritty. A
  `dots-st.desktop` keeps the st fallback terminal reachable from it.

- **The ly login screen follows the theme.** Its border takes the console
  colour nearest the active static theme's accent (the same accent as dwm's
  focused border — a Linux console has 16 colours, so a theme's exact hex
  would draw white), with a big clock and no version string. Written at install and on every
  `dots theme <name>`, which asks for sudo in a terminal and, from the theme
  keybinding, sends a notification instead of hanging on a prompt. `dots
  login-theme` applies it by hand; `dots uninstall` restores ly's own values.

### Changed

- **The GTK UI font is now Noto Sans 10** (was JetBrains Mono 10) in all
  four themes. Terminals, the bar and dmenu stay on Cascadia Code NF. Run
  `dots theme <name>` to apply it to an existing install.

- **Keybindings remapped.** Terminal `Super` + `Return` (zoom moves to
  `Shift` + `Return`), close window `Super` + `Shift` + `q`, quit dwm
  `Super` + `Shift` + `Escape`, layout toggle `Super` + `Ctrl` + `space`,
  scratchpad `Super` + `s` / `Shift` + `s`, lock `Super` + `Shift` + `l`,
  wallpaper picker `Super` + `Shift` + `w` (random is now `Super` + `w`), theme
  menu `Super` + `Shift` + `t`. New: `Super` + `p` drags a region to the
  clipboard, and `Super` + `Alt` + `p` copies the whole screen to the clipboard
  and saves it as a file. An existing install gets the dwm half on its next
  `dots update`, followed by a logout.

- **Every keybinding is on Super.** dwm's `MODKEY` is now `Mod4Mask`, so the
  window-management keys moved from Alt to Super (`Super` + `p`, `Super` +
  `1`–`9`, `Super` + `h`/`l`, …). Four sxhkd keys moved out of dwm's way:
  firefox `Super` + `Shift` + `b`, lock `Super` + `Escape`, monitor menu
  `Super` + `Shift` + `d`, emoji `Super` + `;`. Alt now reaches applications —
  tmux's `Alt` + `h`/`j`/`k`/`l`, `Alt` + `1`–`9` and `Alt` + `Tab` were
  swallowed by dwm until now. `tests/key-collisions.sh` fails the build when
  dwm and sxhkd grab the same chord.
- Each suckless build now regenerates a `config.h` / `blocks.h` you never
  edited when its `*.def.h` has changed (the old copy is kept as
  `<name>.pre-<timestamp>`); an edited one is kept and the build prints the
  `diff` to merge by. Until now only the 0.1.0 → 0.2.0 migration did this, so
  any later `config.def.h` change — this one included — never reached an
  existing install.

### Fixed

- **Re-running the installer no longer claims to reinstall everything.** It
  printed `installed:` for every package already on the system, and a dry
  run said both "would install" and "installed" for each. Packages that are
  already there are now skipped without calling dnf, which also makes a
  re-run noticeably faster. Each list reports what it actually installed,
  plus one "N already installed" line. Packages are now recognised by what
  they provide, too: on a machine that already had Thunar, the installer
  claimed it as its own, and `dots uninstall` would have removed it. An
  install made before 0.3.0 may still carry that claim. If Thunar was on
  your machine before you installed dots, delete the line that reads
  `PACKAGE` then `thunar` from `~/.local/state/dots/manifest`.
- **`dots doctor` no longer fails `ffmpeg-free` after the RPM Fusion swap.**
  The installer replaces it with RPM Fusion's `ffmpeg`, which conflicts with
  it, so it is never installed again. Doctor now reports it as replaced
  instead of missing, as the installer already did.
- **`dots doctor` says when the GPU is virtual.** Its drivers section used to
  stay silent about a VM's emulated GPU. It now confirms no driver is needed,
  and an unrecognised GPU vendor shows as skipped.
- **`dots update` finishes an install you stopped partway.** It used to read
  the commit each install stage records as it *starts*, so after a Ctrl-C in
  the package stage it said "already up to date" and installed nothing.
  `install-fedora.sh` now records a separate stamp only when a full run
  reaches its end, and `dots update` reads that. A lone `--only-<stage>` run
  does not count as finished either.

- **An update no longer resets your colours to `dark`.** Re-running the
  restore stage with a display (`dots update` from a terminal in your session)
  applied the `dark` theme every time, discarding colours taken from your
  wallpaper or a static theme you had switched to. It now re-applies the
  theme you last chose.

- **The wallpaper download shows progress.** The 400 MB clone printed one
  line and then nothing for a minute or more, which looked like a hang. git's
  progress now goes to the terminal, never into `install.log`.

- `dots update` said "already up to date" whenever its own pull brought
  nothing in, even when the install was from an older commit — which is
  every 0.1.0 install, since those get `update.sh` from a `git pull` done by
  hand. It now compares the commit the manifest says was installed with the
  checkout and re-runs the installer when they differ; `--dry-run` says so.

## [0.2.0] - 2026-10-12

### Added

- `dots update`: pulls the repo (fast-forward only) and re-runs the
  installer, which migrates, installs newly declared packages, rebuilds and
  prints any lines your own `autostart.sh`/`.xinitrc` still need. It refuses
  a dirty tree, a detached HEAD, a missing upstream or a diverged branch
  without touching anything; `--dry-run` lists what would come in.
- The first real migration, 0.1.0 → 0.2.0. It refreshes the suckless
  headers an old build generated (`config.h`, dwmblocks' `blocks.h`), so an
  existing install picks up the new keys, window rules and the DND block. A
  header you edited is kept, and the migration names the upstream changes
  to merge into it. Nothing is deleted: a refreshed header is renamed
  `*.pre-0.2.0`.
- A default wallpaper. A static theme apply renders a gradient from the
  theme's own colours, so a fresh install is no longer a black screen. A
  wallpaper you set yourself is never replaced, and no image is committed
  to the repo.
- Unfocused windows are slightly dimmed by picom. Shadows, rounded corners
  and blur stay off.
- The wallpaper is re-painted after every display change: an autorandr
  `postswitch` hook (at login, on hotplug, and on a profile load) and
  `dwm-display` (Super+d). Before, switching to a saved 1920x1080 layout at
  login left the wallpaper covering only the old 1280x800 corner.
- Inside a VM, `spice-vdagent` (new, in `extra.lst`) resizes the screen to
  the viewer window and shares the clipboard. It never starts on real
  hardware.
- The bluetooth tray icon (`blueman-applet`) starts at login when a
  bluetooth adapter exists. blueman was already installed, but its autostart
  entry is never read in a dwm session.
- A pop-up with a progress bar when the volume, mic or brightness keys are
  pressed (`dwm-osd`, a dunst notification that replaces itself). No new
  packages.
- A `NET` block in the bar: Wi-Fi name and signal, `eth` for a wired link,
  or `off`. Left-click opens `nmtui`. An existing install needs
  `rm suckless/dwmblocks/blocks.h` before rebuilding, because the generated
  `blocks.h` is never overwritten.
- `Super` + `/` opens a searchable list of every keybinding (`dwm-keys`),
  read from `KEYBINDINGS.md`. A new test fails the build when a key in
  `sxhkdrc` has no row there.
- GTK2 apps follow the wallpaper colours, most importantly the password
  prompt (`lxpolkit`), which used to be GTK2's light default. A new template
  writes `~/.gtkrc-2.0`. Fedora 44 no longer packages a dark GTK2 theme, so
  this is a complete set of colours rather than tweaks. A `~/.gtkrc-2.0` of
  your own is never replaced; delete it to use the generated one.
- The GTK desktop portal (`xdg-desktop-portal-gtk`, with `dconf` and
  `dbus-daemon`, in `extra.lst`) and a `portals.conf` that selects it. The
  installer also sets the 'prefer dark' colour scheme, so libadwaita apps,
  Firefox, Chromium and Electron apps use dark mode. It is set only if
  nothing had set it before, and `dots uninstall` resets it unless you
  changed it since.
- Flatpak integration. `flatpak` (in `extra.lst`), the Flathub remote added
  to your user installation, and four read-only global overrides
  (`~/.local/share/icons`, `xdg-config/gtk-3.0`, `xdg-config/fontconfig`,
  `xdg-data/themes`).
  Flatpak apps get the dots cursor and icons and the wallpaper accent
  colours of GTK3 apps; dark mode reaches them through the portal above.
  Settings you already had are left alone, and `dots uninstall` reverts
  only what the installer added: the remote stays while an installed app
  still comes from it. `GTK_THEME` is deliberately not set, because it
  breaks the layout of GTK4/libadwaita apps. `dots doctor` checks the
  overrides and the remote.
- Flatpak app launchers are on every zsh's `PATH`: the user and system
  `flatpak/exports/bin` directories, after everything else, listed by app ID
  (`org.xfce.mousepad`). dmenu (`Mod` + `p`) lists them when the session
  itself was started through your login zsh, the same condition that puts
  `~/.config/dwm/bin` on dwm's `PATH`. Log out and back in to pick it up.
- `dots doctor`: a read-only health report covering:
  - the install: manifest, links, login shell, the login service;
  - every package list, with each missing desktop package's consequence;
  - the X session daemons, the picom backend and the theme;
  - audio, network, bluetooth and the dark-mode setting.

  Each problem names the command that fixes it. `--tsv` prints the same
  checks for scripts. It exits 1 when something the install promises is
  broken.
- `Super` + `.` opens an emoji picker (`dwm-emoji`): every emoji from
  Unicode's data with its name, copied to the clipboard. New package:
  `unicode-emoji`.
- `Super` + `r` starts and stops a screen recording (`dwm-record`): full
  screen or a region, VP9/WebM to `~/Videos/recordings`, no audio. New
  package: `ffmpeg-free`.
- A night light (`dwm-nightlight`, `Super` + `n` toggles): the screen warms
  to 4000 K from dusk to dawn on fixed times. While it runs the brightness
  keys go through it, so the two no longer undo each other. New package:
  `gammastep`.

- `CHANGELOG.md` and `CONTRIBUTING.md`.
- Tests for the seven untested `config/dwm/bin/` scripts (brightness, lock,
  screenshot, powermenu, clipmenu, theme, wallpaper). All nine now have one.
- `tests/install-uninstall-symmetry.sh`: restore then uninstall must return a
  sandboxed home to exactly what it was.
- Dependabot for GitHub Actions and pre-commit hook versions. A bot bump of a
  linter stays red until CI's copy of that pin moves with it.

- `Super` + `` ` `` (grave) toggles a drop-down terminal at the top of the
  screen, starting it the first time; while hidden it is a scratchpad like
  any other (`Mod` + `-` cycles it).
- The status bar answers clicks the way the keys do: scrolling or clicking
  VOL, MIC and GAMMA shows the same pop-up; scrolling GAMMA changes it and a
  left-click toggles night light; CPU, MEM and TEMP open htop; a right-click
  on UPD runs `sudo dnf upgrade --refresh` in a terminal and refreshes the
  count when it finishes. Every terminal a click opens floats.
- Do not disturb: `Super` + `Shift` + `n` pauses notifications and a `DND`
  block appears in the bar (click it to resume); `Super` + `Ctrl` + `n`
  re-shows the last one. `dots doctor` warns while it is left on. An
  existing install needs `rm suckless/dwmblocks/blocks.h` before rebuilding.
- The network tray icon (`nm-applet`) starts at login while NetworkManager
  runs, and `xdg-user-dirs-update` runs at every login. Screenshots and
  recordings now go into your pictures and videos folders, as named by
  `xdg-user-dir` (localised or moved ones included). An existing
  `autostart.sh` gets the lines to paste from `install-suckless.sh`.
- `NetworkManager-tui` (in `desktop.lst`): the NET block's left-click needs
  its `nmtui`, which plain NetworkManager does not include.

### Changed

- Wallpapers are read from `wallpapers/` in your pictures folder, as
  `xdg-user-dir` names it (else `~/Pictures`), like screenshots and
  recordings. That folder is created on first use with the theme's
  generated wallpaper in it, so `Super` + `w` always has something to offer.
- When an existing `~/.xinitrc` already has the session-end step,
  `install-suckless.sh` now prints only the lines it lacks instead of the
  whole block.
- `dots doctor` names the one reason a daemon is not needed here (not a VM,
  no bluetooth adapter, NetworkManager not running) instead of all three.
- pavucontrol, gpick, File Roller and nm-connection-editor open floating.
  The stock dwm rule that meant to send Firefox to tag 9 is gone; it never
  matched Firefox's real window class.
- `tests/lint.sh` lints every tracked shell script at any depth.
  `scripts/theme/` and `scripts/migrations/` had never been linted.
- `tests/dwm-runtime.sh` was split under the 250-line cap, into
  `tests/lib/`.
- The markdownlint pre-commit hook reads `.markdownlintignore` rather than
  keeping a second copy of the same list.

### Fixed

- A dwm restart (every wallpaper change) reset each tag's layout, master
  size, master count and bar to the defaults, and `Mod` + `Tab` forgot the
  previous tag. All of it now survives.
- The wallpaper keys did nothing visible on a fresh install with no
  wallpaper folder (sxhkd discards error output). Every failure is now a
  notification.
- Every wallpaper change or theme switch restarts dwm, and each restart
  moved every window onto one tag, brought hidden scratchpads back and
  re-tiled floating windows. Tags, the view, scratchpads, floating size and
  focus now survive a restart.
- Logging out from the power menu took 20-25 seconds on an idle desktop,
  and a wallpaper-change restart could lag by several: dwm noticed the
  signal only at its next X event. It now acts at once.
- The screen-lock daemon (`xss-lock`) crashed with a core dump at every
  logout. The session's exit step now stops it while X is still up; an
  existing `~/.xinitrc` gets one line to paste.
- Left-clicking the NET block did nothing on a fresh install, because
  `nmtui` was never installed. It is now, and the click falls back to
  nm-connection-editor, then to a notification, instead of doing nothing.
- The UPD block's update list showed dnf5's `Upgrades` header as if it were
  a package.
- `dots doctor` reported a login-time step missing from `autostart.sh`
  (`autorandr`, `xdg-user-dirs-update`) as "runs once" instead of warning.
- Logging out and quickly back in no longer leaves the bar empty (`dwm-6.8`)
  and night light off. The previous session's `dwmblocks` and night-light
  daemon outlived X for a while, so the new session found them, started
  neither, and they died moments later. The generated `~/.xinitrc` now stops
  both when the session ends; an existing one gets the updated block to paste.
- The mouse cursor no longer changes shape between GTK apps such as Firefox
  and the rest of the desktop. The theme's cursor reached GTK only, so the
  wallpaper, the dwm bar, st and alacritty drew the X default. It is now also
  set as the XDG default cursor theme and as `Xcursor.theme`/`Xcursor.size` X
  resources, and a theme switch updates all of them. An existing `~/.xinitrc`
  gets one paste line for the size; `dots doctor` checks the two agree.
- Logging out no longer floods the login screen with
  `xsel: Can't open display` errors. `clipmenud` outlived X and looped on
  failing clipboard calls. The generated `~/.xinitrc` now stops it when the
  session ends. An existing `~/.xinitrc` is never rewritten: the installer
  prints the block to paste in, and `docs/THEMING.md` carries the same block.
- CI's `build-suckless` job had failed on both Fedora images since
  2026-09-08 although every check in `tests/dwm-runtime.sh` passed: its
  cleanup called `pkill`, which the CI container lacks, and that "command not
  found" became the exit status. The job now installs `procps-ng`, and the
  cleanup can no longer change the result. The test's `SIGHUP` reload check
  never passed either, because dwm acts on the signal only at its next X
  event and the test sent none. It now sends one, and the check is a hard
  failure instead of a warning.
- dmenu (`Mod` + `p`) never listed commands from a directory added to `PATH`
  after its cache was built, until something in that directory changed. That
  is how the Flatpak launchers stayed hidden. `dmenu_path` now also rebuilds
  when `PATH` itself changed. It reaches an existing install with the next
  `scripts/install-suckless.sh`; until then, `rm ~/.cache/dmenu_run` has the
  same effect.
- Notifications were drawn on top of the status bar. dunst now places them
  below it (`offset = (12, 36)`). Existing installs pick this up on the next
  wallpaper or theme change.
- No desktop portal worked in a dwm session, so GTK4/libadwaita apps stayed
  light and apps got no portal file chooser. `xdg-desktop-portal` only
  starts once `graphical-session.target` is active, and startx/ly + dwm never
  activated it. `~/.xinitrc` now starts a new `dots-session.target`, which
  does. A `~/.xinitrc` you already had is never edited; the installer and
  `docs/THEMING.md` (Desktop portal) give the lines to add. Log out and back
  in afterwards. `dots doctor` now asks the portal whether it answers, rather
  than trusting the stored dconf preference.
- GTK3 apps (Thunar, and Flatpak GTK3 apps) were light, not dark. Every theme
  names `Adwaita-dark`, which GTK4 has built in but GTK 3.24 does not. On
  Fedora it came from `gnome-themes-extra`, which Fedora 44 retired, so GTK3
  fell back to light Adwaita and ignored the dark preference too. The
  installer now ships that package's one-line `Adwaita-dark` theme for GTK3
  (`~/.local/share/themes/Adwaita-dark`; one you already have is left alone),
  and Flatpak apps get a read-only view of `~/.local/share/themes`. Re-run
  `scripts/install-fedora.sh --only-restore`, then restart GTK3 apps.
  `dots doctor` now warns when the GTK3 theme name resolves to nothing.
- The login shell was recorded as `/usr/sbin/zsh` when the installer ran
  with sbin first on `PATH` (since Fedora 42 sbin is a symlink to bin). A
  later run under a different `PATH` then changed the shell again and
  recorded zsh as the previous one, so `dots uninstall` would have "restored"
  zsh. The path is now resolved first, and an install that already has
  `/usr/sbin/zsh` is corrected on its next services run.
- `dots wallpaper` wrote `~/.fehbg` with bash-only quoting, which a strict
  `/bin/sh` cannot run when the image path contains a tab or other control
  character. It now uses POSIX quoting.
- Uninstall now restores theme configs you had before installing (`dunstrc`,
  `picom.conf`, GTK files). Before, it left the theming engine's version in
  place and your original in `~/.dotfiles-backup/`. Installs made before this
  fix are reported rather than guessed at.
- Uninstall no longer leaves behind a `mimeinfo.cache` the installer created.
- tmux's resurrect directory and the command palette's resurrect entries now
  honour `$XDG_STATE_HOME` / `$XDG_DATA_HOME` instead of hardcoding
  `~/.local`.
- The documentation no longer claims the vendored suckless `.diff` files are
  applied at build time. The sources ship pre-patched; the diffs are a record.
- **Found by the first real install** (Fedora 44 Server VM):
  - The screen no longer freezes after login on a GPU without 3D
    acceleration, which includes most VMs. picom's glx backend stopped
    repainting there. `autostart.sh` now checks the GL renderer with
    `glxinfo` (new package `glx-utils`) and falls back to xrender.
  - A headless install now comes up themed. The installer cannot theme a
    desktop that is not running yet, and nothing used to do it at login;
    `~/.xinitrc` now applies the dark theme on the first login and restores
    it on every later one.
  - The login shell is now actually set to zsh. `chsh` needs your password
    on a terminal and failed silently from the script; the installer and
    uninstaller now use `sudo usermod -s`.
  - An existing `autostart.sh` or `~/.xinitrc` is still never edited. The
    installer prints the lines to add instead.

## [0.1.0] - 2026-09-03

The first version. It was never tagged, and everything up to this point
shipped as 0.1.0.

### Added

- **One Fedora installer**, `scripts/install-fedora.sh`, for a fresh Fedora
  Server or Workstation box. It installs Xorg itself. It runs four idempotent
  stages (pre, packages, restore, services), each runnable on its own, with
  `--dry-run` threaded through all of them.
- **A patched suckless desktop**: dwm (13 patches, including pertag, systray,
  status2d, restartsig, xresources and dynamic scratchpads), st, dmenu (8
  patches), dwmblocks (10 blocks plus the tray) and slock. All are vendored in
  `suckless/`, each with a `PATCHES.md` record. `ly` is the display manager.
- **A wallpaper-driven theming engine**: ImageMagick colour extraction, `.dcol`
  templates, and an ordered live reload of dwm, st, dmenu, slock, dwmblocks,
  dunst, picom, GTK, alacritty, starship, fastfetch and vim. There are four
  static themes (dark, gruvbox, nord, tokyo-night), and a theme switch also
  applies its GTK, icon, cursor and font identity.
- **The desktop roster**: alacritty (st as the no-GPU fallback), sxhkd for
  media, brightness, screenshot, lock and theme keys, maim+slop screenshots,
  xss-lock+slock, Thunar with archive and thumbnail support, picom, dunst,
  starship, fastfetch, xsettingsd, udiskie, autorandr, lxpolkit, a dmenu
  colour picker and a display menu, and a vendored Bibata cursor theme.
- **`dots`**, one command on `$PATH`: `dots theme`, `dots wallpaper`,
  `dots version` and `dots uninstall`, with zsh completion.
- **A four-tier package model** in `packages/*.lst` (core, build, desktop,
  extra). A failed desktop package is repeated in a red closing summary that
  says what it costs.
- **Manifest-driven uninstall and versioning**: `scripts/uninstall.sh`
  reverses what the installer recorded, restoring backups. `VERSION`,
  `scripts/version.sh` and the `scripts/migrations/` framework track installs.
- **zsh and tmux configuration** (zinit, TPM, resurrect/continuum, a command
  palette), all following XDG.
- **CI**: shellcheck, shfmt and markdownlint (all version-pinned), the test
  suite, the suckless build with dwm run under Xvfb, an installer dry run,
  and a full installer run in Fedora containers (latest plus oldest
  supported).

### Fixed

These were caught before 0.1.0 was ever tagged. They are listed because each
one affected real installs up to that point:

- No display manager was ever enabled: Fedora ships a templated
  `ly@.service`, so the installer now enables `ly@tty2.service`.
- The installer aborted under `set -u` when `$USER` was unset.
- `polkit-gnome` was retired from Fedora, which left a fresh install with no
  PolicyKit agent. It was replaced by `lxpolkit`.
- The CI matrix was pinned to an end-of-life Fedora release.
