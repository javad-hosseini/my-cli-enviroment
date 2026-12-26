#!/usr/bin/env bash
# ==============================================================================
# 01-packages-debian.sh - Package Installation for Debian / Ubuntu Family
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

CORE_PKGS=()
OPT_PKGS=()
WANT_EZA=0
WANT_GLOW=0
WANT_BAT=0
WANT_FD=0

for tool in "${PROFILE_TOOLS[@]}"; do
    case "$tool" in
        zsh | tmux | bc | git | curl | wget | tar | unzip | zstd | ca-certificates | fzf | psmisc | htop | btop | fontconfig)
            CORE_PKGS+=("$tool")
            ;;
        xz)
            CORE_PKGS+=("xz-utils")
            ;;
        fd)
            OPT_PKGS+=("fd-find")
            WANT_FD=1
            ;;
        bat)
            OPT_PKGS+=("bat")
            WANT_BAT=1
            ;;
        zoxide | fastfetch | tealdeer | lazygit)
            OPT_PKGS+=("$tool")
            ;;
        eza)
            WANT_EZA=1
            ;;
        glow)
            WANT_GLOW=1
            ;;
        cliamp | pay-respects)
            # Handled by 03-tools-fallback.sh
            ;;
        *)
            log_warn "Unknown profile tool '$tool' in Debian package mapping; skipping."
            ;;
    esac
done

if [ "$WANT_EZA" -eq 1 ] || [ "$WANT_GLOW" -eq 1 ]; then
    CORE_PKGS+=("gnupg")
fi

if [ "${INSTALL_RUST_DUFS:-0}" = "1" ]; then
    CORE_PKGS+=("build-essential")
fi

log_info "Updating apt package repositories..."
run_sudo env DEBIAN_FRONTEND=noninteractive apt-get update -y

if [ "${#CORE_PKGS[@]}" -gt 0 ]; then
    log_info "Installing core packages via apt (${CLI_PROFILE} profile)..."
    run_sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "${CORE_PKGS[@]}"
fi

APT_REPOS_ADDED=0

if [ "$WANT_EZA" -eq 1 ] && ! command -v eza >/dev/null 2>&1; then
    if is_dry_run; then
        log_dry "Would configure Gierens apt repository (https://deb.gierens.de) for eza"
    else
        log_info "Configuring official eza repository for Debian/Ubuntu..."
        run_sudo mkdir -p /etc/apt/keyrings
        tmp_key="$(mktemp)"
        if download_file "https://raw.githubusercontent.com/eza-community/eza/main/deb.asc" "$tmp_key" && [ -s "$tmp_key" ]; then
            if run_sudo gpg --dearmor --yes -o /etc/apt/keyrings/gierens.gpg <"$tmp_key" 2>/dev/null; then
                printf 'deb [signed-by=/etc/apt/keyrings/gierens.gpg] https://deb.gierens.de stable main\n' |
                    run_sudo tee /etc/apt/sources.list.d/gierens.list >/dev/null
                run_sudo chmod 644 /etc/apt/keyrings/gierens.gpg /etc/apt/sources.list.d/gierens.list 2>/dev/null || true
                APT_REPOS_ADDED=1
            else
                log_warn "Failed to dearmor Gierens GPG key; fallback script will install eza if needed."
            fi
        else
            log_warn "Failed to download Gierens GPG key; fallback script will install eza if needed."
        fi
        rm -f "$tmp_key"
    fi
fi

if [ "$WANT_GLOW" -eq 1 ] && ! command -v glow >/dev/null 2>&1; then
    if is_dry_run; then
        log_dry "Would configure Charmbracelet apt repository (https://repo.charm.sh/apt/) for glow"
    else
        log_info "Configuring official Charmbracelet repository for glow..."
        run_sudo mkdir -p /etc/apt/keyrings
        tmp_key="$(mktemp)"
        if download_file "https://repo.charm.sh/apt/gpg.key" "$tmp_key" && [ -s "$tmp_key" ]; then
            if run_sudo gpg --dearmor --yes -o /etc/apt/keyrings/charm.gpg <"$tmp_key" 2>/dev/null; then
                printf 'deb [signed-by=/etc/apt/keyrings/charm.gpg] https://repo.charm.sh/apt/ * *\n' |
                    run_sudo tee /etc/apt/sources.list.d/charm.list >/dev/null
                run_sudo chmod 644 /etc/apt/keyrings/charm.gpg /etc/apt/sources.list.d/charm.list 2>/dev/null || true
                APT_REPOS_ADDED=1
            else
                log_warn "Failed to dearmor Charmbracelet GPG key; fallback script will install glow if needed."
            fi
        else
            log_warn "Failed to download Charmbracelet GPG key; fallback script will install glow if needed."
        fi
        rm -f "$tmp_key"
    fi
fi

if [ "$APT_REPOS_ADDED" -eq 1 ]; then
    run_sudo env DEBIAN_FRONTEND=noninteractive apt-get update -y 2>/dev/null || true
fi

if [ "$WANT_EZA" -eq 1 ]; then
    OPT_PKGS+=("eza")
fi
if [ "$WANT_GLOW" -eq 1 ]; then
    OPT_PKGS+=("glow")
fi

if [ "${#OPT_PKGS[@]}" -gt 0 ]; then
    log_info "Installing optional CLI tools via apt..."
    for pkg in "${OPT_PKGS[@]}"; do
        run_sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "$pkg" 2>/dev/null ||
            log_warn "Package '$pkg' not available via apt; fallback installer will handle it if supported."
    done
fi

# Harmonize Debian binary names: batcat -> bat, fdfind -> fd
if [ "$WANT_BAT" -eq 1 ] || [ "$WANT_FD" -eq 1 ]; then
    ensure_dir "$HOME/.local/bin"
    if is_dry_run; then
        log_dry "Would link batcat -> ~/.local/bin/bat and fdfind -> ~/.local/bin/fd if present"
    else
        if [ "$WANT_BAT" -eq 1 ] && command -v batcat >/dev/null 2>&1; then
            ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
            log_info "Linked batcat -> ~/.local/bin/bat"
        fi
        if [ "$WANT_FD" -eq 1 ] && command -v fdfind >/dev/null 2>&1; then
            ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
            log_info "Linked fdfind -> ~/.local/bin/fd"
        fi
    fi
fi

log_info "Debian package installation step complete."
