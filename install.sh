#!/usr/bin/env bash
# ==============================================================================
# install.sh - Universal Reusable CLI Environment Installer
# Supports Debian/Ubuntu, Red Hat/Fedora/Alma/Rocky, Arch Linux, and macOS
# ==============================================================================

set -euo pipefail

CLI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$CLI_DIR/scripts"

# shellcheck source=scripts/lib.sh
. "$SCRIPTS_DIR/lib.sh"

usage() {
    printf 'Usage: %s [--profile <minimal|server|full>] [--dry-run] [-h|--help]\n' "${0##*/}"
}

parse_common_args "$@"

SUB_ARGS=("--profile" "$CLI_PROFILE")
if is_dry_run; then
    SUB_ARGS+=("--dry-run")
fi

printf '==========================================================\n'
printf ' Starting Universal Standalone CLI Setup (profile: %s)\n' "$CLI_PROFILE"
printf '==========================================================\n'

# 1. Detect Operating System & Architecture
# shellcheck source=scripts/00-detect-os.sh
. "$SCRIPTS_DIR/00-detect-os.sh"

# 2. Install Distro Packages
case "$DISTRO_FAMILY" in
    debian)
        log_info "Running Debian/Ubuntu package installation..."
        bash "$SCRIPTS_DIR/01-packages-debian.sh" "${SUB_ARGS[@]}"
        ;;
    redhat)
        log_info "Running Red Hat/Fedora package installation..."
        bash "$SCRIPTS_DIR/01-packages-redhat.sh" "${SUB_ARGS[@]}"
        ;;
    arch)
        log_info "Running Arch Linux package installation..."
        bash "$SCRIPTS_DIR/01-packages-arch.sh" "${SUB_ARGS[@]}"
        ;;
    macos)
        log_info "Running macOS (Homebrew) package installation..."
        bash "$SCRIPTS_DIR/01-packages-macos.sh" "${SUB_ARGS[@]}"
        ;;
    *)
        log_warn "Unknown or unsupported distro family ($DISTRO_FAMILY); attempting fallback binary installation..."
        ;;
esac

# 3. Setup Oh My Zsh, Powerlevel10k & Custom Plugins
bash "$SCRIPTS_DIR/02-omz-plugins.sh" "${SUB_ARGS[@]}"

# 4. Standalone Tool Fallbacks (ensures lazygit, eza, tldr, cliamp, etc.)
bash "$SCRIPTS_DIR/03-tools-fallback.sh" "${SUB_ARGS[@]}"

# 5. Download & Install Nerd Fonts
bash "$SCRIPTS_DIR/04-fonts.sh" "${SUB_ARGS[@]}"

# 6. Deploy Standalone Dotfiles (.zshrc, .p10k.zsh, .tmux.conf)
bash "$SCRIPTS_DIR/05-deploy-dotfiles.sh" "${SUB_ARGS[@]}"

# 7. Setup & Configure Tmux, TPM & tmux-powerline
bash "$SCRIPTS_DIR/06-tmux-powerline.sh" "${SUB_ARGS[@]}"

# 8. Install Rust/Cargo, dufs File Server & Custom Web UI
bash "$SCRIPTS_DIR/07-rust-dufs.sh" "${SUB_ARGS[@]}"

# 9. Run Health & Verification Checks (skipped during --dry-run)
if is_dry_run; then
    printf '\n'
    log_dry "Dry-run complete (profile: $CLI_PROFILE). Skipping tests/verify.sh; no system changes were made."
    exit 0
fi

printf '\n'
bash "$CLI_DIR/tests/verify.sh" --profile "$CLI_PROFILE"

printf '\n'
printf '==========================================================\n'
printf ' CLI Setup Complete!\n'
printf " Restart your terminal or type 'zsh' to enter your new shell.\n"
printf '==========================================================\n'
