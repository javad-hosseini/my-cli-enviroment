#!/usr/bin/env bash
# ==============================================================================
# 02-omz-plugins.sh - Non-interactive Oh My Zsh & Plugin Setup
# ==============================================================================

set -e

ZSH_DIR="${ZSH:-$HOME/.oh-my-zsh}"
CUSTOM_DIR="${ZSH_CUSTOM:-$ZSH_DIR/custom}"

# 1. Install Oh My Zsh non-interactively
if [ ! -d "$ZSH_DIR" ]; then
    echo "[+] Installing Oh My Zsh non-interactively..."
    RUNZSH=no CHSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
else
    echo "[+] Oh My Zsh is already installed at $ZSH_DIR."
fi

# 2. Install Powerlevel10k Theme
P10K_DIR="$CUSTOM_DIR/themes/powerlevel10k"
if [ ! -d "$P10K_DIR" ]; then
    echo "[+] Cloning Powerlevel10k theme..."
    git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$P10K_DIR"
else
    echo "[+] Powerlevel10k is already present at $P10K_DIR."
fi

# 3. Install Custom Plugins
clone_plugin() {
    local name="$1"
    local repo="$2"
    local dest="$CUSTOM_DIR/plugins/$name"
    if [ ! -d "$dest" ]; then
        echo "[+] Cloning plugin: $name..."
        git clone --depth=1 "$repo" "$dest"
    else
        echo "[+] Plugin $name is already present at $dest."
    fi
}

clone_plugin "fzf-tab" "https://github.com/Aloxaf/fzf-tab"
clone_plugin "zsh-autosuggestions" "https://github.com/zsh-users/zsh-autosuggestions"
clone_plugin "zsh-syntax-highlighting" "https://github.com/zsh-users/zsh-syntax-highlighting"

echo "[+] Oh My Zsh and plugins configuration complete."
