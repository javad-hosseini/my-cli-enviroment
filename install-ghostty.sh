#!/usr/bin/env bash
# ==============================================================================
# install-ghostty.sh - Standalone Desktop Installer for Ghostty Terminal
# Separate from server installers (install.sh / install-debian.sh / install-redhat.sh).
# Installs Ghostty, chafa, and yazi, deploys TokyoNight config & cursor smear/tilt/glide
# shader, applies optional Niri opacity rule, and updates p10k STATUS_OK contrast.
# ==============================================================================

set -euo pipefail

CLI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$CLI_DIR/scripts"

# shellcheck source=scripts/lib.sh
. "$SCRIPTS_DIR/lib.sh"

usage() {
    printf 'Usage: %s [--dry-run] [--skip-packages] [-h|--help]\n' "${0##*/}"
}

DRY_RUN="${DRY_RUN:-0}"
SKIP_PACKAGES=0

while [ "$#" -gt 0 ]; do
    case "$1" in
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        --skip-packages)
            SKIP_PACKAGES=1
            shift
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            exit 2
            ;;
    esac
done

case "$DRY_RUN" in
    0 | 1) ;;
    *)
        log_error "Invalid DRY_RUN value '$DRY_RUN'. Expected 0 or 1."
        exit 2
        ;;
esac
export DRY_RUN

printf '==========================================================\n'
printf ' Starting Desktop Ghostty Terminal Setup\n'
printf '==========================================================\n'

# shellcheck source=scripts/00-detect-os.sh
. "$SCRIPTS_DIR/00-detect-os.sh"

GHOSTTY_SRC_DIR="$CLI_DIR/dotfiles/ghostty"
XDG_CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
GHOSTTY_CFG_DIR="$XDG_CFG/ghostty"
NIRI_CFG_DIR="$XDG_CFG/niri"
P10K_FILE="$HOME/.p10k.zsh"
TIMESTAMP="$(date +'%Y%m%d_%H%M%S')"

install_packages_redhat() {
    if [ "$PKG_MANAGER" = "dnf" ] || command -v dnf >/dev/null 2>&1; then
        run_sudo "$PKG_MANAGER" install -y dnf-plugins-core 2>/dev/null || true
    fi

    if ! command -v ghostty >/dev/null 2>&1; then
        log_info "Installing ghostty via $PKG_MANAGER..."
        if ! run_sudo "$PKG_MANAGER" install -y ghostty 2>/dev/null; then
            if [ "$PKG_MANAGER" = "dnf" ] || command -v dnf >/dev/null 2>&1; then
                log_info "Enabling pgdev/ghostty Copr repository..."
                run_sudo dnf copr enable -y pgdev/ghostty 2>/dev/null || true
                run_sudo "$PKG_MANAGER" install -y ghostty ||
                    log_warn "Failed to install ghostty via $PKG_MANAGER; install it manually from https://ghostty.org."
            else
                log_warn "ghostty is not available via $PKG_MANAGER; install it manually from https://ghostty.org."
            fi
        fi
    fi

    if ! command -v chafa >/dev/null 2>&1; then
        log_info "Installing chafa via $PKG_MANAGER..."
        run_sudo "$PKG_MANAGER" install -y chafa ||
            log_warn "Failed to install chafa via $PKG_MANAGER."
    fi

    if ! command -v yazi >/dev/null 2>&1; then
        log_info "Installing yazi via $PKG_MANAGER..."
        if ! run_sudo "$PKG_MANAGER" install -y yazi 2>/dev/null; then
            if [ "$PKG_MANAGER" = "dnf" ] || command -v dnf >/dev/null 2>&1; then
                log_info "Enabling lihaohong/yazi Copr repository..."
                run_sudo dnf copr enable -y lihaohong/yazi 2>/dev/null || true
                run_sudo "$PKG_MANAGER" install -y yazi ||
                    log_warn "Failed to install yazi via $PKG_MANAGER."
            else
                log_warn "yazi is not available via $PKG_MANAGER."
            fi
        fi
    fi
}

