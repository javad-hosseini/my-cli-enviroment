#!/usr/bin/env bash
# ==============================================================================
# 04-fonts.sh - Automated Nerd Font Downloader & Font-Cache Updater
# ==============================================================================

set -e

FONT_DIR="$HOME/.local/share/fonts/NerdFonts"
mkdir -p "$FONT_DIR"

echo "[+] Checking terminal typography & Nerd Fonts..."

# Check if Iosevka or Meslo Nerd Font is already installed
if fc-list : family 2>/dev/null | grep -iqE "Iosevka.*Nerd|Meslo.*Nerd"; then
    echo "[+] A compatible Nerd Font is already registered in fontconfig."
else
    echo "[+] Downloading Iosevka Nerd Font (Powerlevel10k & icons support)..."
    TMP_DIR=$(mktemp -d)
    
    # Download Iosevka Nerd Font release
    FONT_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Iosevka.tar.xz"
    if curl -fSL -o "$TMP_DIR/Iosevka.tar.xz" "$FONT_URL" 2>/dev/null; then
        echo "[+] Extracting font files into $FONT_DIR..."
        tar -xf "$TMP_DIR/Iosevka.tar.xz" -C "$FONT_DIR" --wildcards "*.ttf" "*.otf" 2>/dev/null || true
    else
        echo "[-] Standard release download failed; attempting MesloLGS NF fallback..."
        # Download official MesloLGS NF fonts (specifically optimized for p10k)
        for font in "MesloLGS%20NF%20Regular.ttf" "MesloLGS%20NF%20Bold.ttf" "MesloLGS%20NF%20Italic.ttf" "MesloLGS%20NF%20Bold%20Italic.ttf"; do
            curl -fSL -o "$FONT_DIR/$(echo "$font" | sed 's/%20/ /g')" "https://github.com/romkatv/powerlevel10k-media/raw/master/$font" 2>/dev/null || true
        done
    fi
    rm -rf "$TMP_DIR"

    # Refresh font cache
    if command -v fc-cache >/dev/null 2>&1; then
        echo "[+] Updating font cache via fc-cache..."
        fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true
    fi
    echo "[+] Nerd Fonts installed successfully in $FONT_DIR."
fi
