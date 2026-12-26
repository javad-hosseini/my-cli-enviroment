#!/usr/bin/env bash
# ==============================================================================
# verify.sh - Profile-Aware CLI Environment Health & Verification Suite
# Validates Shell, Zsh, Plugins, Nerd Fonts, Tmux, TPM & tmux-powerline
# ==============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLI_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=../scripts/lib.sh
. "$CLI_ROOT/scripts/lib.sh"

usage() {
    printf 'Usage: %s [--profile <minimal|server|full>] [--dry-run] [-h|--help]\n' "${0##*/}"
}

# Precedence: --profile > exported CLI_PROFILE > persisted profile > default (full)
PROFILE_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/my-cli-env/profile"
if [ -z "${CLI_PROFILE+x}" ] && [ -r "$PROFILE_FILE" ]; then
    _persisted_profile="$(tr -d '[:space:]' <"$PROFILE_FILE" 2>/dev/null || true)"
    if [ -n "$_persisted_profile" ]; then
        CLI_PROFILE="$_persisted_profile"
    fi
fi

parse_common_args "$@"
load_profile_manifest "$CLI_PROFILE"

PASSED=0
FAILED=0

pass_msg() {
    printf '  \033[32m✔\033[0m %s\n' "$1"
    PASSED=$((PASSED + 1))
}

fail_msg() {
    printf '  \033[31m✘\033[0m %s\n' "$1"
    FAILED=$((FAILED + 1))
}

skip_msg() {
    printf '  \033[33m-\033[0m %s\n' "$1"
}

check_cmd() {
    local name="$1"
    local bin="$2"
    local resolved=""
    if resolved="$(command -v "$bin" 2>/dev/null)"; then
        pass_msg "Command '$name' ($bin) is available: $resolved"
    else
        fail_msg "Command '$name' ($bin) is missing!"
    fi
}

check_cmd_any() {
    local label="$1"
    shift
    local bin=""
    local resolved=""
    for bin in "$@"; do
        if resolved="$(command -v "$bin" 2>/dev/null)"; then
            pass_msg "Command '$label' ($bin) is available: $resolved"
            return 0
        fi
    done
    fail_msg "Command '$label' (tried: $*) is missing!"
}

check_dir() {
    local name="$1"
    local path="$2"
    if [ -d "$path" ]; then
        pass_msg "Component '$name' directory found: $path"
    else
        fail_msg "Component '$name' directory is missing: $path"
    fi
}

check_file() {
    local name="$1"
    local path="$2"
    if [ -f "$path" ]; then
        pass_msg "File '$name' found: $path"
    else
        fail_msg "File '$name' is missing: $path"
    fi
}

check_wtf() {
    local wtf_bin=""
    if ! wtf_bin="$(command -v wtf 2>/dev/null)"; then
        fail_msg "Command 'wtf' is missing!"
        return 0
    fi
    pass_msg "Command 'wtf' is available: $wtf_bin"

    if bash -n "$wtf_bin" 2>/dev/null; then
        pass_msg "Syntax validation passed: $wtf_bin"
    else
        fail_msg "Syntax validation failed on $wtf_bin!"
    fi

    if WTF_OFFLINE=1 "$wtf_bin" >/dev/null 2>&1; then
        pass_msg "Runtime smoke test passed: WTF_OFFLINE=1 wtf"
    else
        fail_msg "Runtime smoke test failed: WTF_OFFLINE=1 wtf"
    fi
}

check_nerd_fonts() {
    local fc_match=""
    if command -v fc-list >/dev/null 2>&1; then
        fc_match="$(fc-list : family 2>/dev/null | grep -iE 'Iosevka.*Nerd|Meslo.*Nerd' | head -n 1 || true)"
        if [ -n "$fc_match" ]; then
            pass_msg "Nerd Font detected via fontconfig: $fc_match"
            return 0
        fi
    fi

    local font_dir=""
    for font_dir in "$HOME/.local/share/fonts/NerdFonts" "$HOME/Library/Fonts/NerdFonts"; do
        if [ -d "$font_dir" ] &&
            [ -n "$(find "$font_dir" -maxdepth 3 -type f \( -name '*.ttf' -o -name '*.otf' \) 2>/dev/null || true)" ]; then
            pass_msg "Nerd Font files found in: $font_dir"
            return 0
        fi
    done

    fail_msg "Nerd Fonts (Iosevka Nerd Font or MesloLGS NF) not found in fontconfig or user font directories!"
}