install_packages_debian() {
    log_info "Updating apt package repositories..."
    run_sudo env DEBIAN_FRONTEND=noninteractive apt-get update -y

    local pkg
    for pkg in chafa ghostty yazi; do
        if command -v "$pkg" >/dev/null 2>&1; then
            continue
        fi
        if is_dry_run; then
            log_dry "Would check apt and install '$pkg' if available"
        elif apt-cache show "$pkg" >/dev/null 2>&1; then
            log_info "Installing $pkg via apt..."
            run_sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "$pkg" ||
                log_warn "Failed to install '$pkg' via apt."
        else
            log_warn "Package '$pkg' is not in configured apt repositories; install it manually."
        fi
    done
}

install_packages_arch() {
    local -a pkgs=(ghostty chafa yazi)
    log_info "Installing desktop terminal packages via pacman..."
    if ! run_sudo pacman -Sy --needed --noconfirm "${pkgs[@]}"; then
        log_warn "Batch pacman install failed; attempting individual installs..."
        local pkg
        for pkg in "${pkgs[@]}"; do
            run_sudo pacman -S --needed --noconfirm "$pkg" ||
                log_warn "Could not install '$pkg' via pacman."
        done
    fi
}

install_packages_macos() {
    if ! command -v brew >/dev/null 2>&1; then
        if is_dry_run; then
            log_warn "Homebrew (brew) is not installed; live install will require Homebrew."
            return 0
        fi
        die "Homebrew (brew) is required on macOS. Install it from https://brew.sh and re-run."
    fi

    if ! command -v ghostty >/dev/null 2>&1; then
        run_cmd brew install --cask ghostty ||
            log_warn "Failed to install Ghostty via Homebrew cask."
    fi
    local pkg
    for pkg in chafa yazi; do
        if ! command -v "$pkg" >/dev/null 2>&1; then
            run_cmd brew install "$pkg" ||
                log_warn "Failed to install '$pkg' via Homebrew."
        fi
    done
}

patch_p10k_status_ok() {
    if [ ! -f "$P10K_FILE" ]; then
        log_info "No $P10K_FILE found; skipping Powerlevel10k STATUS_OK TokyoNight contrast fix."
        return 0
    fi

    local already_patched=1
    local key expected
    local -a pairs=(
        "POWERLEVEL9K_STATUS_OK_FOREGROUND|'#9ece6a'"
        "POWERLEVEL9K_STATUS_OK_BACKGROUND|'#3b4261'"
        "POWERLEVEL9K_STATUS_OK_PIPE_FOREGROUND|'#9ece6a'"
        "POWERLEVEL9K_STATUS_OK_PIPE_BACKGROUND|'#3b4261'"
    )
    local entry
    for entry in "${pairs[@]}"; do
        IFS='|' read -r key expected <<<"$entry"
        if ! grep -qE "^[[:space:]]*typeset[[:space:]]+-g[[:space:]]+${key}=${expected}[[:space:]]*$" "$P10K_FILE"; then
            already_patched=0
            break
        fi
    done

    if [ "$already_patched" -eq 1 ]; then
        log_info "Unchanged: $P10K_FILE (STATUS_OK TokyoNight contrast already applied)"
        return 0
    fi

    if is_dry_run; then
        log_dry "Would backup $P10K_FILE -> ${P10K_FILE}.bak.${TIMESTAMP} and apply STATUS_OK TokyoNight contrast colors"
        return 0
    fi

    cp "$P10K_FILE" "${P10K_FILE}.bak.${TIMESTAMP}"
    log_info "Backed up $P10K_FILE -> ${P10K_FILE}.bak.${TIMESTAMP}"

    local tmp_file
    tmp_file="$(mktemp)"
    awk -v q="'" '
        /^[[:space:]]*typeset[[:space:]]+-g[[:space:]]+POWERLEVEL9K_STATUS_OK_FOREGROUND=/ {
            sub(/=.*/, "=" q "#9ece6a" q)
        }
        /^[[:space:]]*typeset[[:space:]]+-g[[:space:]]+POWERLEVEL9K_STATUS_OK_BACKGROUND=/ {
            sub(/=.*/, "=" q "#3b4261" q)
        }
        /^[[:space:]]*typeset[[:space:]]+-g[[:space:]]+POWERLEVEL9K_STATUS_OK_PIPE_FOREGROUND=/ {
            sub(/=.*/, "=" q "#9ece6a" q)
        }
        /^[[:space:]]*typeset[[:space:]]+-g[[:space:]]+POWERLEVEL9K_STATUS_OK_PIPE_BACKGROUND=/ {
            sub(/=.*/, "=" q "#3b4261" q)
        }
        { print }
    ' "$P10K_FILE" >"$tmp_file"
    mv "$tmp_file" "$P10K_FILE"
    log_info "Applied Powerlevel10k STATUS_OK TokyoNight contrast fix to $P10K_FILE"
}

