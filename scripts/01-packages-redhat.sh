#!/usr/bin/env bash
# ==============================================================================
# 01-packages-redhat.sh - Package Installation for Red Hat / Fedora / Alma / Rocky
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

CORE_PKGS=(diffutils)
if [ "${INSTALL_RUST_DUFS:-0}" = "1" ]; then
    CORE_PKGS+=("gcc")
fi
OPT_PKGS=()
WANT_LAZYGIT=0
WANT_BAT=0
WANT_FD=0

for tool in "${PROFILE_TOOLS[@]}"; do
    case "$tool" in
        zsh | tmux | bc | git | wget | tar | unzip | xz | zstd | ca-certificates | psmisc | fontconfig)
            CORE_PKGS+=("$tool")
            ;;
        curl)
            # Minimal EL images ship curl-minimal which conflicts with curl
            if ! command -v curl >/dev/null 2>&1; then
                CORE_PKGS+=("curl")
            fi
            ;;
        fzf | htop | btop | eza | zoxide | tealdeer | glow | fastfetch)
            OPT_PKGS+=("$tool")
            ;;
        bat)
            OPT_PKGS+=("bat")
            WANT_BAT=1
            ;;
        fd)
            OPT_PKGS+=("fd-find")
            WANT_FD=1
            ;;
        lazygit)
            OPT_PKGS+=("lazygit")
            WANT_LAZYGIT=1
            ;;
        cliamp | pay-respects)
            # Handled by 03-tools-fallback.sh
            ;;
        *)
            log_warn "Unknown profile tool '$tool' in Red Hat package mapping; skipping."
            ;;
    esac
done

log_info "Configuring $PKG_MANAGER repositories for $DISTRO..."

if [ "$PKG_MANAGER" = "dnf" ] || command -v dnf >/dev/null 2>&1; then
    run_sudo "$PKG_MANAGER" install -y dnf-plugins-core 2>/dev/null || true
fi

# Enable EPEL and CRB/PowerTools on Enterprise Linux (RHEL, Alma, Rocky, CentOS, Oracle)
if [[ "$DISTRO" =~ ^(rhel|centos|almalinux|rocky|ol)$ ]]; then
    log_info "Enabling EPEL and CRB/PowerTools repositories for Enterprise Linux..."
    run_sudo "$PKG_MANAGER" install -y epel-release 2>/dev/null || true
    run_sudo "$PKG_MANAGER" config-manager --set-enabled crb 2>/dev/null || true
    run_sudo "$PKG_MANAGER" config-manager --set-enabled powertools 2>/dev/null || true
fi

# Enable lazygit Copr repository when lazygit is in the active profile
if [ "$WANT_LAZYGIT" -eq 1 ] && { [ "$PKG_MANAGER" = "dnf" ] || command -v dnf >/dev/null 2>&1; }; then
    log_info "Enabling lazygit Copr repository (atim/lazygit)..."
    run_sudo dnf copr enable -y atim/lazygit 2>/dev/null || true
fi

if [ "${#CORE_PKGS[@]}" -gt 0 ]; then
    log_info "Installing core packages via $PKG_MANAGER (${CLI_PROFILE} profile)..."
    run_sudo "$PKG_MANAGER" install -y "${CORE_PKGS[@]}"
fi

if [ "${#OPT_PKGS[@]}" -gt 0 ]; then
    log_info "Installing optional packages via $PKG_MANAGER..."
    if ! run_sudo "$PKG_MANAGER" install -y "${OPT_PKGS[@]}" 2>/dev/null; then
        log_warn "Some optional packages were not in default repos; installing available packages individually..."
        for pkg in "${OPT_PKGS[@]}"; do
            run_sudo "$PKG_MANAGER" install -y "$pkg" 2>/dev/null ||
                log_warn "Package '$pkg' not available in repos; fallback installer will handle it if supported."
        done
    fi
fi

# Harmonize bat and fd symlinks in ~/.local/bin if needed
if [ "$WANT_BAT" -eq 1 ] || [ "$WANT_FD" -eq 1 ]; then
    ensure_dir "$HOME/.local/bin"
    if is_dry_run; then
        log_dry "Would harmonize bat and fd symlinks in ~/.local/bin if present"
    else
        if [ "$WANT_BAT" -eq 1 ] && command -v bat >/dev/null 2>&1; then
            ln -sf "$(command -v bat)" "$HOME/.local/bin/bat" 2>/dev/null || true
        fi
        if [ "$WANT_FD" -eq 1 ]; then
            if command -v fd >/dev/null 2>&1; then
                ln -sf "$(command -v fd)" "$HOME/.local/bin/fd" 2>/dev/null || true
            elif command -v fdfind >/dev/null 2>&1; then
                ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd" 2>/dev/null || true
            fi
        fi
    fi
fi

log_info "Red Hat / Fedora package installation step complete."
