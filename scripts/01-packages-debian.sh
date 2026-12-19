#!/usr/bin/env bash
# ==============================================================================
# 01-packages-debian.sh - Package Installation for Debian / Ubuntu Family
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/00-detect-os.sh"

echo "[+] Updating apt package repositories..."
$SUDO apt-get update -y

echo "[+] Installing core packages via apt..."
$SUDO apt-get install -y \
    zsh \
    tmux \
    bc \
    htop \
    psmisc \
    git \
    curl \
    wget \
    fzf \
    btop \
    fontconfig \
    unzip \
    tar \
    ca-certificates \
    gnupg

# Modern CLI tools in Debian/Ubuntu repos
echo "[+] Installing bat & fd-find..."
$SUDO apt-get install -y bat fd-find 2>/dev/null || true

# Harmonize Debian binary names: batcat -> bat, fdfind -> fd
mkdir -p "$HOME/.local/bin"
if command -v batcat >/dev/null 2>&1; then
    ln -sf "$(which batcat)" "$HOME/.local/bin/bat"
    echo "[+] Linked batcat -> ~/.local/bin/bat"
fi
if command -v fdfind >/dev/null 2>&1; then
    ln -sf "$(which fdfind)" "$HOME/.local/bin/fd"
    echo "[+] Linked fdfind -> ~/.local/bin/fd"
fi

# Install eza via official Gierens repository if not present
if ! command -v eza >/dev/null 2>&1; then
    echo "[+] Configuring official eza repository for Debian/Ubuntu..."
    $SUDO mkdir -p /etc/apt/keyrings
    if wget -qO- https://raw.githubusercontent.com/eza-community/eza/main/deb.asc | $SUDO gpg --dearmor --yes -o /etc/apt/keyrings/gierens.gpg 2>/dev/null; then
        echo "deb [signed-by=/etc/apt/keyrings/gierens.gpg] http://deb.gierens.de stable main" | $SUDO tee /etc/apt/sources.list.d/gierens.list >/dev/null
        $SUDO chmod 644 /etc/apt/keyrings/gierens.gpg /etc/apt/sources.list.d/gierens.list 2>/dev/null || true
        $SUDO apt-get update -y 2>/dev/null || true
        $SUDO apt-get install -y eza 2>/dev/null || echo "[-] Note: eza apt install failed; fallback script will install binary."
    fi
fi

# Install glow via official Charmbracelet repository if not present
if ! command -v glow >/dev/null 2>&1; then
    echo "[+] Configuring official Charmbracelet repository for glow..."
    $SUDO mkdir -p /etc/apt/keyrings
    if curl -fsSL https://repo.charm.sh/apt/gpg.key | $SUDO gpg --dearmor --yes -o /etc/apt/keyrings/charm.gpg 2>/dev/null; then
        echo "deb [signed-by=/etc/apt/keyrings/charm.gpg] https://repo.charm.sh/apt/ * *" | $SUDO tee /etc/apt/sources.list.d/charm.list >/dev/null
        $SUDO chmod 644 /etc/apt/keyrings/charm.gpg /etc/apt/sources.list.d/charm.list 2>/dev/null || true
        $SUDO apt-get update -y 2>/dev/null || true
        $SUDO apt-get install -y glow 2>/dev/null || echo "[-] Note: glow apt install failed; fallback script will install binary."
    fi
fi

# Try installing zoxide, fastfetch, tealdeer, glow via apt if available in this distro release
$SUDO apt-get install -y zoxide fastfetch tealdeer lazygit glow 2>/dev/null || true

echo "[+] Debian package installation step complete."
