#!/usr/bin/env bash
# Void's multilib repository and the 32-bit graphics stack Wine and Lutris
# games need (user decision 2026-11-20, CLAUDE.md rule 4).
#
# Sourced by install-pkg-repos.sh, never standalone: it assumes what that file
# assumes (DRY_RUN, PACKAGES_DIR, the colour helpers, install-pkg-tiers.sh)
# plus its repos_enable, and drivers-lib.sh's drivers_gpus and
# drivers_intel_legacy.
#
# usage: repos_add_multilib
#
# The names are packages/multilib/gaming.lst, installed with the extra
# tier's install_tier (one transaction, best-effort). Only the GPU's own
# 32-bit Vulkan driver is chosen here, per GPU, the way drivers-gpu.sh
# chooses the 64-bit one. NVIDIA gets nothing: its drivers are report-only
# (user decision 2026-10-13), and its 32-bit libraries come with them.
#
# Revert: the REPO row repos_enable writes (`REPO package multilib
# void-repo-multilib`), removed by uninstall-repos.sh only while nothing
# installed comes from multilib; the packages are PACKAGE rows like any other.

repos_add_multilib() {
    local list="$PACKAGES_DIR/multilib/gaming.lst" pkg
    blue "==> 32-bit graphics for Wine and Lutris games (Void's multilib repository)"
    # multilib is a glibc x86_64 repository only.
    if [[ "$(xbps-uhelper arch 2>/dev/null || true)" != x86_64 ]]; then
        yellow "  skipped — multilib exists only for glibc x86_64, not $(xbps-uhelper arch 2>/dev/null || uname -m)"
        return 0
    fi
    # A dry run cannot enable it, so its names would read as unknown: list them.
    if [[ $DRY_RUN -eq 1 ]] && ! pkg_installed void-repo-multilib; then
        repos_enable multilib
        while IFS= read -r pkg; do blue "  (dry-run) would install: $pkg"; done < <(read_pkg_list "$list")
        while IFS= read -r pkg; do blue "  (dry-run) would install: $pkg"; done < <(multilib_vulkan)
        return 0
    fi
    if ! repos_enable multilib; then
        yellow "  32-bit games will not start: Wine and Lutris need the 32-bit GL and Vulkan stack"
        return 0
    fi
    install_tier "installing 32-bit game libraries (best-effort)" "$list" extra
    while IFS= read -r pkg; do
        pkg_ensure "$pkg" "no 32-bit Vulkan: DXVK games fall back to OpenGL or do not start" || true
    done < <(multilib_vulkan)
}

# multilib_vulkan — the 32-bit Vulkan ICD for each GPU, one name per line
# (none for NVIDIA, a virtual GPU or pre-Broadwell Intel, as in drivers-gpu.sh).
multilib_vulkan() {
    local vendor device
    while IFS=$'\t' read -r _ vendor device _; do
        case "$vendor" in
            1002) echo mesa-vulkan-radeon-32bit ;;
            8086) drivers_intel_legacy "$device" || echo mesa-vulkan-intel-32bit ;;
        esac
    done < <(drivers_gpus) | sort -u
}
