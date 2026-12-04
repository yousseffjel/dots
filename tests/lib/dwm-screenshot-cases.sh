#!/usr/bin/env bash
# The region, --delay and dmenu-prompt cases of tests/dwm-screenshot.sh —
# SOURCED by it, never run alone (tests/lib/ is outside run-tests.sh's depth-1
# glob). Uses that file's run/has/shots/pass/fail helpers and its sandbox;
# split off at the 250-line cap (tests/size-caps.sh).

blue "==> region: dwm-shotselect first, maim + slop only as its fallback"
run all FAKE_SELECT_RC=0 FAKE_SEL='#ff8000' -- --region --clipboard
if [[ $RC -eq 0 ]] && has "shotselect " && has "1.000,0.502,0.000,1" && ! has maim && ! has slop && has "xclip"; then
    pass "shotselect froze and selected: themed, no maim, no slop, to the clipboard"
else
    fail "shotselect: rc=$RC $(cat "$LOG")"
fi
run all FAKE_SELECT_RC=2 -- --region --file
if [[ $RC -eq 0 ]] && ! has maim && ! has slop && [[ "$(shots)" -eq 0 ]]; then
    pass "Escape in shotselect: exit 0, no fallback, nothing saved"
else
    fail "shotselect cancel: rc=$RC shots=$(shots) $(cat "$LOG")"
fi
run all FAKE_SELECT_RC=1 -- --region --clipboard
if [[ $RC -ne 0 ]] && ! has slop && has "could not start"; then
    pass "shotselect failing (a grab it never got) is an error, not a slop retry"
else
    fail "shotselect failure: rc=$RC $(cat "$LOG")"
fi
run all FAKE_SELECT_RC=127 FAKE_GEOM=800x600+10+20 -- --region --clipboard
if [[ $RC -eq 0 ]] && has "slop --bordersize 2"; then
    pass "no python3 (127): falls back to maim + slop"
else
    fail "127 fallback: rc=$RC $(cat "$LOG")"
fi

blue "==> region: slop theming and cancel"
run all FAKE_GEOM=800x600+10+20 FAKE_SEL='#ff8000' -- --region --clipboard
if has "slop --bordersize 2 --color 1.000,0.502,0.000,1" && has "-crop 800x600+10+20 +repage"; then
    pass "#ff8000 -> --color 1.000,0.502,0.000,1, and slop's geometry is the crop"
else
    fail "region themed: $(cat "$LOG")"
fi
run all FAKE_GEOM=800x600+10+20 -- --no-grab --region --clipboard
if has "--nokeyboard"; then pass "--no-grab: slop without its keyboard grab"; else fail "no-grab: $(cat "$LOG")"; fi
run all FAKE_GEOM=800x600+10+20 -- --region --clipboard
if ! has "--nokeyboard" && has "slop --bordersize 2" && ! grep -q -- '--color' "$LOG"; then pass "unthemed: no --color, slop's default"; else fail "unthemed: $(cat "$LOG")"; fi
run all FAKE_GEOM= -- --region --file
if [[ $RC -eq 0 ]] && ! has magick && [[ "$(shots)" -eq 0 ]]; then
    pass "Escape in slop: exit 0, nothing captured or saved"
else
    fail "slop cancel: rc=$RC shots=$(shots)"
fi

# The frame is taken before slop runs: slop's keyboard grab closes open
# menus, so a capture after the drag would miss them.
run all FAKE_GEOM=800x600+10+20 -- --region --clipboard
order="$(grep -o '^maim\|^slop\|^magick' "$LOG" | tr '\n' ' ')"
if [[ "$order" == "maim slop magick " ]] && ! has "--geometry"; then
    pass "region: whole screen frozen first, then slop, then the crop"
else
    fail "region order: $order"
fi
run no-magick FAKE_GEOM=800x600+10+20 -- --region --clipboard
if [[ $RC -ne 0 && "$ERR" == *ImageMagick* ]] && ! has slop; then
    pass "no ImageMagick: --region fails before the drag"
else
    fail "no magick: rc=$RC err=$ERR"
fi

run all FAKE_GEOM=800x600+10+20 -- --delay 3 --region --clipboard
order="$(grep -o '^sleep 3\|^maim\|^slop' "$LOG" | tr '\n' ' ')"
if [[ $RC -eq 0 && "$order" == "sleep 3 maim slop " ]] && has "-u low -t 3000 Screenshot in 3s"; then
    pass "--delay 3: notified (low, so silent), slept, THEN froze the frame and ran slop"
else
    fail "delay order: rc=$RC $order"
fi
run all -- --delay x --full --file
if [[ $RC -ne 0 && "$ERR" == *"whole number"* ]] && ! has maim; then pass "--delay x rejected before capturing"; else fail "bad delay: rc=$RC"; fi
run all -- --full --file
if ! has sleep; then pass "no --delay: no sleep"; else fail "slept without --delay"; fi

blue "==> dmenu prompts"
run all 'FAKE_MENU=full|both' --
if [[ $RC -eq 0 && "$(shots)" -eq 1 ]] && has "xclip"; then pass "both prompts answered: saved and copied"; else fail "prompts: rc=$RC shots=$(shots)"; fi
run all 'FAKE_MENU=ESC' --
if [[ $RC -eq 0 ]] && ! has maim; then pass "Escape at the first prompt: exit 0, no capture"; else fail "esc 1: rc=$RC"; fi
run all 'FAKE_MENU=full|ESC' --
if [[ $RC -eq 0 ]] && ! has maim; then pass "Escape at the second prompt: exit 0, no capture"; else fail "esc 2: rc=$RC"; fi
run all 'FAKE_MENU=fulll|file' --
# "Stopped at validation" is asserted through the ABSENCE of the next stage's
# error: with the validation's exit removed, a bogus mode falls through to an
# empty capture and dies on "empty file" instead. "maim was not called" alone
# passed that mutant, since a bogus mode never reaches maim anyway. (A check
# for a leftover temp file would prove nothing: the script's EXIT trap deletes
# it on every path.)
if [[ $RC -ne 0 && "$ERR" == *"unknown mode"* && "$ERR" != *"empty file"* ]] && ! has maim; then
    pass "a mistyped mode is rejected BEFORE anything is captured"
else
    fail "typo mode: rc=$RC err=$ERR log=$(cat "$LOG")"
fi
run all FAKE_GEOM=800x600+10+20 'FAKE_MENU=region|fille' --
if [[ $RC -ne 0 && "$ERR" == *"unknown destination"* ]] && ! has slop && ! has maim; then
    pass "a mistyped destination is rejected BEFORE the region drag (no wasted selection)"
else
    fail "typo destination: rc=$RC log=$(cat "$LOG")"
fi
