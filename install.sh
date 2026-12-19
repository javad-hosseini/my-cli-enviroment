#!/usr/bin/env bash
# ==============================================================================
# install.sh - Universal Reusable CLI Environment Installer
# Supports Debian/Ubuntu (.deb / apt) & Red Hat/Fedora/CentOS/Alma (.rpm / dnf)
# ==============================================================================

set -e

CLI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$CLI_DIR/scripts"

echo "=========================================================="
echo " 🚀 Starting Universal Standalone CLI Setup"
echo "=========================================================="

# 1. Detect Operating System
source "$SCRIPTS_DIR/00-detect-os.sh"

# 2. Install Distro Packages
case "$DISTRO_FAMILY" in
    debian)
        echo "[+] Running Debian/Ubuntu package installation..."
        bash "$SCRIPTS_DIR/01-packages-debian.sh"
        ;;
    redhat)
        echo "[+] Running Red Hat/Fedora package installation..."
        bash "$SCRIPTS_DIR/01-packages-redhat.sh"
        ;;
    *)
        echo "[-] Unknown or unsupported distro family ($DISTRO_FAMILY); attempting fallback binary installation..."
        ;;
esac

# 3. Setup Oh My Zsh, Powerlevel10k & Custom Plugins
bash "$SCRIPTS_DIR/02-omz-plugins.sh"

# 4. Standalone Tool Fallbacks (ensures lazygit, eza, tldr, cliamp, etc.)
bash "$SCRIPTS_DIR/03-tools-fallback.sh"

# 5. Download & Install Nerd Fonts
bash "$SCRIPTS_DIR/04-fonts.sh"

# 6. Deploy Standalone Dotfiles (.zshrc, .p10k.zsh, .tmux.conf)
bash "$SCRIPTS_DIR/05-deploy-dotfiles.sh"

# 7. Setup & Configure Tmux, TPM & tmux-powerline
bash "$SCRIPTS_DIR/06-tmux-powerline.sh"

# 8. Run Health & Verification Checks
echo ""
bash "$CLI_DIR/tests/verify.sh"

echo ""
echo "=========================================================="
echo " ✨ CLI Setup Complete!"
echo " Restart your terminal or type 'zsh' to enter your new shell."
echo "=========================================================="
