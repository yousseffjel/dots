# Desktop integration

The pieces a full desktop environment provides without being asked for, and
how a dwm session gets each one. Theming has its own document
([THEMING.md](THEMING.md)); this one covers everything else that has to
happen behind the scenes.

## Keyring

Browsers, VS Code, Element, git credential helpers and NetworkManager's
applet keep passwords and tokens in the **Secret Service**, a D-Bus API. With
no Secret Service running, each app either writes them to disk in plain text
or asks for a keyring that never appears. dots ships **gnome-keyring**
(`packages/desktop.lst`) to provide it, and nothing in the session has to
start it:

1. **ly's login unlocks it.** ly's stock PAM file, which the services stage
   installs as `/etc/pam.d/ly` with the ly build, already contains
   `-auth optional pam_gnome_keyring.so` and
   `-session optional pam_gnome_keyring.so auto_start`. The `-` prefix tells
   PAM to skip a module that is not installed, so these lines did nothing
   until gnome-keyring was installed. Now ly passes your login password to
   the keyring, which unlocks the `login` keyring (creating it on your first
   login after the install).
2. **The session bus starts the secrets part on demand.** gnome-keyring ships
   `org.freedesktop.secrets.service`, so the first app that asks for a secret
   makes the bus run `gnome-keyring-daemon --start --components=secrets`.
   That daemon finds the one PAM unlocked and hands the request to it. This
   is why `autostart.sh` and `~/.xinitrc` need no new line, and why an
   existing install gets the keyring with nothing to paste.
3. **Flatpak apps** reach it through the Secret portal.
   `config/xdg-desktop-portal/portals.conf` routes that one interface to
   gnome-keyring. The gtk backend serves every other interface but has no
   Secret portal of its own.

Only the `secrets` component runs. gnome-keyring's SSH and PKCS#11
components are not started. gnome-keyring's own `/etc/xdg/autostart` entries
are `OnlyShowIn=GNOME;Unity;MATE;`, and a dwm session does not read that
directory anyway.

