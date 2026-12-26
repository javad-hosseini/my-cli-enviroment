#!/usr/bin/env bash
# ==============================================================================
# 06-tmux-powerline.sh - Automated TPM & tmux-powerline Installation & Setup
# Deploys tmux-powerline with custom 'modern-dark' theme & connects with TPM.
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
# shellcheck source=00-detect-os.sh
. "$SCRIPT_DIR/00-detect-os.sh"

DOTFILES_DIR="$CLI_ROOT/dotfiles"
TIMESTAMP="$(date +'%Y%m%d_%H%M%S')"

log_info "Starting Tmux and tmux-powerline automated setup..."

# 1. Verify tmux is available
if ! command -v tmux >/dev/null 2>&1; then
    log_warn "tmux is not installed. Attempting to install..."
    if [ "$PKG_MANAGER" = "apt-get" ] || command -v apt-get >/dev/null 2>&1; then
        run_sudo env DEBIAN_FRONTEND=noninteractive apt-get update -y &&
            run_sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y tmux bc
    elif [ "$PKG_MANAGER" = "dnf" ] || command -v dnf >/dev/null 2>&1; then
        run_sudo dnf install -y tmux bc
    elif [ "$PKG_MANAGER" = "yum" ] || command -v yum >/dev/null 2>&1; then
        run_sudo yum install -y tmux bc
    elif [ "$PKG_MANAGER" = "pacman" ] || command -v pacman >/dev/null 2>&1; then
        run_sudo pacman -Sy --needed --noconfirm tmux bc
    elif [ "$PKG_MANAGER" = "brew" ] || command -v brew >/dev/null 2>&1; then
        run_cmd brew install tmux
    else
        die "Package manager not recognized. Please install tmux manually."
    fi
fi

# 2. Setup TPM (Tmux Plugin Manager)
TPM_DIR="$HOME/.tmux/plugins/tpm"
if [ -e "$TPM_DIR" ]; then
    log_info "TPM already exists at $TPM_DIR."
else
    log_info "Cloning Tmux Plugin Manager (TPM @ $PIN_TPM_REF)..."
    clone_pinned "$PIN_TPM_REPO" "$PIN_TPM_REF" "$TPM_DIR"
fi

# 3. Setup tmux-powerline plugin
TMUX_POWERLINE_DIR="$HOME/.tmux/plugins/tmux-powerline"
if [ -e "$TMUX_POWERLINE_DIR" ]; then
    log_info "tmux-powerline already exists at $TMUX_POWERLINE_DIR."
else
    log_info "Cloning tmux-powerline repository ($PIN_TMUX_POWERLINE_REF)..."
    clone_pinned "$PIN_TMUX_POWERLINE_REPO" "$PIN_TMUX_POWERLINE_REF" "$TMUX_POWERLINE_DIR"
fi

if ! is_dry_run; then
    chmod +x \
        "$TMUX_POWERLINE_DIR/powerline.sh" \
        "$TMUX_POWERLINE_DIR/main.tmux" \
        "$TMUX_POWERLINE_DIR/doctor.sh" \
        "$TMUX_POWERLINE_DIR/generate_config.sh" 2>/dev/null || true
fi

# 4. Deploy ~/.tmux.conf
if [ -f "$DOTFILES_DIR/tmux.conf" ]; then
    deploy_file "$DOTFILES_DIR/tmux.conf" "$HOME/.tmux.conf" "$TIMESTAMP"
fi

# 5. Create user configuration directories
USER_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline"
ensure_dir "$USER_CONFIG_DIR/themes"
ensure_dir "$USER_CONFIG_DIR/segments"

# Generate default configuration template if not present
if [ ! -f "$USER_CONFIG_DIR/config.sh.default" ]; then
    if is_dry_run; then
        log_dry "Would generate upstream reference template config.sh.default in $USER_CONFIG_DIR"
    else
        log_info "Generating upstream reference template config.sh.default..."
        (cd "$TMUX_POWERLINE_DIR" && ./generate_config.sh >/dev/null 2>&1 || true)
    fi
fi

# Deploy user custom config.sh
if [ -f "$DOTFILES_DIR/tmux-powerline/config.sh" ]; then
    deploy_file "$DOTFILES_DIR/tmux-powerline/config.sh" "$USER_CONFIG_DIR/config.sh" "$TIMESTAMP"
fi

# Deploy modern-dark theme (cmp -s guarded backup when changed)
if [ -f "$DOTFILES_DIR/tmux-powerline/themes/modern-dark.sh" ]; then
    deploy_file "$DOTFILES_DIR/tmux-powerline/themes/modern-dark.sh" "$USER_CONFIG_DIR/themes/modern-dark.sh" "$TIMESTAMP"
fi

# 6. Initialize plugins via TPM
if is_dry_run; then
    log_dry "Would run TPM plugin installation ($TPM_DIR/bin/install_plugins)"
elif [ -x "$TPM_DIR/bin/install_plugins" ]; then
    log_info "Running TPM plugin installation..."
    "$TPM_DIR/bin/install_plugins" >/dev/null 2>&1 || true
fi

# 7. Apply live configuration to tmux
if is_dry_run; then
    log_dry "Would reload or start tmux server with $HOME/.tmux.conf"
else
    if tmux info >/dev/null 2>&1 || tmux list-sessions >/dev/null 2>&1; then
        log_info "Active tmux session detected. Reloading tmux configuration..."
        tmux source-file "$HOME/.tmux.conf" 2>/dev/null || true
        tmux refresh-client -S 2>/dev/null || true
    else
        log_info "Starting tmux background daemon to validate and compile status configuration..."
        tmux start-server 2>/dev/null || true
        tmux source-file "$HOME/.tmux.conf" 2>/dev/null || true
    fi
fi

# 8. Test segment generation
if is_dry_run; then
    log_dry "Would validate tmux-powerline status line rendering ($TMUX_POWERLINE_DIR/powerline.sh left/right)"
else
    log_info "Validating tmux-powerline status line rendering..."
    if [ -z "$("$TMUX_POWERLINE_DIR/powerline.sh" left 2>&1 || true)" ] ||
        [ -z "$("$TMUX_POWERLINE_DIR/powerline.sh" right 2>&1 || true)" ]; then
        log_warn "Left or Right segment output was empty."
    else
        log_info "Left status segment rendered successfully."
        log_info "Right status segment rendered successfully."
    fi
fi

log_info "Tmux and tmux-powerline automation complete."
