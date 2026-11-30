# shellcheck shell=bash
# shellcheck disable=SC2034  # MOD_* metadata is read by lib/modules.sh
# NVIDIA driver from the Ubuntu archive. A fresh install only gets it when
# "third-party drivers" was ticked in the installer; otherwise the machine
# comes up on nouveau. On machines without an NVIDIA GPU this module reads as
# installed and does nothing.
#
# By default `ubuntu-drivers` picks the recommended driver. Pin a branch with
#   sudo AUTOLINUX_NVIDIA_DRIVER=nvidia-driver-595-open ./install.sh --only nvidia
MOD_DESC="NVIDIA driver via ubuntu-drivers (skipped without an NVIDIA GPU)"
MOD_GROUP="hardware"
MOD_PROFILES="full"

# True when a PCI display device (class 0x03xxxx) has NVIDIA's vendor id.
_has_nvidia_gpu() {
    local dev
    for dev in "${AUTOLINUX_SYS_PCI:-/sys/bus/pci/devices}"/*; do
        [ "$(cat "$dev/vendor" 2>/dev/null)" = "0x10de" ] || continue
        case "$(cat "$dev/class" 2>/dev/null)" in 0x03*) return 0 ;; esac
    done
    return 1
}

_nvidia_driver_installed() {
    dpkg-query -W -f='${Package} ${Status}\n' 'nvidia-driver-*' 2>/dev/null \
        | grep -q ' install ok installed$'
}

mod_detect() {
    _has_nvidia_gpu || return 0
    if [ -n "${AUTOLINUX_NVIDIA_DRIVER:-}" ]; then
        is_package_installed "$AUTOLINUX_NVIDIA_DRIVER"
    else
        _nvidia_driver_installed
    fi
}

mod_install() {
    _has_nvidia_gpu || { log_skip "no NVIDIA GPU"; return 0; }
    require_ubuntu || { log_error "nvidia: ubuntu-drivers is Ubuntu-only; install the driver manually on this distro"; return 1; }
    if [ -n "${AUTOLINUX_NVIDIA_DRIVER:-}" ]; then
        apt_install "$AUTOLINUX_NVIDIA_DRIVER" || return 1
    else
        apt_install ubuntu-drivers-common || return 1
        run_or_dry ubuntu-drivers install || return 1
    fi
    log_info "reboot to load the NVIDIA driver"
}