**Check it:** `dots doctor` reads the default collection's `Locked` property
from the Secret Service. **ok** means apps can store secrets without a prompt.
To try it by hand (`secret-tool` is in Void's `libsecret` package):

```sh
printf 'hello' | secret-tool store --label probe dots probe
secret-tool lookup dots probe     # prints hello, and nothing asked for a password
secret-tool clear dots probe
```

**When the doctor says it is locked**, the keyring's password is no longer
your login password. That happens after a password change made with
`passwd` rather than through the login screen, or with a keyring created
before gnome-keyring could see the password. Open the keyring once when
asked, then change its password to your login password in **Seahorse**
(`sudo xbps-install seahorse`, then "Passwords and Keys"). Or delete
`~/.local/share/keyrings/login.keyring` and log in again through ly to start
a fresh one; any secrets stored in it are lost.

**Not covered:** logging in on a text console and running `startx`. That
login goes through Void's `/etc/pam.d/login`, which dots does not edit, so
the first app that needs a secret asks for the keyring's password once per
session. ly's autologin (`ly-autologin`) has no password to hand over at
all, so it behaves the same way.

## Qt apps

Qt apps (VLC, qBittorrent, KeePassXC, OBS, anything KDE) do not read GTK's
theme. Without help they open in Qt's own light Fusion palette next to dark
GTK apps. dots themes them through **qt5ct** and **qt6ct**
(`packages/desktop.lst`), from the same wallpaper palette as everything
else:

| Piece | Where | Written |
| --- | --- | --- |
| `QT_QPA_PLATFORMTHEME=qt5ct` | `config/zsh/.zshenv` | every session; a value already set (another desktop's) is kept |
| the colours | `~/.cache/dots/theme/qt-colors.conf` | by `always/qt.dcol`, on every wallpaper change |
| `qt5ct.conf`, `qt6ct.conf` | `~/.config/qt5ct/`, `~/.config/qt6ct/` | by the installer, and again by a theme switch: the colour file's path, the theme's icons and font, the Fusion style |

One value covers both Qt versions: each plugin answers to `qt5ct` and to
`qt6ct`. Fixed-width text is not set. It follows fontconfig's `monospace`,
which `config/fontconfig` already points at Cascadia Code NF.

**Open apps re-theme on their own**, within a couple of seconds of a
wallpaper change. qt5ct and qt6ct watch their config directory, so the
template's post-command re-places each conf with an identical copy, and the
directory watcher sees that. Editing the colour file in place would go
unseen.

**Your own settings are kept.** A `qt5ct.conf` or `qt6ct.conf` that existed
before the install is never written to and never removed. Changing a setting
in the qt5ct/qt6ct GUI also works, but the next `dots theme` switch rewrites a
conf dots wrote. To keep your own for good, remove its `THEME` row from
`~/.local/state/dots/manifest`: dots then treats the file as yours, and never
writes or removes it again. Pointing `color_scheme_path` at a scheme of your
own also works, though only until the next switch.

**Check it:** `dots doctor` reads `QT_QPA_PLATFORMTHEME` from the running dwm
session's environment rather than the terminal's, then checks that both confs
name a colour file that exists. A new install needs one log out and back in
for the variable to reach the session.

**Not covered:** Kvantum (an SVG theme engine with a richer look, but fixed
colours) is not installed. Qt's own file dialogs are used, not the portal's
GTK one (`standard_dialogs=default`).

## Autostart apps

An app's own "start at login" switch (Syncthing, Discord, Nextcloud,
KeePassXC, a Flatpak through the Background portal) writes a `.desktop` entry
to `~/.config/autostart`. A desktop environment reads that directory at
login. dwm does not, so `autostart.sh` runs **`dwm-xdg-autostart`**, which
hands each entry to **dex** (`packages/desktop.lst`). dex handles `Exec`,
`TryExec`, `Hidden` and `OnlyShowIn`/`NotShowIn`. A dwm session sets no
`XDG_CURRENT_DESKTOP`, so an entry marked for one desktop only (GNOME, KDE)
is skipped.

```sh
dwm-xdg-autostart --list     # what would start, starting nothing
dwm-xdg-autostart --force    # start them again in this session
```

Three things it adds on top of dex:

- **Once per login.** dwm runs `autostart.sh` again after every restart, and
  every wallpaper change restarts dwm. The script records the session (the
  D-Bus address `~/.xinitrc` starts, or dwm's PID and start time when there
  is no bus) under `$XDG_RUNTIME_DIR/dots/`, and does nothing on a restart.
- **One entry at a time.** dex 0.10.1 stops the whole run at the first entry
  it cannot parse (a `Hidden=maybe`), so each entry gets its own run, and a
  broken one is reported by name while the rest start.
- **`X-GNOME-Autostart-enabled=false` keeps an app off.** GNOME-style apps
  use it to turn their own autostart off, and dex ignores it.

**Only `~/.config/autostart`.** `/etc/xdg/autostart` holds entries for
desktop components that `autostart.sh` either starts itself (the polkit
agent) or deliberately leaves off (nm-applet and blueman's tray applet: the
bar's network and Bluetooth blocks do their job, without the memory),
so reading it would start them twice or bring them back. To stop one
`autostart.sh` starts, edit `autostart.sh`. To stop an app you enabled,
use its own switch, or delete its file from `~/.config/autostart`. An entry
there for something `autostart.sh` already starts (an `lxpolkit.desktop` of
your own, say) starts a second copy. One of yours for nm-applet or
blueman-applet starts it, which is how to have the tray icon back.

## AppImages

An AppImage is one executable file with the app and its libraries inside.
Nothing installs it: it runs from wherever it is. `Super` + `space` lists
`.desktop` entries, so an AppImage shows up there once it has one, and
**`dots appimage`** writes it:

```sh
dots appimage install ~/Downloads/ProtonUp-Qt-2.16.0-x86_64.AppImage
dots appimage list
dots appimage remove protonup-qt
```

`install` **moves** the file to `~/Applications/<name>.AppImage` and makes
it executable. The name is the app's own (`protonup-qt`, `ente-auth`), with
no version in it, so installing a newer file later replaces the old one and
the entry stays; `--name <name>` chooses it. It reads the entry and icon the
AppImage carries (`--appimage-extract`, which needs no FUSE) and writes
`~/.local/share/applications/appimage-<name>.desktop` with `Exec` pointing
at the real file (the bundled one works only inside the image), the icon
under `~/.local/share/icons/hicolor/<size>/apps/`, and the app's categories,
MIME types and link handlers, so Thunar's "Open with" and `enteauth://`
links work as the app intended. dmenu shows no icons; Thunar and the
notification centre do. `remove` deletes those three paths. `--dry-run`
on either says what it would do.

**Updating:** `dots appimage install` the new file. Its name resolves to
the same `<name>`, so it replaces the old one in place.

**Running one needs `libfuse.so.2`** (`fuse` in `packages/extra.lst`,
installed by default). Without it, newer AppImages extract themselves to
`/tmp` on every start and older ones fail; `install` warns when the library
is missing. An AppImage runs unsandboxed with your user's rights, and
`--appimage-extract` runs its runtime, so install only files you would run
anyway.

**Nothing here goes in the install manifest.** These are your apps, and
`dots uninstall` leaves `~/Applications` and the entries alone.

**A black window at first start** is usually the keyring: an app that
stores a login (Ente Auth, say) stops before it draws when
`gnome-keyring` is missing or locked. `dots doctor` has a check for it; see
§ Keyring above.

## Sounds

The desktop makes the sounds a desktop environment makes, from the
freedesktop sound theme (**sound-theme-freedesktop**, `packages/desktop.lst`)
played through PipeWire's **`pw-play`**:

| When | Sound | Played by |
| ---- | ----- | --------- |
| You log in | `service-login` | `autostart.sh` (`dwm-sound --login`) |
| A notification shows | `message-new-instant`; `dialog-warning` when critical | dunst's `[dots_sound]` rule (`dwm-sound-notify`) |
| A volume key raises or lowers (mute makes no tick) | `audio-volume-change` | `config/sxhkd/sxhkdrc` |
| A screenshot is delivered | `screen-capture` | `dwm-screenshot` |

```sh
dwm-sound off       # silence all of them; `dwm-sound on` brings them back
dwm-sound status    # on or off
dwm-sound bell      # play any sound of the theme by name
```

**Focus mode is silent.** dunst runs a rule's script only for a notification
it shows (`always_run_script = false`), and focus mode holds every
notification back, critical ones too. When it ends, the held notifications
show and sound once, not once each (a critical one among them has its own
sound). Each sound plays one at a time: if the same one is still playing, a new request for it is dropped, so a
held volume key or a burst of notifications cannot pile up. Low-urgency
notifications are silent. The volume pop-up and the screenshot confirmation
are both low, because their own sounds already played.

**Once per login.** dwm runs `autostart.sh` again after every restart, so the
login chime remembers the session as `dwm-xdg-autostart` does (above), and
waits up to five seconds for PipeWire, which `~/.xinitrc` starts just before
dwm.

**Your own sounds.** A file of the same name under
`~/.local/share/sounds/freedesktop/stereo/` (`.oga`, `.ogg` or `.wav`) replaces
the stock one.

An existing install gets the notification sound with its next generated
dunstrc (`dots wallpaper --random`, or `dots theme dark`). Until then,
`dots doctor` warns about it. It also checks that `pw-play` and the sound
theme are present. An existing `autostart.sh` gets the `dwm-sound --login`
line to paste on the next installer run.

## Bluetooth audio

Bluetooth headphones and speakers go through **bluez** (the stack, with
its `bluetoothd` runit service), **blueman** (the manager the status bar's
Bluetooth block opens) and **libspa-bluetooth**, PipeWire's bluez5 plugin,
all from `packages/extra.lst`. The plugin is what turns a paired headset
into an audio card: without it the adapter offers no A2DP or Handsfree
profile, a headset pairs, and every connect fails with blueman's
"Connection Failed: Unknown error".

```sh
bluetoothctl scan on            # put the headset in pairing mode first
bluetoothctl pair    <MAC>
bluetoothctl trust   <MAC>      # reconnects by itself when powered on
bluetoothctl connect <MAC>
pactl list cards short          # a bluez_card.<MAC> line once connected
```

**Codec.** WirePlumber's default `bluetooth.profile-preference` is
`quality`, so it picks the best A2DP codec both sides support (AAC, then
SBC-XQ, then SBC; aptX and LDAC are compiled in and used when the headset
has them). `pactl list cards` shows the profiles a headset offers and the
one in use. There is nothing to raise beyond what the headset supports.

**The headset stays in stereo while something records.**
`config/wireplumber/wireplumber.conf.d/50-dots-bluetooth.conf`, linked to
`~/.config/wireplumber` by `symlinks.sh`, turns
`bluetooth.autoswitch-to-headset-profile` off. WirePlumber's default moves
the whole headset to HSP/HFP (mono, 16 kHz) for as long as any app holds a
microphone, so a game with voice chat or a video call drops every sound on
it to phone quality. The price is that the headset's own microphone is not
offered on A2DP: use another microphone, or pick a Headset Head Unit profile
in pavucontrol for the length of a call. A change to the fragment takes
effect at the next login (`~/.xinitrc` starts PipeWire once; Void has no
user service manager to restart it).

**Sounds like a phone call?** The headset is on a Headset Head Unit profile
(`pactl list cards` shows it, with `1ch 16000Hz` on the sink). A PipeWire
restart with the headset connected leaves it there: only the HFP link is
set up again, and the A2DP profiles vanish from the card. Disconnect and
connect the headset (`bluetoothctl disconnect <MAC>`, then `connect`), and
WirePlumber returns to A2DP.

**Equaliser.** `easyeffects` (`extra.lst`) is a per-app effects rack on
PipeWire with a graphic and parametric equaliser, for tuning a headset whose
codec is already the best it offers. Its effects are LV2 plugins it does not
depend on, so `extra.lst` carries them too: `lsp-plugins-lv2` (equaliser,
compressor, limiter) and `calf` (bass enhancer, exciter). An effect that
says "Effect Not Available" is missing its pack. Presets are its own
(`~/.config/easyeffects`), not dots'. They apply only while it runs, so
`autostart.sh` starts it at login in service mode and with its window
hidden (two separate flags in 8.x: service mode alone opens the window at
login); the window is a click on its tray icon away, and closing it leaves
the service running. An existing install is told the line to paste on the
next installer run, as for every other daemon.

**Latency.** A2DP adds roughly 150 to 200 ms. mpv reads the sink's reported
latency and delays the video to match, so films stay in sync; games cannot,
and fast ones feel it.

## Calendar

A left-click on the clock opens this month's calendar under it; a second
click, Escape, or focusing another window closes it. It is
`config/dwm/bin/dwm-calendar`, a GtkCalendar in a small window, so it takes
the wallpaper's colours from `gtk.css` like every other GTK app.

It needs **python3-gobject** (`packages/extra.lst`). Without it the click
shows the month as a notification, as it did before. The window's class is
`dots-float-calendar`, which the `dots-float-` rule in dwm's `rules[]` already
floats, so no dwm rebuild is needed.

Not yad, which scope K first chose: on Void yad depends on `libwebkit2gtk41`
(122 MB) for its HTML dialog, and zenity on webkitgtk 6.0. The script needs
nothing the desktop does not already have but python3-gobject (671 KB).

## Game mode

`Super` + `Shift` + `p` ends with **game mode: off** (or **on**), and
`Super` + `Shift` + `g` flips it without the menu. Either one switches the
power profile to performance where there is one, stops picom, turns the idle
lock and DPMS off, pauses notifications (the bell shows a controller and
`GAME`) and turns the night light off. Picking it again puts
each of those back exactly as it was: the profile you had, picom only if it
was running, the night light only if it was on. From a terminal,
`dwm-power game on|off|toggle|status` is the same. `dots doctor` warns while it is on.

Why these. A fullscreen window is still composited here (`unredir-if-possible`
is off since the slock white-screen bug), so stopping picom is the one real
frame-time win on this desktop. A controller gives X no input, so without
the timers off slock would take the game over after ten minutes.

**GameMode** (`gamemode`, `packages/extra.lst`) does the rest for the game
itself: it is reniced and given I/O priority. Its config, deployed as a copy
to `~/.config/gamemode.ini`, hooks it to this mode: a game started with
GameMode enters game mode on launch and leaves it on exit. In Lutris, turn on
**Feral GameMode** in a game's System options or the global preferences; in
Steam, `gamemoderun %command%` as the launch option. A mode you entered by
hand before the game stays on when the game exits; only the hooks' own
entry is undone. The services stage adds you to the `gamemode` group (its
polkit rule and the renice limit; log out and back in once). GameMode's own
screensaver inhibit talks to a D-Bus service nothing in this session
answers, so it is off in the shipped config and `dwm-lock inhibit` does that
job. 32-bit Wine games also load `libgamemode-32bit`, from Void's multilib
repository, which the installer enables (below).

### Games: Lutris, Wine and multilib

The installer puts in Lutris, Wine (with its Mono and Gecko runtimes),
winetricks and gamescope from Void's main repository (`packages/extra.lst`).
32-bit games also need a 32-bit graphics stack, which Void keeps in its
**multilib** repository, so the repos step enables it (`void-repo-multilib`,
an official Void repo like nonfree) and installs `packages/multilib/gaming.lst`
plus your GPU's 32-bit Vulkan driver (`mesa-vulkan-radeon-32bit` or
`mesa-vulkan-intel-32bit`; nothing on NVIDIA, whose drivers stay
report-only). Void's wine is a WoW64 build, so there is no `wine-32bit`.
`dots uninstall` disables multilib again only while nothing installed comes
from it. Multilib's own nonfree half (`void-repo-multilib-nonfree`) is not
enabled: nothing here needs it.

On an APU the CPU and GPU share one power budget, so a forced performance
profile can cost frames rather than add them. If a game runs worse in game
mode, leave the profile on balanced: everything else in the mode is
independent of it.

## Hidden pointer

The mouse pointer hides after 5 seconds without moving, so it never sits over
the text you are reading or typing; the next move brings it back.
`autostart.sh` starts **unclutter-xfixes** (`packages/extra.lst`, binary
`unclutter`) with `--timeout 5`. Change the number in your `autostart.sh`, or
delete the line to keep the pointer always visible. An existing
`autostart.sh` gets the line to paste on the next installer run.
