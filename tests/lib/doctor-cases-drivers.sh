#!/usr/bin/env bash
# The drivers cases of tests/doctor.sh (chassis, laptop.lst, touchpad snippet,
# power profiles) — SOURCED by it, never run alone (tests/lib/ is outside
# run-tests.sh's depth-1 glob). Uses that file's tsv/row/check helpers and the
# sandbox from doctor-sandbox.sh; split off at the 250-line cap
# (tests/size-caps.sh). Leaves the sandbox as it found it: a KVM guest.

blue "==> drivers"
tsv
check "sandbox is a VM: host-firmware skip" row skip drivers firmware-host
check "and no GPU row — the host's real /sys is not read" none_of 'ok	drivers	video|warn	drivers'
check "chassis reported (the sandbox is a KVM guest: vm)" grep -qE $'^ok\tdrivers\tchassis\tvm \(kvm' "$SB/out.tsv"
check "laptop.lst is skipped on a non-laptop" row skip packages tier-laptop
mkdir -p "$SB/sys/class/dmi/id"
echo 9 >"$SB/sys/class/dmi/id/chassis_type"
# Bare metal from here: in a VM the same chassis type would read as vm.
export FAKE_VIRT=none
FAKE_MISSING=brightnessctl tsv
check "on a laptop: laptop.lst is checked, and a missing package warns" row warn packages tier-laptop
check "...only warns: exit 0" rc_is 0
check "chassis says laptop" grep -qE $'^ok\tdrivers\tchassis\tlaptop ' "$SB/out.tsv"
check "laptop without the touchpad snippet warns" row warn drivers touchpad
check "laptop with power-profiles-daemon enabled: power ok" row ok drivers power
FAKE_SERVICE=disabled tsv
check "power-profiles-daemon not enabled: power warns" row warn drivers power
tsv
mkdir -p "$SB/xorg.conf.d"
cp "$DOTS_DIR/config/xorg/40-dots-touchpad.conf" "$SB/xorg.conf.d/"
tsv
check "...and is ok once installed" row ok drivers touchpad
check "...as dots' own copy, not as an edited one" \
    test "$(detail touchpad)" = "touchpad settings installed ($SB/xorg.conf.d/40-dots-touchpad.conf)"
echo '# edited' >>"$SB/xorg.conf.d/40-dots-touchpad.conf"
tsv
check "an edited snippet is the user's: still ok" row ok drivers touchpad
check "...and says it is edited" grep -q "edited by you" <<<"$(detail touchpad)"
rm -r "$SB/xorg.conf.d"
rm -r "$SB/sys/class/dmi"
unset FAKE_VIRT
