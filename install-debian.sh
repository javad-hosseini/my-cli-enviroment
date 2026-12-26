#!/usr/bin/env bash
# ==============================================================================
# install-debian.sh - Dedicated Installer for Debian / Ubuntu Family (.deb / apt)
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
printf ' Starting Debian / Ubuntu Standalone CLI Setup (profile: %s)\n' "$CLI_PROFILE"
printf '==========================================================\n'

# 0. Detect OS, Architecture & Initialize SUDO
# shellcheck source=scripts/00-detect-os.sh
. "$SCRIPTS_DIR/00-detect-os.sh"

# 1. Package Installation (Apt + Keyrings + Bat/Fd links)
bash "$SCRIPTS_DIR/01-packages-debian.sh" "${SUB_ARGS[@]}"

# 2. Setup Oh My Zsh & Plugins
bash "$SCRIPTS_DIR/02-omz-plugins.sh" "${SUB_ARGS[@]}"

# 3. Standalone Tool Fallbacks
bash "$SCRIPTS_DIR/03-tools-fallback.sh" "${SUB_ARGS[@]}"

# 4. Download & Install Nerd Fonts
bash "$SCRIPTS_DIR/04-fonts.sh" "${SUB_ARGS[@]}"

# 5. Deploy Standalone Dotfiles (.zshrc, .p10k.zsh, .tmux.conf)
bash "$SCRIPTS_DIR/05-deploy-dotfiles.sh" "${SUB_ARGS[@]}"

# 6. Setup & Configure Tmux, TPM & tmux-powerline
bash "$SCRIPTS_DIR/06-tmux-powerline.sh" "${SUB_ARGS[@]}"

# 7. Install Rust/Cargo, dufs File Server & Custom Web UI
bash "$SCRIPTS_DIR/07-rust-dufs.sh" "${SUB_ARGS[@]}"

# 8. Run Verification (skipped during --dry-run)
if is_dry_run; then
    printf '\n'
    log_dry "Dry-run complete (profile: $CLI_PROFILE). Skipping tests/verify.sh; no system changes were made."
    exit 0
fi

printf '\n'
bash "$CLI_DIR/tests/verify.sh" --profile "$CLI_PROFILE"

printf '\n'
printf '==========================================================\n'
printf ' Debian / Ubuntu CLI Setup Complete!\n'
printf " Restart your terminal or type 'zsh' to enter your new shell.\n"
printf '==========================================================\n'
