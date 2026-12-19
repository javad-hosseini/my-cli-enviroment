#!/usr/bin/env bash
# ==============================================================================
# 01-packages-redhat.sh - Package Installation for Red Hat / Fedora / Alma / Rocky
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/00-detect-os.sh"

# Preserve proxy env vars (including NO_PROXY) across sudo when configured
PROXY_URL="${HTTPS_PROXY:-${https_proxy:-${HTTP_PROXY:-${http_proxy:-}}}}"
SUDO_CMD="${SUDO:-}"
if [ -n "$PROXY_URL" ]; then
    export HTTP_PROXY="${HTTP_PROXY:-$PROXY_URL}"
    export HTTPS_PROXY="${HTTPS_PROXY:-$PROXY_URL}"
    export http_proxy="${http_proxy:-$PROXY_URL}"
    export https_proxy="${https_proxy:-$PROXY_URL}"
    NO_PROXY_VAL="${NO_PROXY:-${no_proxy:-}}"
    if [ -n "$NO_PROXY_VAL" ]; then
        export NO_PROXY="$NO_PROXY_VAL"
        export no_proxy="$NO_PROXY_VAL"
    fi
    if [ -n "$SUDO_CMD" ]; then
        SUDO_CMD="sudo --preserve-env=HTTP_PROXY,HTTPS_PROXY,http_proxy,https_proxy,NO_PROXY,no_proxy"
    fi
    echo "[+] Using proxy for $PKG_MANAGER: $PROXY_URL"
fi

echo "[+] Detecting Red Hat / Fedora variant..."

# If Enterprise Linux (RHEL, Alma, Rocky, CentOS), ensure EPEL is enabled
if [[ "$DISTRO" =~ (rhel|centos|almalinux|rocky) ]]; then
    echo "[+] Enabling EPEL repository for Enterprise Linux..."
    ${SUDO_CMD:+$SUDO_CMD }"$PKG_MANAGER" install -y epel-release 2>/dev/null || true
    ${SUDO_CMD:+$SUDO_CMD }"$PKG_MANAGER" config-manager --set-enabled crb 2>/dev/null || true
    ${SUDO_CMD:+$SUDO_CMD }"$PKG_MANAGER" config-manager --set-enabled powertools 2>/dev/null || true
fi

# Enable lazygit Copr repository if on Fedora / RHEL
if command -v dnf >/dev/null 2>&1; then
    echo "[+] Enabling lazygit copr repository..."
    ${SUDO_CMD:+$SUDO_CMD }dnf install -y dnf-plugins-core 2>/dev/null || true
    ${SUDO_CMD:+$SUDO_CMD }dnf copr enable -y atim/lazygit 2>/dev/null || true
fi

PACKAGES=(
    zsh
    tmux
    bc
    htop
    psmisc
    glow
    git
    curl
    wget
    fzf
    fd-find
    bat
    eza
    zoxide
    btop
    tealdeer
    fastfetch
    lazygit
    fontconfig
    unzip
    tar
)

echo "[+] Installing packages via $PKG_MANAGER..."
if ! ${SUDO_CMD:+$SUDO_CMD }"$PKG_MANAGER" install -y "${PACKAGES[@]}" 2>/dev/null; then
    echo "[-] Some optional packages were not in default repos; installing available packages individually..."
    for pkg in "${PACKAGES[@]}"; do
        ${SUDO_CMD:+$SUDO_CMD }"$PKG_MANAGER" install -y "$pkg" 2>/dev/null || \
            echo "[-] Package $pkg not available in repos; fallback installer will handle it if supported."
    done
fi

# Harmonize bat and fd symlinks in ~/.local/bin if needed
mkdir -p "$HOME/.local/bin"
if command -v bat >/dev/null 2>&1; then
    ln -sf "$(command -v bat)" "$HOME/.local/bin/bat" 2>/dev/null || true
fi
if command -v fd >/dev/null 2>&1; then
    ln -sf "$(command -v fd)" "$HOME/.local/bin/fd" 2>/dev/null || true
elif command -v fdfind >/dev/null 2>&1; then
    ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd" 2>/dev/null || true
fi

echo "[+] Red Hat / Fedora package installation step complete."