printf '==========================================================\n'
printf ' 🔍 CLI Environment Verification Check (profile: %s)\n' "$CLI_PROFILE"
printf '==========================================================\n'

printf '[1/6] Checking Core Binaries & Command-Line Tools:\n'
check_cmd "zsh" "zsh"
check_cmd "tmux" "tmux"
check_cmd "bc" "bc"
check_cmd "fzf" "fzf"
check_cmd_any "killall/pkill" killall pkill
check_wtf

case "$CLI_PROFILE" in
    server | full)
        check_cmd "eza" "eza"
        check_cmd_any "bat" bat batcat
        check_cmd_any "fd" fd fdfind
        check_cmd "zoxide" "zoxide"
        check_cmd "btop" "btop"
        check_cmd "htop" "htop"
        check_cmd "glow" "glow"
        check_cmd_any "tealdeer" tldr tealdeer
        check_cmd "lazygit" "lazygit"
        check_cmd "fastfetch" "fastfetch"
        check_cmd "pay-respects" "pay-respects"
        if command -v pay-respects >/dev/null 2>&1 && pay-respects --version >/dev/null 2>&1; then
            pass_msg "Runtime smoke test passed: pay-respects --version"
        else
            fail_msg "Runtime smoke test failed: pay-respects --version"
        fi
        ;;
esac

if [ "${INSTALL_RUST_DUFS:-0}" = "1" ]; then
    check_cmd "rustc" "rustc"
    check_cmd "cargo" "cargo"
    check_cmd "dufs" "dufs"
fi

if [ "$CLI_PROFILE" = "full" ]; then
    check_cmd "cliamp" "cliamp"
    check_nerd_fonts
fi

printf '\n[2/6] Checking Oh My Zsh Framework & Custom Plugins:\n'
check_dir "Oh My Zsh" "$HOME/.oh-my-zsh"
check_dir "Powerlevel10k Theme" "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"
check_dir "fzf-tab Plugin" "$HOME/.oh-my-zsh/custom/plugins/fzf-tab"
check_dir "zsh-autosuggestions Plugin" "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions"
check_dir "zsh-syntax-highlighting Plugin" "$HOME/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting"

printf '\n[3/6] Checking Standalone Configuration Dotfiles:\n'
CONFIG_SH="${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline/config.sh"
MODERN_DARK_SH="${XDG_CONFIG_HOME:-$HOME/.config}/tmux-powerline/themes/modern-dark.sh"
check_file ".zshrc" "$HOME/.zshrc"
check_file ".p10k.zsh" "$HOME/.p10k.zsh"
check_file ".tmux.conf" "$HOME/.tmux.conf"
check_file "tmux-powerline config.sh" "$CONFIG_SH"
check_file "modern-dark theme" "$MODERN_DARK_SH"
if [ "${INSTALL_RUST_DUFS:-0}" = "1" ]; then
    DUFS_INDEX_HTML="${XDG_CONFIG_HOME:-$HOME/.config}/dufs/assets/index.html"
    check_file "dufs UI index.html" "$DUFS_INDEX_HTML"
fi

printf '\n[4/6] Checking Tmux Plugin Manager (TPM) & tmux-powerline:\n'
check_dir "TPM Root" "$HOME/.tmux/plugins/tpm"
check_dir "tmux-powerline Plugin" "$HOME/.tmux/plugins/tmux-powerline"
check_file "TPM entrypoint" "$HOME/.tmux/plugins/tpm/tpm"
check_file "tmux-powerline binary" "$HOME/.tmux/plugins/tmux-powerline/powerline.sh"

