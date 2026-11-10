# bluetooth-audio
Date: 2026-11-10

## What changed
- `packages/extra.lst`: `libspa-bluetooth` added after `bluez` and
  `blueman`, with a comment saying why. CHANGELOG § Fixed. (commit ec7947a)
- Second commit, same day ("do both, add the wireplumber config to dots"):
  - `config/wireplumber/wireplumber.conf.d/50-dots-bluetooth.conf` (new):
    `bluetooth.autoswitch-to-headset-profile = false`. The only setting;
    codec choice is already `profile-preference = quality` by default, and
    the BoomPop Pro offers only SBC / SBC-XQ / AAC, so AAC (what WirePlumber
    picked) is its ceiling — no bitrate or codec knob would help.
  - `scripts/symlinks.sh`: `config/wireplumber` in LINKS, with the
    "nothing writes here" justification the other entries carry
    (WirePlumber's state is `$XDG_STATE_HOME/wireplumber`).
  - `packages/extra.lst`: `easyeffects` (main repo; per-app equaliser).
  - `tests/wireplumber-config.sh` (new): the LINKS line; each fragment
    parses (`spa-json-dump`, skipped without pipewire); each key under
    `wireplumber.settings` exists in the installed wireplumber.conf's
    `wireplumber.settings.schema` (skipped without wireplumber) — an
    unknown key is silently ignored at runtime, and so is a parse error.
  - Docs: docs/DESKTOP.md § Bluetooth audio, wiki Using-the-Desktop,
    CLAUDE.md map, CHANGELOG § Added.
  - Host: `symlinks.sh` run (link made), PipeWire restarted,
    `wpctl settings bluetooth.autoswitch-to-headset-profile` → false.
    easyeffects left for the user to install (sudo wants a password).

## Why
"check for me the bluetooth are not working good i cant connect my
headphone" (dev host, oraimo BoomPop Pro). bluetoothd ran, the MediaTek
adapter was powered and unblocked, the user was in `bluetooth`, PipeWire
and WirePlumber ran — but `bluetoothctl show` listed no Audio Sink /
Handsfree UUID on the adapter: WirePlumber's bluez monitor had no plugin
to load (`/usr/lib/spa-0.2/bluez5/` absent). The installer declared the
stack (bluez) and the GUI (blueman) but not the piece that turns a paired
headset into an audio card; blueman's "Connection Failed: Unknown error"
is what that looks like.

## How it was verified
- `xbps-query -Rs libspa-bluetooth` → main repo; `tests/void-pkgnames.sh`
  and `tests/pkglist.sh` pass.
- After installing it the profiles still did not appear, because PipeWire
  had been killed and Void has no user manager to restart it (`.xinitrc`
  starts it once). Starting `pipewire` again registered Audio Sink,
  Audio Source, Handsfree and HF Audio Gateway at once; pair + trust +
  connect succeeded; `pactl list cards short` shows
  `bluez_card.24_DF_17_39_07_5C`, active profile `a2dp-sink`.

## Lesson
A PipeWire change is "log out and in" on Void, never `pkill`: nothing
respawns it. The same holds for anything else `.xinitrc` starts once.

And a PipeWire restart with a headset connected leaves it on HFP ("i don't
like the sound of music now"): the new WirePlumber only got the HFP link,
the card listed just headset-head-unit{,-cvsd} (mSBC, 1ch 16 kHz) and
`set-card-profile a2dp-sink` failed with "No such entity". A bluetoothctl
disconnect + connect brought A2DP/AAC back. Documented in DESKTOP.md
§ Bluetooth audio. Not caused by the new setting, which was checked
(`wpctl settings` → false) before and after.

## Follow-up, same day
EasyEffects' Equalizer showed "Effect Not Available: Linux Studio Plugins
is not installed". Void's easyeffects depends only on rnnoise; the effects
are LV2 plugins. `lsp-plugins-lv2` (equaliser, compressor, limiter) and
`calf` (bass enhancer, exciter) added to extra.lst, both main repo.

## Follow-up 2, same day: EasyEffects at login
"add easyeffects to autostart". The three-place change (rule 6):
`easyeffects --service-mode` behind a command -v + pgrep guard in
install-session-template-applets.sh; its session_report_daemon in
install-session-report-applets.sh (report_more is 52 lines); the name in
tests/autostart-daemons.sh DAEMONS (17 now). It is a GTK4 single-instance
app: it dies with the X server (no dots_session_end stop) and its own
"launch at startup" entry under ~/.config/autostart cannot double it.
dots doctor picks it up from the report, as every daemon. The host's
user-owned autostart.sh got the block pasted. ~/Downloads/boompop-eq.txt:
an Equalizer APO GraphicEQ line for "Import APO (GraphicEQ)".

## Follow-up 3: the window opened at login
"when i login the GUI of easy effects appear". easyeffects 8.3.2 (the Qt
rewrite) separates `--service-mode` (survive the window closing) from
`--hide-window`; `--gapplication-service`, which did both in 7.x, is
deprecated. Verified on the host with the live session's bus read from
dwm's /proc environ: `--service-mode --hide-window` → process up, the only
X window the 19×19 tray icon; a second `easyeffects` opens the window;
`xdotool windowclose` on it → process still up. Template, report and docs
now carry both flags; the host's autostart.sh updated by hand.
Aside found on the way: the host has no `dex`, so dwm-xdg-autostart runs
nothing here (desktop.lst has it; the user's install predates it).
