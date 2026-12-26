#!/usr/bin/env bash
# ==============================================================================
# 00-detect-os.sh - Environment & Distribution Detection
# ==============================================================================

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    set -euo pipefail
fi

_DETECT_OS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
. "$_DETECT_OS_DIR/lib.sh"

# Detect Kernel & Architecture
OS_KERNEL="$(uname -s)"
ARCH="$(uname -m)"
case "$ARCH" in
    x86_64 | amd64)
        ARCH="x86_64"
        ARCH_SUPPORTED="true"
        ;;
    aarch64 | arm64)
        ARCH="aarch64"
        ARCH_SUPPORTED="true"
        ;;
    *)
        ARCH_SUPPORTED="false"
        log_warn "Unsupported or unusual architecture: $ARCH"
        ;;
esac

# Initialize SUDO and SUDO_PRESERVE_ENV
init_sudo

# Detect OS & Distribution Family
DISTRO="unknown"
DISTRO_FAMILY="unknown"
PKG_MANAGER="unknown"

if [ -r /etc/os-release ]; then
    _os_id=""
    _os_id_like=""
    _os_info="$(
        # shellcheck source=/dev/null
        . /etc/os-release
        printf '%s|%s\n' "${ID:-unknown}" "${ID_LIKE:-}"
    )"
    IFS='|' read -r _os_id _os_id_like <<<"$_os_info"
    DISTRO="${_os_id:-unknown}"

    if [[ "$DISTRO" =~ ^(debian|ubuntu|linuxmint|pop|raspbian)$ ]] || [[ "$_os_id_like" =~ (debian|ubuntu) ]]; then
        DISTRO_FAMILY="debian"
        PKG_MANAGER="apt-get"
    elif [[ "$DISTRO" =~ ^(fedora|rhel|centos|almalinux|rocky|ol)$ ]] || [[ "$_os_id_like" =~ (rhel|fedora|centos) ]]; then
        DISTRO_FAMILY="redhat"
        if command -v dnf >/dev/null 2>&1; then
            PKG_MANAGER="dnf"
        else
            PKG_MANAGER="yum"
        fi
    elif [[ "$DISTRO" =~ ^(arch|manjaro|endeavouros)$ ]] || [[ "$_os_id_like" =~ arch ]]; then
        DISTRO_FAMILY="arch"
        PKG_MANAGER="pacman"
    fi
elif [ "$OS_KERNEL" = "Darwin" ]; then
    DISTRO="macos"
    DISTRO_FAMILY="macos"
    PKG_MANAGER="brew"
fi

export OS_KERNEL
export ARCH
export ARCH_SUPPORTED
export DISTRO
export DISTRO_FAMILY
export PKG_MANAGER

log_info "Detected OS: $DISTRO ($DISTRO_FAMILY family, kernel: $OS_KERNEL, arch: $ARCH, supported: $ARCH_SUPPORTED, manager: $PKG_MANAGER)"
