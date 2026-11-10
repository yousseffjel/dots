# bluetooth-audio
Date: 2026-11-10

## What changed
- `packages/extra.lst`: `libspa-bluetooth` added after `bluez` and
  `blueman`, with a comment saying why. CHANGELOG § Fixed.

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
