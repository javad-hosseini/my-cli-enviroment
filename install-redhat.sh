#!/usr/bin/env bash
# ==============================================================================
# install-redhat.sh - Dedicated Installer for Red Hat / Fedora / Alma / Rocky (.rpm / dnf)
# ==============================================================================

set -e

CLI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$CLI_DIR/scripts"

echo "=========================================================="
echo " 🚀 Starting Red Hat / Fedora Standalone CLI Setup"
echo "=========================================================="

# 1. Package Installation (Dnf / EPEL / Copr)
bash "$SCRIPTS_DIR/01-packages-redhat.sh"

# 2. Setup Oh My Zsh & Plugins
bash "$SCRIPTS_DIR/02-omz-plugins.sh"

# 3. Standalone Tool Fallbacks
bash "$SCRIPTS_DIR/03-tools-fallback.sh"

# 4. Download & Install Nerd Fonts
bash "$SCRIPTS_DIR/04-fonts.sh"

# 5. Deploy Standalone Dotfiles (.zshrc, .p10k.zsh, .tmux.conf)
bash "$SCRIPTS_DIR/05-deploy-dotfiles.sh"

# 6. Setup & Configure Tmux, TPM & tmux-powerline
bash "$SCRIPTS_DIR/06-tmux-powerline.sh"

# 7. Run Verification
echo ""
bash "$CLI_DIR/tests/verify.sh"

echo ""
echo "=========================================================="
echo " ✨ Red Hat / Fedora CLI Setup Complete!"
echo " Restart your terminal or type 'zsh' to enter your new shell."
echo "=========================================================="
