#!/usr/bin/env bash
# ==============================================================================
# 06-tmux-powerline.sh - Automated TPM & tmux-powerline Installation & Setup
# Deploys tmux-powerline with custom 'modern-dark' theme & connects with TPM.
# ==============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLI_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DOTFILES_DIR="$CLI_ROOT/dotfiles"
TIMESTAMP="$(date +'%Y%m%d_%H%M%S')"

echo "[+] Starting Tmux and tmux-powerline automated setup..."

# 1. Verify tmux is available
if ! command -v tmux >/dev/null 2>&1; then
    echo "[-] tmux is not installed. Attempting to install..."
    SUDO_CMD="sudo"
    PROXY_URL="${HTTPS_PROXY:-${https_proxy:-${HTTP_PROXY:-${http_proxy:-}}}}"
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
        SUDO_CMD="sudo --preserve-env=HTTP_PROXY,HTTPS_PROXY,http_proxy,https_proxy,NO_PROXY,no_proxy"
    fi
    if command -v apt-get >/dev/null 2>&1; then
        $SUDO_CMD apt-get update -y && $SUDO_CMD apt-get install -y tmux bc
    elif command -v dnf >/dev/null 2>&1; then
        $SUDO_CMD dnf install -y tmux bc
    elif command -v yum >/dev/null 2>&1; then
        $SUDO_CMD yum install -y tmux bc
    elif command -v pacman >/dev/null 2>&1; then
        $SUDO_CMD pacman -Sy --noconfirm tmux bc
    else
        echo "[-] Error: Package manager not recognized. Please install tmux manually."
        exit 1
    fi
fi

# 2. Setup TPM (Tmux Plugin Manager)
TPM_DIR="$HOME/.tmux/plugins/tpm"
if [ ! -d "$TPM_DIR" ]; then
    echo "[+] Cloning Tmux Plugin Manager (TPM)..."
    mkdir -p "$HOME/.tmux/plugins"
    git clone --depth=1 https://github.com/tmux-plugins/tpm "$TPM_DIR"
else
    echo "[+] TPM already exists at $TPM_DIR."
fi

# 3. Setup tmux-powerline plugin
TMUX_POWERLINE_DIR="$HOME/.tmux/plugins/tmux-powerline"
if [ ! -d "$TMUX_POWERLINE_DIR" ]; then
    echo "[+] Cloning tmux-powerline repository..."
    git clone --depth=1 https://github.com/erikw/tmux-powerline.git "$TMUX_POWERLINE_DIR"
else
    echo "[+] tmux-powerline already exists at $TMUX_POWERLINE_DIR."
fi

chmod +x "$TMUX_POWERLINE_DIR/powerline.sh" \
         "$TMUX_POWERLINE_DIR/main.tmux" \
         "$TMUX_POWERLINE_DIR/doctor.sh" \
         "$TMUX_POWERLINE_DIR/generate_config.sh" 2>/dev/null || true

# 4. Deploy ~/.tmux.conf
if [ -f "$DOTFILES_DIR/tmux.conf" ]; then
    if [ -f "$HOME/.tmux.conf" ] && ! cmp -s "$DOTFILES_DIR/tmux.conf" "$HOME/.tmux.conf"; then
        echo "[+] Backing up existing ~/.tmux.conf -> ~/.tmux.conf.bak.$TIMESTAMP"
        cp "$HOME/.tmux.conf" "$HOME/.tmux.conf.bak.$TIMESTAMP"
    fi
    cp "$DOTFILES_DIR/tmux.conf" "$HOME/.tmux.conf"
    echo "[+] Deployed $DOTFILES_DIR/tmux.conf -> ~/.tmux.conf"
fi

# 5. Create user configuration directories
USER_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline"
mkdir -p "$USER_CONFIG_DIR/themes" "$USER_CONFIG_DIR/segments"

# Generate default configuration template if not present
if [ ! -f "$USER_CONFIG_DIR/config.sh.default" ]; then
    echo "[+] Generating upstream reference template config.sh.default..."
    (cd "$TMUX_POWERLINE_DIR" && ./generate_config.sh >/dev/null 2>&1 || true)
fi

# Deploy user custom config.sh
if [ -f "$DOTFILES_DIR/tmux-powerline/config.sh" ]; then
    if [ -f "$USER_CONFIG_DIR/config.sh" ] && ! cmp -s "$DOTFILES_DIR/tmux-powerline/config.sh" "$USER_CONFIG_DIR/config.sh"; then
        echo "[+] Backing up existing $USER_CONFIG_DIR/config.sh -> config.sh.bak.$TIMESTAMP"
        cp "$USER_CONFIG_DIR/config.sh" "$USER_CONFIG_DIR/config.sh.bak.$TIMESTAMP"
    fi
    cp "$DOTFILES_DIR/tmux-powerline/config.sh" "$USER_CONFIG_DIR/config.sh"
    echo "[+] Deployed custom config.sh -> $USER_CONFIG_DIR/config.sh"
fi

# Deploy modern-dark theme
if [ -f "$DOTFILES_DIR/tmux-powerline/themes/modern-dark.sh" ]; then
    cp "$DOTFILES_DIR/tmux-powerline/themes/modern-dark.sh" "$USER_CONFIG_DIR/themes/modern-dark.sh"
    echo "[+] Deployed modern-dark theme -> $USER_CONFIG_DIR/themes/modern-dark.sh"
fi

# 6. Initialize plugins via TPM
if [ -x "$TPM_DIR/bin/install_plugins" ]; then
    echo "[+] Running TPM plugin installation..."
    "$TPM_DIR/bin/install_plugins" >/dev/null 2>&1 || true
fi

# 7. Apply live configuration to tmux
if tmux info >/dev/null 2>&1 || tmux list-sessions >/dev/null 2>&1; then
    echo "[+] Active tmux session detected. Reloading tmux configuration..."
    tmux source-file "$HOME/.tmux.conf" 2>/dev/null || true
    tmux refresh-client -S 2>/dev/null || true
else
    echo "[+] Starting tmux background daemon to validate and compile status configuration..."
    tmux start-server 2>/dev/null || true
    tmux source-file "$HOME/.tmux.conf" 2>/dev/null || true
fi

# 8. Test segment generation
echo "[+] Validating tmux-powerline status line rendering..."
LEFT_STATUS="$("$TMUX_POWERLINE_DIR/powerline.sh" left 2>&1)"
RIGHT_STATUS="$("$TMUX_POWERLINE_DIR/powerline.sh" right 2>&1)"

if [ -n "$LEFT_STATUS" ] && [ -n "$RIGHT_STATUS" ]; then
    echo "  ✔ Left status segment rendered successfully."
    echo "  ✔ Right status segment rendered successfully."
else
    echo "  [-] Warning: Left or Right segment output was empty."
fi

echo "[+] Tmux and tmux-powerline automation complete."
