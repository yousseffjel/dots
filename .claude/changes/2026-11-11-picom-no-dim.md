# picom-no-dim
Date: 2026-11-11

## What changed
- `config/picom/picom.conf` and `config/theme/templates/always/picom.dcol`
  (lockstep): `inactive-dim = 0.15` removed, and with it
  `use-ewmh-active-win`, `mark-ovredir-focused` and `detect-transient`,
  which existed only to decide what counts as focused for the dim. A
  comment records the reversal in place. picom now draws no per-window
  effect at all, the state the 2026-08-07 performance pass left it in.
- Host: `~/.config/picom/picom.conf` (the generated copy) edited the same
  way; `tests/picom-lockstep.sh` passes; `picom --diagnostics` parses it
  with no warning (v13).
- CHANGELOG: Unreleased › Removed.

## Why
The user connects to a Windows Server 2019 box over RDP and found it laggy
beside a teammate's Windows 11 client. Diagnosis in this session: the
Remmina profile used the legacy RemoteFX codec (colordepth 99); switched to
GFX AVC444 and from Wi-Fi to Ethernet (sub-ms ping, no retransmits, client
CPU idle). Still slow in Remmina; the stock `xfreerdp3` client
(`/gfx:AVC444 /dynamic-resolution`) felt better, so Remmina's GTK drawing
path is part of it. Stopping picom also helped, and the user asked to
"delete the option that blur the windows that unfocuse" — there is no blur;
the 15 % `inactive-dim` is what reads as one. DECISION REVERSAL of
2026-10-05 (visual-defaults), by the user.

## How verified
- `tests/picom-lockstep.sh` ✓; `picom --config ~/.config/picom/picom.conf
  --diagnostics` clean.
- picom was not running when the edit landed (the user had stopped it for
  the A/B test); restarted afterwards through `dwm-picom`.

## Not done
- Remmina itself was not changed beyond the profile (colour depth → GFX
  AVC444; quality left at Poor by the user). `freerdp` (xfreerdp3) was
  installed by the user for the test; it is not in any package list — a
  user's app, like Remmina.
