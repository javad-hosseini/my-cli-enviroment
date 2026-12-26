#!/usr/bin/env bash
# ==============================================================================
# 01-packages-arch.sh - Package Installation for Arch Linux Family
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
. "$SCRIPT_DIR/lib.sh"

usage() {
    printf 'Usage: %s [--profile <minimal|server|full>] [--dry-run] [-h|--help]\n' "${0##*/}"
}

parse_common_args "$@"
load_profile_manifest "$CLI_PROFILE"
# shellcheck source=00-detect-os.sh
. "$SCRIPT_DIR/00-detect-os.sh"

PACKAGES=()
for tool in "${PROFILE_TOOLS[@]}"; do
    case "$tool" in
        zsh | tmux | bc | git | curl | wget | tar | unzip | xz | zstd | ca-certificates | fzf | psmisc | htop | eza | bat | fd | zoxide | btop | tealdeer | lazygit | glow | fastfetch | fontconfig)
            PACKAGES+=("$tool")
            ;;
        cliamp | pay-respects)
            # Handled by 03-tools-fallback.sh
            ;;
        *)
            log_warn "Unknown profile tool '$tool' in Arch package mapping; skipping."
            ;;
    esac
done

if [ "${INSTALL_RUST_DUFS:-0}" = "1" ]; then
    PACKAGES+=("gcc")
fi

if [ "${#PACKAGES[@]}" -gt 0 ]; then
    log_info "Installing packages via pacman (${CLI_PROFILE} profile)..."
    if ! run_sudo pacman -Sy --needed --noconfirm "${PACKAGES[@]}"; then
        log_warn "Batch pacman install failed; attempting individual package installs..."
        for pkg in "${PACKAGES[@]}"; do
            run_sudo pacman -S --needed --noconfirm "$pkg" ||
                log_warn "Package '$pkg' could not be installed via pacman; fallback installer will handle it if supported."
        done
    fi
fi

log_info "Arch Linux package installation step complete."