printf '\n[5/6] Validating tmux-powerline Status Generation & Mappings:\n'
POWERLINE_SH="$HOME/.tmux/plugins/tmux-powerline/powerline.sh"
if [ -x "$POWERLINE_SH" ]; then
    if [ -n "$("$POWERLINE_SH" left 2>&1 || true)" ]; then
        pass_msg "Left status generator produced valid segment output."
    else
        fail_msg "Left status segment generation failed or returned empty output!"
    fi

    if [ -n "$("$POWERLINE_SH" right 2>&1 || true)" ]; then
        pass_msg "Right status generator produced valid segment output."
    else
        fail_msg "Right status segment generation failed or returned empty output!"
    fi

    if grep -q 'TMUX_POWERLINE_THEME="modern-dark"' "$CONFIG_SH" 2>/dev/null; then
        pass_msg "Active theme confirmed: modern-dark"
    else
        fail_msg "Active theme modern-dark not set in $CONFIG_SH!"
    fi
fi

if command -v tmux >/dev/null 2>&1; then
    WAS_RUNNING=0
    if tmux list-sessions >/dev/null 2>&1; then
        WAS_RUNNING=1
    else
        tmux new-session -d -s verify_check_session 2>/dev/null || true
    fi

    tmux source-file "$HOME/.tmux.conf" 2>/dev/null || true

    STATUS_LEFT="$(tmux show -gqv status-left 2>/dev/null || true)"
    STATUS_RIGHT="$(tmux show -gqv status-right 2>/dev/null || true)"

    if [[ "$STATUS_LEFT" == *"powerline.sh left"* ]]; then
        pass_msg "Tmux status-left is wired to powerline.sh."
    else
        fail_msg "Tmux status-left is not pointing to powerline.sh (value: '$STATUS_LEFT')!"
    fi

    if [[ "$STATUS_RIGHT" == *"powerline.sh right"* ]]; then
        pass_msg "Tmux status-right is wired to powerline.sh."
    else
        fail_msg "Tmux status-right is not pointing to powerline.sh (value: '$STATUS_RIGHT')!"
    fi

    if [ "$WAS_RUNNING" -eq 0 ]; then
        tmux kill-session -t verify_check_session 2>/dev/null || true
    fi
fi

printf '\n[6/6] Validating Shell & Tmux Configuration Syntax & Ergonomics:\n'
if zsh -n "$HOME/.zshrc" 2>/dev/null; then
    pass_msg "Syntax validation passed: ~/.zshrc contains 0 syntax errors."
else
    fail_msg "Syntax validation failed on ~/.zshrc!"
fi

if grep -qE "alias[[:space:]]+cat=" "$HOME/.zshrc" 2>/dev/null; then
    fail_msg "$HOME/.zshrc contains forbidden alias for 'cat'!"
else
    pass_msg "Native 'cat' is preserved (cat is not aliased to bat)."
fi

if grep -qE "alias[[:space:]]+(htop|btop|top)=" "$HOME/.zshrc" 2>/dev/null; then
    fail_msg "$HOME/.zshrc contains forbidden alias for 'htop', 'btop', or 'top'!"
else
    pass_msg "System monitors are independent ('btop' is btop, 'htop' is htop)."
fi

if command -v killall >/dev/null 2>&1 || command -v pkill >/dev/null 2>&1; then
    if grep -qE "alias[[:space:]]+siktir=.*(killall|pkill)" "$HOME/.zshrc" 2>/dev/null; then
        pass_msg "'siktir' is aliased to killall/pkill in ~/.zshrc."
    else
        fail_msg "'siktir' alias for killall/pkill is missing from ~/.zshrc!"
    fi
else
    skip_msg "'siktir' alias check skipped (neither killall nor pkill installed on host)."
fi

if command -v tmux >/dev/null 2>&1; then
    if tmux -f "$HOME/.tmux.conf" start-server 2>/dev/null; then
        pass_msg "Syntax validation passed: ~/.tmux.conf loaded without fatal errors."
    else
        fail_msg "Syntax validation failed on ~/.tmux.conf!"
    fi
fi

printf '\n==========================================================\n'
if [ "$FAILED" -eq 0 ]; then
    printf ' \033[32m🎉 All %d checks passed successfully! CLI & Tmux environments are fully operational.\033[0m\n' "$PASSED"
    printf '==========================================================\n'
    exit 0
else
    printf ' \033[31m⚠️  %d checks failed out of %d. Please inspect missing items above.\033[0m\n' "$FAILED" "$((PASSED + FAILED))"
    printf '==========================================================\n'
    exit 1
fi