# 1. Install Ghostty, chafa & yazi
if [ "$SKIP_PACKAGES" -eq 1 ]; then
    log_info "Skipping package installation (--skip-packages)."
else
    case "$DISTRO_FAMILY" in
        redhat)
            install_packages_redhat
            ;;
        debian)
            install_packages_debian
            ;;
        arch)
            install_packages_arch
            ;;
        macos)
            install_packages_macos
            ;;
        *)
            log_warn "Unsupported distro family ($DISTRO_FAMILY); skipping package installation and deploying configs only."
            ;;
    esac
fi

# 2. Deploy Ghostty config and cursor smear shader
log_info "Deploying Ghostty configuration to $GHOSTTY_CFG_DIR..."
deploy_file "$GHOSTTY_SRC_DIR/config.ghostty" "$GHOSTTY_CFG_DIR/config.ghostty" "$TIMESTAMP"
deploy_file "$GHOSTTY_SRC_DIR/shaders/cursor_smear.glsl" "$GHOSTTY_CFG_DIR/shaders/cursor_smear.glsl" "$TIMESTAMP"

# 3. Deploy Niri opacity rule if Niri config directory exists
if [ -d "$NIRI_CFG_DIR" ]; then
    log_info "Niri detected at $NIRI_CFG_DIR; deploying Mode 1 opacity rule..."
    deploy_file "$GHOSTTY_SRC_DIR/niri/opacity-1-solid.kdl" "$NIRI_CFG_DIR/modes/opacity-1-solid.kdl" "$TIMESTAMP"
    log_info "Niri keybind reminder: add 'Mod+Return { spawn \"ghostty\"; }' to $NIRI_CFG_DIR/config/keybinds.kdl, then run 'niri-opacity-mode 1 && niri validate'."
else
    log_info "No Niri config directory found at $NIRI_CFG_DIR; skipping Niri opacity rule."
fi

# 4. Apply Powerlevel10k STATUS_OK TokyoNight contrast fix
patch_p10k_status_ok

# 5. Validate Ghostty configuration
if is_dry_run; then
    printf '\n'
    log_dry "Dry-run complete. Skipping ghostty +validate-config; no system changes were made."
    exit 0
fi

if command -v ghostty >/dev/null 2>&1; then
    if ghostty +validate-config >/dev/null 2>&1; then
        log_info "Ghostty configuration validated successfully (ghostty +validate-config)."
    else
        log_warn "ghostty +validate-config reported issues; run it directly to inspect."
    fi
fi

printf '\n'
printf '==========================================================\n'
printf ' Desktop Ghostty Setup Complete!\n'
printf " Restart Ghostty (e.g. 'pkill ghostty') to apply CSD/theme changes.\n"
printf '==========================================================\n'
