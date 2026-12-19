#!/usr/bin/env bash
# ==============================================================================
# 00-detect-os.sh - Environment & Distribution Detection
# ==============================================================================

set -e

# Detect Architecture
ARCH="$(uname -m)"
case "$ARCH" in
    x86_64|amd64) ARCH="x86_64" ;;
    aarch64|arm64) ARCH="aarch64" ;;
    *) echo "[-] Warning: Unusual architecture: $ARCH" ;;
esac

# Detect Privilege Escalation Tool
if [ "$(id -u)" -eq 0 ]; then
    SUDO=""
elif command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
else
    echo "[-] Warning: Neither running as root nor sudo available."
    SUDO=""
fi

# Detect OS & Distribution Family
DISTRO="unknown"
DISTRO_FAMILY="unknown"
PKG_MANAGER="unknown"

if [ -f /etc/os-release ]; then
    . /etc/os-release
    DISTRO="$ID"
    
    # Check ID_LIKE and ID
    if [[ "$ID" =~ (debian|ubuntu|linuxmint|pop) ]] || [[ "${ID_LIKE:-}" =~ (debian|ubuntu) ]]; then
        DISTRO_FAMILY="debian"
        PKG_MANAGER="apt-get"
    elif [[ "$ID" =~ (fedora|rhel|centos|almalinux|rocky) ]] || [[ "${ID_LIKE:-}" =~ (rhel|fedora|centos) ]]; then
        DISTRO_FAMILY="redhat"
        if command -v dnf >/dev/null 2>&1; then
            PKG_MANAGER="dnf"
        else
            PKG_MANAGER="yum"
        fi
    elif [[ "$ID" =~ (arch|manjaro|endeavouros) ]] || [[ "${ID_LIKE:-}" =~ arch ]]; then
        DISTRO_FAMILY="arch"
        PKG_MANAGER="pacman"
    fi
elif [ "$(uname -s)" = "Darwin" ]; then
    DISTRO="macos"
    DISTRO_FAMILY="macos"
    PKG_MANAGER="brew"
fi

export ARCH
export SUDO
export DISTRO
export DISTRO_FAMILY
export PKG_MANAGER

echo "[+] Detected OS: $DISTRO ($DISTRO_FAMILY family, arch: $ARCH, manager: $PKG_MANAGER)"
