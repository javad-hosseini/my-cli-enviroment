#!/usr/bin/env bash
# ==============================================================================
# 02-omz-plugins.sh - Non-interactive Oh My Zsh & Plugin Setup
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

ZSH_DIR="${ZSH:-$HOME/.oh-my-zsh}"
CUSTOM_DIR="${ZSH_CUSTOM:-$ZSH_DIR/custom}"

# 1. Install Oh My Zsh via pinned git clone (no remote pipe installer)
if [ -e "$ZSH_DIR" ]; then
    log_info "Oh My Zsh is already installed at $ZSH_DIR."
elif is_dry_run; then
    clone_pinned "$PIN_OMZ_REPO" "$PIN_OMZ_REF" "$ZSH_DIR"
    log_dry "Would configure Oh My Zsh git settings in $ZSH_DIR"
else
    log_info "Cloning Oh My Zsh (pinned: $PIN_OMZ_REF)..."
    (
        umask g-w,o-w
        clone_pinned "$PIN_OMZ_REPO" "$PIN_OMZ_REF" "$ZSH_DIR"
    )
    git -C "$ZSH_DIR" config core.eol lf
    git -C "$ZSH_DIR" config core.autocrlf false
    git -C "$ZSH_DIR" config oh-my-zsh.remote origin
    git -C "$ZSH_DIR" config oh-my-zsh.branch master
fi

# 2. Install Powerlevel10k Theme
P10K_DIR="$CUSTOM_DIR/themes/powerlevel10k"
if [ -e "$P10K_DIR" ]; then
    log_info "Powerlevel10k is already present at $P10K_DIR."
else
    log_info "Cloning Powerlevel10k theme ($PIN_P10K_REF)..."
    clone_pinned "$PIN_P10K_REPO" "$PIN_P10K_REF" "$P10K_DIR"
fi

# 3. Install Custom Plugins
clone_plugin() {
    local name="$1"
    local repo="$2"
    local ref="$3"
    local dest="$CUSTOM_DIR/plugins/$name"
    if [ -e "$dest" ]; then
        log_info "Plugin $name is already present at $dest."
    else
        log_info "Cloning plugin: $name ($ref)..."
        clone_pinned "$repo" "$ref" "$dest"
    fi
}

clone_plugin "fzf-tab" "$PIN_FZF_TAB_REPO" "$PIN_FZF_TAB_REF"
clone_plugin "zsh-autosuggestions" "$PIN_ZSH_AUTOSUGGESTIONS_REPO" "$PIN_ZSH_AUTOSUGGESTIONS_REF"
clone_plugin "zsh-syntax-highlighting" "$PIN_ZSH_SYNTAX_HIGHLIGHTING_REPO" "$PIN_ZSH_SYNTAX_HIGHLIGHTING_REF"

log_info "Oh My Zsh and plugins configuration complete."
