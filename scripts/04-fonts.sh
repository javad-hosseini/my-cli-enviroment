#!/usr/bin/env bash
# ==============================================================================
# 04-fonts.sh - Automated Nerd Font Downloader & Font-Cache Updater
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
. "$SCRIPT_DIR/lib.sh"

usage() {
    printf 'Usage: %s [--profile <minimal|server|full>] [--dry-run] [-h|--help]\n' "${0##*/}"
}

parse_common_args "$@"
load_pins_manifest
load_profile_manifest "$CLI_PROFILE"
# shellcheck source=00-detect-os.sh
. "$SCRIPT_DIR/00-detect-os.sh"

if [ "${INSTALL_FONTS:-0}" != "1" ]; then
    log_info "Skipping Nerd Fonts installation (profile: $CLI_PROFILE)."
    exit 0
fi

if [ "$OS_KERNEL" = "Darwin" ]; then
    FONT_DIR="$HOME/Library/Fonts/NerdFonts"
else
    FONT_DIR="$HOME/.local/share/fonts/NerdFonts"
fi

log_info "Checking terminal typography & Nerd Fonts..."

fonts_already_installed() {
    if [ "$OS_KERNEL" != "Darwin" ] && command -v fc-list >/dev/null 2>&1; then
        local fc_families=""
        fc_families="$(fc-list : family 2>/dev/null || true)"
        if grep -iE "Iosevka.*Nerd|Meslo.*Nerd" <<<"$fc_families" >/dev/null 2>&1; then
            return 0
        fi
    fi
    if [ -d "$FONT_DIR" ] && [ -n "$(find "$FONT_DIR" -maxdepth 2 -type f \( -name "*.ttf" -o -name "*.otf" \) 2>/dev/null || true)" ]; then
        return 0
    fi
    return 1
}

if fonts_already_installed; then
    log_info "A compatible Nerd Font is already installed."
    exit 0
fi

if is_dry_run; then
    ensure_dir "$FONT_DIR"
    log_dry "Would download Iosevka.tar.xz ($PIN_NERD_FONTS_VERSION), verify SHA256 ($PIN_NERD_FONTS_IOSEVKA_SHA256), and install font files into $FONT_DIR"
    if [ "$OS_KERNEL" != "Darwin" ]; then
        log_dry "Would refresh font cache via fc-cache if available"
    fi
    exit 0
fi

ensure_dir "$FONT_DIR"
TMP_DIR="$(mktemp -d)"

install_iosevka() {
    local font_url="https://github.com/ryanoasis/nerd-fonts/releases/download/${PIN_NERD_FONTS_VERSION}/Iosevka.tar.xz"
    local archive="$TMP_DIR/Iosevka.tar.xz"

    log_info "Downloading Iosevka Nerd Font ($PIN_NERD_FONTS_VERSION)..."
    download_file "$font_url" "$archive" || return 1
    verify_sha256 "$archive" "$PIN_NERD_FONTS_IOSEVKA_SHA256" || return 1

    log_info "Extracting font files into $FONT_DIR..."
    tar -xf "$archive" -C "$TMP_DIR" || return 1
    find "$TMP_DIR" -type f \( -name "*.ttf" -o -name "*.otf" \) -exec cp {} "$FONT_DIR/" \;
}

install_meslo_fallback() {
    log_warn "Iosevka Nerd Font download or checksum failed; attempting MesloLGS NF fallback..."
    local base_url="https://github.com/romkatv/powerlevel10k-media/raw/${PIN_P10K_MEDIA_REF}"
    local entry encoded name expected_sha dest_file
    local -a fonts=(
        "MesloLGS%20NF%20Regular.ttf|MesloLGS NF Regular.ttf|$PIN_MESLO_REGULAR_SHA256"
        "MesloLGS%20NF%20Bold.ttf|MesloLGS NF Bold.ttf|$PIN_MESLO_BOLD_SHA256"
        "MesloLGS%20NF%20Italic.ttf|MesloLGS NF Italic.ttf|$PIN_MESLO_ITALIC_SHA256"
        "MesloLGS%20NF%20Bold%20Italic.ttf|MesloLGS NF Bold Italic.ttf|$PIN_MESLO_BOLD_ITALIC_SHA256"
    )

    for entry in "${fonts[@]}"; do
        IFS='|' read -r encoded name expected_sha <<<"$entry"
        dest_file="$TMP_DIR/$name"
        if download_file "${base_url}/${encoded}" "$dest_file" && verify_sha256 "$dest_file" "$expected_sha"; then
            cp "$dest_file" "$FONT_DIR/$name"
        else
            log_warn "Failed to download or verify $name"
        fi
    done
}

if ! install_iosevka; then
    install_meslo_fallback
fi

rm -rf "$TMP_DIR"

if [ -z "$(find "$FONT_DIR" -maxdepth 2 -type f \( -name "*.ttf" -o -name "*.otf" \) 2>/dev/null || true)" ]; then
    die "Failed to install Nerd Font files into $FONT_DIR."
fi

if [ "$OS_KERNEL" != "Darwin" ] && command -v fc-cache >/dev/null 2>&1; then
    log_info "Updating font cache via fc-cache..."
    fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true
fi

log_info "Nerd Fonts installed successfully in $FONT_DIR."
