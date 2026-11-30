# shellcheck shell=bash
# shellcheck disable=SC2034  # MOD_* metadata is read by lib/modules.sh
# ckb-next is in the Ubuntu archive on 25.10 and 26.04, and the tatokis PPA
# has no suite newer than plucky (25.04), so the archive is tried first. The
# PPA is only a fallback for older releases it still has a suite for.
MOD_DESC="ckb-next (Corsair keyboard/mouse driver)"
MOD_GROUP="hardware"
MOD_PROFILES="full"

CKB_PPA="tatokis/ckb-next"

_ckb_in_archive() { apt-cache show ckb-next >/dev/null 2>&1; }

_ckb_ppa_has_release() {
    local codename
    codename="$(. /etc/os-release 2>/dev/null && echo "${VERSION_CODENAME:-}")"
    [ -n "$codename" ] || return 1
    curl -fsSI --max-time 15 -o /dev/null \
        "https://ppa.launchpadcontent.net/$CKB_PPA/ubuntu/dists/$codename/Release"
}

mod_detect() { is_package_installed ckb-next; }
mod_install() {
    apt_update_once
    if _ckb_in_archive; then
        apt_install ckb-next
        return
    fi
    # Launchpad PPAs (and add-apt-repository) are Ubuntu-only.
    require_ubuntu || { log_error "ckb-next isn't packaged for this distro; install it manually"; return 1; }
    _ckb_ppa_has_release || { log_error "ckb-next: not in the archive and ppa:$CKB_PPA has no build for this release"; return 1; }
    apt_install software-properties-common || return 1
    if ! is_repository_added "$CKB_PPA"; then
        run_or_dry add-apt-repository -y "ppa:$CKB_PPA" || return 1
        rm -f "$(_apt_stamp)"
    fi
    apt_install ckb-next
}
