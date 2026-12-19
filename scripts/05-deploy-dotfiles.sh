#!/usr/bin/env bash
# ==============================================================================
# 05-deploy-dotfiles.sh - Standalone Dotfiles Deployment & Shell Config
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLI_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DOTFILES_DIR="$CLI_ROOT/dotfiles"
TIMESTAMP="$(date +'%Y%m%d_%H%M%S')"

echo "[+] Deploying standalone configuration files to $HOME..."

# 1. Deploy .zshrc
if [ -f "$HOME/.zshrc" ]; then
    echo "[+] Backing up existing ~/.zshrc -> ~/.zshrc.bak.$TIMESTAMP"
    cp "$HOME/.zshrc" "$HOME/.zshrc.bak.$TIMESTAMP"
fi
cp "$DOTFILES_DIR/zshrc" "$HOME/.zshrc"
echo "[+] Copied $DOTFILES_DIR/zshrc -> ~/.zshrc"

# 2. Deploy .p10k.zsh
if [ -f "$HOME/.p10k.zsh" ]; then
    echo "[+] Backing up existing ~/.p10k.zsh -> ~/.p10k.zsh.bak.$TIMESTAMP"
    cp "$HOME/.p10k.zsh" "$HOME/.p10k.zsh.bak.$TIMESTAMP"
fi
cp "$DOTFILES_DIR/p10k.zsh" "$HOME/.p10k.zsh"
echo "[+] Copied $DOTFILES_DIR/p10k.zsh -> ~/.p10k.zsh"

# 3. Deploy .tmux.conf
if [ -f "$DOTFILES_DIR/tmux.conf" ]; then
    if [ -f "$HOME/.tmux.conf" ]; then
        echo "[+] Backing up existing ~/.tmux.conf -> ~/.tmux.conf.bak.$TIMESTAMP"
        cp "$HOME/.tmux.conf" "$HOME/.tmux.conf.bak.$TIMESTAMP"
    fi
    cp "$DOTFILES_DIR/tmux.conf" "$HOME/.tmux.conf"
    echo "[+] Copied $DOTFILES_DIR/tmux.conf -> ~/.tmux.conf"
fi

# 4. Ensure default login shell is zsh
ZSH_PATH="$(which zsh 2>/dev/null || true)"
if [ -n "$ZSH_PATH" ] && [ "$SHELL" != "$ZSH_PATH" ]; then
    echo "[+] Setting default shell to $ZSH_PATH..."
    if command -v chsh >/dev/null 2>&1; then
        chsh -s "$ZSH_PATH" "$USER" 2>/dev/null || $SUDO chsh -s "$ZSH_PATH" "$USER" 2>/dev/null || true
    fi
fi

# 5. Seamless interactive shell transition for SSH / login shells in ~/.bashrc
BASHRC="$HOME/.bashrc"
if [ -f "$BASHRC" ]; then
    if ! grep -q "Auto-switch to Zsh for interactive login shells" "$BASHRC" 2>/dev/null; then
        echo "[+] Adding seamless interactive Zsh handoff to ~/.bashrc..."
        cat <<'EOF' >> "$BASHRC"

# Auto-switch to Zsh for interactive login shells if Zsh is installed
if [ -t 1 ] && [[ $- == *i* ]] && [ -z "$ZSH_VERSION" ] && [ -z "$SKIP_AUTO_ZSH" ] && command -v zsh >/dev/null 2>&1; then
    export SHELL="$(which zsh)"
    exec zsh
fi
EOF
    fi
fi

echo "[+] Standalone dotfile deployment complete."
