#!/usr/bin/env bash
# ==============================================================================
# 05-deploy-dotfiles.sh - Standalone Dotfiles Deployment & Shell Config
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
. "$SCRIPT_DIR/lib.sh"

usage() {
    printf 'Usage: %s [--profile <minimal|server|full>] [--dry-run] [-h|--help]\n' "${0##*/}"
}

parse_common_args "$@"
init_sudo

DOTFILES_DIR="$CLI_ROOT/dotfiles"
TIMESTAMP="$(date +'%Y%m%d_%H%M%S')"

log_info "Deploying standalone configuration files to $HOME..."

# 1. Deploy .zshrc
deploy_file "$DOTFILES_DIR/zshrc" "$HOME/.zshrc" "$TIMESTAMP"

# 2. Deploy .p10k.zsh
deploy_file "$DOTFILES_DIR/p10k.zsh" "$HOME/.p10k.zsh" "$TIMESTAMP"

# 3. Deploy .tmux.conf
if [ -f "$DOTFILES_DIR/tmux.conf" ]; then
    deploy_file "$DOTFILES_DIR/tmux.conf" "$HOME/.tmux.conf" "$TIMESTAMP"
fi

# 4. Record active profile for standalone tests/verify.sh
PROFILE_STATE_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/my-cli-env/profile"
if is_dry_run; then
    log_dry "Would record active profile '$CLI_PROFILE' -> $PROFILE_STATE_FILE"
else
    mkdir -p "$(dirname "$PROFILE_STATE_FILE")"
    printf '%s\n' "$CLI_PROFILE" >"$PROFILE_STATE_FILE"
fi

# 5. Ensure default login shell is zsh
ZSH_PATH="$(command -v zsh 2>/dev/null || true)"
TARGET_USER="${USER:-$(id -un)}"
if [ -n "$ZSH_PATH" ] && [ "${SHELL:-}" != "$ZSH_PATH" ]; then
    if is_dry_run; then
        log_dry "Would set default shell for $TARGET_USER to $ZSH_PATH"
    elif command -v chsh >/dev/null 2>&1; then
        if [ "$(id -u)" -eq 0 ]; then
            log_info "Setting default shell to $ZSH_PATH..."
            chsh -s "$ZSH_PATH" "$TARGET_USER" </dev/null 2>/dev/null || true
        elif [ -n "${SUDO:-}" ] && sudo -n true 2>/dev/null; then
            log_info "Setting default shell to $ZSH_PATH..."
            run_sudo chsh -s "$ZSH_PATH" "$TARGET_USER" </dev/null 2>/dev/null || true
        elif [ -t 0 ]; then
            log_info "Setting default shell to $ZSH_PATH..."
            chsh -s "$ZSH_PATH" "$TARGET_USER" 2>/dev/null ||
                run_sudo chsh -s "$ZSH_PATH" "$TARGET_USER" 2>/dev/null || true
        else
            log_warn "Cannot change default shell non-interactively without root/passwordless sudo; run 'chsh -s $ZSH_PATH' manually."
        fi
    fi
fi

# 6. Seamless interactive shell transition for SSH / login shells in ~/.bashrc
BASHRC="$HOME/.bashrc"
if [ -f "$BASHRC" ]; then
    if ! grep -q "Auto-switch to Zsh for interactive login shells" "$BASHRC" 2>/dev/null; then
        if is_dry_run; then
            log_dry "Would append interactive Zsh handoff to $BASHRC"
        else
            log_info "Adding seamless interactive Zsh handoff to ~/.bashrc..."
            cat <<'EOF' >>"$BASHRC"

# Auto-switch to Zsh for interactive login shells if Zsh is installed
if [ -t 1 ] && [[ $- == *i* ]] && [ -z "${ZSH_VERSION:-}" ] && [ -z "${SKIP_AUTO_ZSH:-}" ] && command -v zsh >/dev/null 2>&1; then
    SHELL="$(command -v zsh)"
    export SHELL
    exec zsh
fi
EOF
        fi
    fi
fi

log_info "Standalone dotfile deployment complete."
