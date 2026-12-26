#!/usr/bin/env bash
# ==============================================================================
# 01-packages-macos.sh - Package Installation for macOS (Homebrew)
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

HAS_BREW=1
if ! command -v brew >/dev/null 2>&1; then
    HAS_BREW=0
    if is_dry_run; then
        log_warn "Homebrew (brew) is not installed; live install will require Homebrew."
    else
        die "Homebrew (brew) is required on macOS. Install it from https://brew.sh and re-run."
    fi
fi

PACKAGES=()
for tool in "${PROFILE_TOOLS[@]}"; do
    case "$tool" in
        zsh | tmux | bc | git | curl | wget | zstd | fzf | htop | eza | bat | fd | zoxide | btop | tealdeer | lazygit | glow | fastfetch)
            PACKAGES+=("$tool")
            ;;
        psmisc | ca-certificates | fontconfig | tar | unzip | xz | cliamp | pay-respects)
            # System-provided on macOS, Linux-only, or handled by 03-tools-fallback.sh
            ;;
        *)
            log_warn "Unknown profile tool '$tool' in macOS package mapping; skipping."
            ;;
    esac
done

if [ "${#PACKAGES[@]}" -gt 0 ]; then
    log_info "Updating Homebrew metadata..."
    run_cmd brew update

    log_info "Installing packages via Homebrew (${CLI_PROFILE} profile)..."
    for pkg in "${PACKAGES[@]}"; do
        if [ "$HAS_BREW" -eq 1 ] && ! is_dry_run && brew list --formula "$pkg" >/dev/null 2>&1; then
            log_info "Homebrew formula already installed: $pkg"
            continue
        fi
        if ! run_cmd brew install "$pkg"; then
            log_warn "Failed to install '$pkg' via Homebrew; fallback installer will handle it if supported."
        fi
    done
fi

log_info "macOS package installation step complete."
