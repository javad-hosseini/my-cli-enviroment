#!/usr/bin/env bash
# ==============================================================================
# install-debian.sh - Dedicated Installer for Debian / Ubuntu Family (.deb / apt)
# ==============================================================================

set -e

CLI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$CLI_DIR/scripts"

echo "=========================================================="
echo " 🚀 Starting Debian / Ubuntu Standalone CLI Setup"
echo "=========================================================="

# 1. Package Installation (Apt + Keyrings + Bat/Fd links)
bash "$SCRIPTS_DIR/01-packages-debian.sh"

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
echo " ✨ Debian / Ubuntu CLI Setup Complete!"
echo " Restart your terminal or type 'zsh' to enter your new shell."
echo "=========================================================="
