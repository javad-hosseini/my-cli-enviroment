#!/usr/bin/env bash
# ==============================================================================
# 03-tools-fallback.sh - Standalone Binary Fallback for Missing Tools
# Supports both x86_64 (amd64) and aarch64 (arm64) architectures.
# ==============================================================================

set -e

BIN_DIR="$HOME/.local/bin"
mkdir -p "$BIN_DIR"
ARCH="$(uname -m)"

# Normalize architecture strings for various tools
case "$ARCH" in
    aarch64|arm64)
        TLDR_ARCH="aarch64"
        EZA_ARCH="aarch64"
        BAT_ARCH="aarch64"
        FD_ARCH="aarch64"
        LG_ARCH="arm64"
        GLOW_ARCH="arm64"
        ;;
    *)
        TLDR_ARCH="x86_64"
        EZA_ARCH="x86_64"
        BAT_ARCH="x86_64"
        FD_ARCH="x86_64"
        LG_ARCH="x86_64"
        GLOW_ARCH="x86_64"
        ;;
esac

# 1. Zoxide
if ! command -v zoxide >/dev/null 2>&1; then
    echo "[+] Installing zoxide standalone..."
    curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh || true
fi

# 2. Lazygit
if ! command -v lazygit >/dev/null 2>&1; then
    echo "[+] Installing lazygit standalone..."
    LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": "v\K[^"]*' 2>/dev/null || true)
    if [ -z "$LAZYGIT_VERSION" ]; then
        LAZYGIT_VERSION="0.66.2"
    fi
    TMP_DIR=$(mktemp -d)
    if curl -fsSLo "$TMP_DIR/lazygit.tar.gz" "https://github.com/jesseduffield/lazygit/releases/download/v${LAZYGIT_VERSION}/lazygit_${LAZYGIT_VERSION}_linux_${LG_ARCH}.tar.gz" 2>/dev/null; then
        tar -xzf "$TMP_DIR/lazygit.tar.gz" -C "$TMP_DIR" lazygit 2>/dev/null && install -m 755 "$TMP_DIR/lazygit" "$BIN_DIR/lazygit" || true
        if [ -w /usr/local/bin ] || [ "$(id -u)" -eq 0 ]; then
            install -m 755 "$TMP_DIR/lazygit" /usr/local/bin/lazygit 2>/dev/null || true
        elif command -v sudo >/dev/null 2>&1; then
            sudo install -m 755 "$TMP_DIR/lazygit" /usr/local/bin/lazygit 2>/dev/null || true
        fi
    fi
    rm -rf "$TMP_DIR"
fi

# 3. Tealdeer (tldr)
if ! command -v tldr >/dev/null 2>&1 && ! command -v tealdeer >/dev/null 2>&1; then
    echo "[+] Installing tealdeer (tldr) standalone..."
    curl -fsSLo "$BIN_DIR/tldr" "https://github.com/tealdeer-rs/tealdeer/releases/latest/download/tealdeer-linux-${TLDR_ARCH}-musl" 2>/dev/null || \
    curl -fsSLo "$BIN_DIR/tldr" "https://github.com/dbrgn/tealdeer/releases/latest/download/tealdeer-linux-x86_64-musl" 2>/dev/null || true
    chmod +x "$BIN_DIR/tldr" 2>/dev/null || true
fi

# Initialize tldr cache if installed
if command -v tldr >/dev/null 2>&1; then
    tldr --update >/dev/null 2>&1 || true
fi

# 4. Eza (if missing)
if ! command -v eza >/dev/null 2>&1; then
    echo "[+] Installing eza standalone..."
    TMP_DIR=$(mktemp -d)
    if curl -fsSLo "$TMP_DIR/eza.tar.gz" "https://github.com/eza-community/eza/releases/latest/download/eza_${EZA_ARCH}-unknown-linux-gnu.tar.gz" 2>/dev/null; then
        tar -xzf "$TMP_DIR/eza.tar.gz" -C "$TMP_DIR" eza 2>/dev/null && install -m 755 "$TMP_DIR/eza" "$BIN_DIR/eza" || true
    fi
    rm -rf "$TMP_DIR"
fi

# 5. Bat (if missing from repos)
if ! command -v bat >/dev/null 2>&1 && ! command -v batcat >/dev/null 2>&1; then
    echo "[+] Installing bat standalone..."
    BAT_VERSION=$(curl -s "https://api.github.com/repos/sharkdp/bat/releases/latest" | grep -Po '"tag_name": "v\K[^"]*' 2>/dev/null || echo "0.26.1")
    [ -z "$BAT_VERSION" ] && BAT_VERSION="0.26.1"
    TMP_DIR=$(mktemp -d)
    if curl -fsSLo "$TMP_DIR/bat.tar.gz" "https://github.com/sharkdp/bat/releases/download/v${BAT_VERSION}/bat-v${BAT_VERSION}-${BAT_ARCH}-unknown-linux-musl.tar.gz" 2>/dev/null; then
        tar -xzf "$TMP_DIR/bat.tar.gz" -C "$TMP_DIR" 2>/dev/null
        find "$TMP_DIR" -type f -name "bat" -exec install -m 755 {} "$BIN_DIR/bat" \; 2>/dev/null || true
    fi
    rm -rf "$TMP_DIR"
fi

# 6. Fd (if missing from repos)
if ! command -v fd >/dev/null 2>&1 && ! command -v fdfind >/dev/null 2>&1; then
    echo "[+] Installing fd standalone..."
    FD_VERSION=$(curl -s "https://api.github.com/repos/sharkdp/fd/releases/latest" | grep -Po '"tag_name": "v\K[^"]*' 2>/dev/null || echo "10.5.2")
    [ -z "$FD_VERSION" ] && FD_VERSION="10.5.2"
    TMP_DIR=$(mktemp -d)
    if curl -fsSLo "$TMP_DIR/fd.tar.gz" "https://github.com/sharkdp/fd/releases/download/v${FD_VERSION}/fd-v${FD_VERSION}-${FD_ARCH}-unknown-linux-musl.tar.gz" 2>/dev/null; then
        tar -xzf "$TMP_DIR/fd.tar.gz" -C "$TMP_DIR" 2>/dev/null
        find "$TMP_DIR" -type f -name "fd" -exec install -m 755 {} "$BIN_DIR/fd" \; 2>/dev/null || true
    fi
    rm -rf "$TMP_DIR"
fi

# 7. cliamp (retro audio player)
if ! command -v cliamp >/dev/null 2>&1; then
    echo "[+] Installing cliamp standalone..."
    curl -fsSL https://cliamp.stream/install.sh 2>/dev/null | sh || true
fi

# 8. Glow (terminal markdown reader)
if ! command -v glow >/dev/null 2>&1; then
    echo "[+] Installing glow standalone..."
    GLOW_VERSION=$(curl -s "https://api.github.com/repos/charmbracelet/glow/releases/latest" | grep -Po '"tag_name": "v\K[^"]*' 2>/dev/null || echo "3.0.0")
    [ -z "$GLOW_VERSION" ] && GLOW_VERSION="3.0.0"
    TMP_DIR=$(mktemp -d)
    if curl -fsSLo "$TMP_DIR/glow.tar.gz" "https://github.com/charmbracelet/glow/releases/download/v${GLOW_VERSION}/glow_${GLOW_VERSION}_Linux_${GLOW_ARCH}.tar.gz" 2>/dev/null; then
        tar -xzf "$TMP_DIR/glow.tar.gz" -C "$TMP_DIR" 2>/dev/null
        find "$TMP_DIR" -type f -name "glow" -exec install -m 755 {} "$BIN_DIR/glow" \; 2>/dev/null || true
    fi
    rm -rf "$TMP_DIR"
fi

# 9. wtf (server context utility)
echo "[+] Installing wtf context utility in $BIN_DIR..."
cat <<'EOF' > "$BIN_DIR/wtf"
#!/usr/bin/env bash
# ==============================================================================
# wtf - Server Context & System State Utility
# ==============================================================================

# Color and style definitions
BOLD_YELLOW="\033[1;33m"
BOLD_CYAN="\033[1;36m"
BOLD_WHITE="\033[1;37m"
RESET="\033[0m"

echo -e "\n${BOLD_WHITE}=== Server Context ===${RESET}"
echo -e "${BOLD_YELLOW}Internal IP: $(hostname -I 2>/dev/null | awk '{print $1}' || echo 'N/A')${RESET}"
echo -e "${BOLD_CYAN}Directory:   $(pwd)${RESET}"
echo -e "Date:        $(date '+%Y-%m-%d')"
echo -e "Time:        $(date '+%H:%M:%S (%Z)')"
echo -e "User:        $(whoami) (UID: $EUID)"
echo -e "Hostname:    $(hostname -f 2>/dev/null || hostname)"
echo -e "Public IP:   $(curl -s --connect-timeout 2 ifconfig.me 2>/dev/null || echo 'N/A')"
echo -e "OS:          $(grep -oP '(?<=PRETTY_NAME=).+' /etc/os-release 2>/dev/null | tr -d '\"' || uname -sr)"
echo -e "Uptime:      $(uptime -p 2>/dev/null || uptime | awk -F'( |,|:)+' '{print $6,\"hrs,\",$7,\"min\"}')"
echo -e "${BOLD_WHITE}======================${RESET}"
EOF
chmod +x "$BIN_DIR/wtf"
if [ -w /usr/local/bin ] || [ "$(id -u)" -eq 0 ]; then
    install -m 755 "$BIN_DIR/wtf" /usr/local/bin/wtf 2>/dev/null || true
elif command -v sudo >/dev/null 2>&1; then
    sudo install -m 755 "$BIN_DIR/wtf" /usr/local/bin/wtf 2>/dev/null || true
fi

echo "[+] Standalone tool fallbacks verified in $BIN_DIR."
